"""A small orchestra made of sine waves and noise. No samples and no recordings: every sound
in FreeWater starts here, so there is nobody to ask and nobody to pay."""
import re, zlib
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

SR = 44100
TAU = 2 * np.pi
STEPS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
CHORDS = {"": [0, 4, 7], "m": [0, 3, 7], "7": [0, 4, 7, 10], "m7": [0, 3, 7, 10], "maj7": [0, 4, 7, 11],
          "sus": [0, 5, 7], "add9": [0, 4, 7, 14], "m7b5": [0, 3, 6, 10]}


def rng(*key):
    return np.random.default_rng(zlib.crc32(repr(key).encode()))


def midi(name):
    m = re.fullmatch(r"([A-G])([#b]?)(-?\d)", name)
    return STEPS[m[1]] + {"#": 1, "b": -1, "": 0}[m[2]] + 12 * (int(m[3]) + 1)


def hz(n):
    return 440 * 2 ** ((n - 69) / 12)


def chord(name):
    """'F#m7' -> (6, [0,3,7,10]), the root from 0 to 11 and the steps above it."""
    m = re.fullmatch(r"([A-G][#b]?)(.*)", name)
    return midi(m[1] + "0") % 12, CHORDS[m[2]]


def tune(text, shift=0):
    """'D5:1.5 r:1 | ...' -> [(start, length, midi)], in beats. Bars are only for the eye, and checked."""
    out, t, bar = [], 0., None
    for part in text.split("|"):
        begin = t
        for word in part.split():
            name, length = word.split(":")
            if name != "r":
                out.append((t, float(length), midi(name) + shift))
            t += float(length)
        if t > begin:
            bar = bar or t - begin
            assert abs(t - begin - bar) < 1e-6, ("a bar of the wrong length", part)
    return out, t


def times(n):
    return np.arange(int(n * SR)) / SR


def band(x, low=None, high=None, order=2):
    if low and high:
        return sosfilt(butter(order, [low, high], "band", fs=SR, output="sos"), x)
    return sosfilt(butter(order, low or high, "high" if low else "low", fs=SR, output="sos"), x)


def fade(x, a=.004, r=.02):
    n, m = min(len(x), int(a * SR)), min(len(x), int(r * SR))
    x = x.copy()
    x[:n] *= np.linspace(0, 1, n) ** .7
    x[len(x) - m:] *= np.linspace(1, 0, m)
    return x


def swell(length, a, r, tail):
    """Up in a seconds, held until length, and gone r seconds later."""
    t = times(length + tail)
    return np.clip(t / a, 0, 1) ** .8 * np.where(t < length, 1, np.exp(-(t - length) * 4.6 / r))


# ---- Struck and plucked ----

def partials(f, t, parts):
    """parts: (ratio, loudness, seconds until it has faded to a hundredth)"""
    x = np.zeros_like(t)
    for ratio, amp, fall in parts:
        if f * ratio < 15000:
            x += amp * np.exp(-4.6 * t / fall) * np.sin(TAU * f * ratio * t + ratio * 1.7)
    return x


def guitar(f, length, v=1., seed=0, soft=1.):
    r = rng("guitar", seed)
    t = times(min(length + 1.1, 4.5))
    fall = np.clip(3.6 * (196 / f) ** .5, 1., 5.5)
    where = .19 + .03 * r.random()
    parts = []
    for n in range(1, 24):
        amp = abs(np.sin(np.pi * n * where)) / n ** (1.25 + .35 * soft - .25 * v)
        parts.append((n * np.sqrt(1 + 4e-5 * n * n), amp, fall / (1 + .16 * n + .012 * n * n * f / 200)))
    x = partials(f, t, parts)
    # The wooden box, and the finger on the string.
    knock = r.normal(size=len(t)) * np.exp(-t * 150)
    x += .35 * band(knock, 90, 260) + .05 * band(knock, 1800, 5000)
    x += .18 * band(x, 95, 230)
    over = np.maximum(0, t - length)
    return fade(x * np.exp(-over * 7), .002, .05) * v * .5


def bass(f, length, v=1., seed=0):
    t = times(min(length + .5, 3.))
    parts = [(n, [0, 1, .55, .28, .13, .07, .04][n], 2.6 / n ** .8) for n in range(1, 7)]
    x = partials(f, t, parts) * (1 - .5 * np.exp(-t * 60))
    x += .1 * band(rng("bass", seed).normal(size=len(t)) * np.exp(-t * 90), 200, 900)
    return fade(x * np.exp(-np.maximum(0, t - length) * 12), .006, .05) * v * .7


def piano(f, length, v=1., seed=0):
    t = times(min(length + 1.4, 6.))
    fall = np.clip(5.5 * (262 / f) ** .6, 1.2, 8)
    x = np.zeros_like(t)
    for cents in (-.9, 1.1):
        g = f * 2 ** (cents / 1200)
        x += partials(g, t, [(n * np.sqrt(1 + 3e-4 * n * n), np.exp(-.38 * n * (1.5 - .6 * v)) * (1 if n % 7 else .2),
                             fall / (1 + .32 * n)) for n in range(1, 15)])
    x += .07 * band(rng("piano", seed).normal(size=len(t)) * np.exp(-t * 110), 300, 1500)
    return fade(x * np.exp(-np.maximum(0, t - length) * 5), .003, .08) * v * .55


def kalimba(f, length, v=1., seed=0):
    t = times(2.4)
    x = partials(f, t, [(1, 1, 2.2), (2, .1, 1.1), (5.95, .16, .28), (11.4, .05, .12)])
    x += .12 * band(rng("thumb", seed).normal(size=len(t)) * np.exp(-t * 220), 500, 2500)
    return fade(x, .002, .2) * v * .5


def musicbox(f, length, v=1., seed=0):
    t = times(3.)
    return fade(partials(f, t, [(1, 1, 2.8), (2.01, .22, 1.8), (3.03, .3, 1.2), (6.3, .12, .4), (10.1, .05, .15)]), .001, .3) * v * .32


def glass(f, length, v=1., seed=0):
    t = times(length + 2.5)
    x = partials(f, t, [(1, 1, 4.5), (2, .25, 3.), (2.76, .18, 2.), (5.4, .07, .9)])
    return fade(x * np.clip(t / .05, 0, 1), .01, .4) * v * .35


def marimba(f, length, v=1., seed=0):
    t = times(1.3)
    x = partials(f, t, [(1, 1, .95), (3.93, .28, .25), (9.6, .1, .08)])
    return fade(x + .1 * band(rng("m", seed).normal(size=len(t)) * np.exp(-t * 200), 300, 1800), .002, .1) * v * .6


def pizz(f, length, v=1., seed=0):
    t = times(.9)
    x = partials(f, t, [(n, 1 / n ** 1.3, .62 / (1 + .35 * n)) for n in range(1, 14)])
    return fade(x + .15 * band(rng("z", seed).normal(size=len(t)) * np.exp(-t * 180), 200, 1600), .003, .1) * v * .5


# ---- Blown, bowed and squeezed ----

def wave(f, t, seed, wobble=.0045, speed=5.3, late=.25, scoop=.0, drift=.0012):
    """The phase of a living note: vibrato that comes in late, a little drift, and a slide up to the pitch."""
    r = rng("wave", seed)
    vib = wobble * np.clip((t - late) / .35, 0, 1) * np.sin(TAU * speed * (1 + .06 * r.normal()) * t + r.random() * 6)
    slow = drift * np.sin(TAU * (.6 + r.random()) * t + r.random() * 6)
    return TAU * np.cumsum(f * (1 + vib + slow - scoop * np.exp(-t * 28))) / SR


def harmonics(phase, f, amps):
    x = np.zeros_like(phase)
    for n, a in enumerate(amps, 1):
        if f * n < 14000 and a:
            x += a * np.sin(n * phase)
    return x


def whistle(f, length, v=1., seed=0):
    env = swell(length, .055, .12, .2)
    t = np.arange(len(env)) / SR
    p = wave(f, t, seed, .006, 5.1, .3, .035)
    breath = band(rng("air", seed).normal(size=len(t)), f * .8, min(f * 2.6, 9000), 1)
    return fade((harmonics(p, f, [1, .22, .09, .03]) + .07 * breath * (1 + 2 * np.exp(-t * 30))) * env, .01, .05) * v * .33


def reed(f, length, v=1., seed=0):
    """A clarinet sort of thing: mostly odd harmonics."""
    env = swell(length, .07, .12, .2)
    t = np.arange(len(env)) / SR
    p = wave(f, t, seed, .003, 4.8, .4, .012)
    return fade(harmonics(p, f, [1, .05, .42, .06, .2, .05, .09, .03, .04]) * env, .01, .05) * v * .3


def squeeze(f, length, v=1., seed=0, beat=1.1):
    """Accordion: two reeds a hair apart."""
    env = swell(length, .045, .07, .12)
    t = np.arange(len(env)) / SR
    amps = [1 / n ** .85 * (1.5 if n in (2, 3) else 1) for n in range(1, 20)]
    x = harmonics(wave(f - beat, t, seed, 0, drift=.0003), f, amps) + harmonics(wave(f + beat * 1.3, t, seed + 1, 0, drift=.0003), f, amps)
    return fade(band(x, 180, 5200, 1) * env, .01, .04) * v * .13


def bowed(f, length, v=1., seed=0, dark=1.):
    env = swell(length, .11 if length > .4 else .035, .18, .3)
    t = np.arange(len(env)) / SR
    p = wave(f, t, seed, .0055, 5.6, .18, .012)
    x = harmonics(p, f, [1 / n for n in range(1, 26)])
    x = .6 * band(x, None, 1500 / dark) + .5 * band(x, 380, 720) + .28 * band(x, 1900, 3200)
    scratch = band(rng("bow", seed).normal(size=len(t)), 1500, 5000) * .018
    return fade((x + scratch) * env, .015, .08) * v * .3


def tuba(f, length, v=1., seed=0):
    env = swell(length, .03, .08, .15)
    t = np.arange(len(env)) / SR
    p = wave(f, t, seed, .002, 4.5, .4, .03)
    x = harmonics(p, f, [1, .8, .55, .3, .16, .09, .05])
    return fade(x * env * (.75 + .45 * np.exp(-t * 9)), .01, .04) * v * .32


def voices(f, length, v=1., seed=0, vowel="oo", a=.28, r=.5):
    """A handful of people who hum. Never any words."""
    env = swell(length, a, r, r)
    t = np.arange(len(env)) / SR
    x = np.zeros_like(t)
    for k in range(5):
        q = rng("voice", seed, k)
        g = f * 2 ** (q.normal() * 7 / 1200)
        x += harmonics(wave(g, t, seed * 9 + k, .007, 4.9 + q.random(), .2, .01, .002), g, [1 / n ** 1.1 for n in range(1, 22)])
    tones = {"oo": [(320, 90, 1.), (800, 120, .22), (2400, 300, .03)],
             "ah": [(700, 160, 1.), (1150, 200, .6), (2700, 400, .16)],
             "mm": [(240, 80, 1.), (1000, 200, .05)],
             "hey": [(520, 160, 1.), (1800, 350, .6), (2600, 400, .3)]}[vowel]
    y = sum(g * band(x, max(60, c - w), c + w, 1) for c, w, g in tones)
    return fade(y * env, .02, .08) * v * .22


def pad(f, length, v=1., seed=0):
    env = swell(length, 1.1, 1.6, 1.8)
    t = np.arange(len(env)) / SR
    x = sum(harmonics(wave(f * 2 ** (c / 1200), t, seed + c, .001, 3, .1), f, [1, .5, .22, .1, .05]) for c in (-6, 0, 7))
    return fade(x * env, .05, .2) * v * .11


def organ(f, length, v=1., seed=0):
    env = swell(length, .03, .12, .2)
    t = np.arange(len(env)) / SR
    x = sum(a * np.sin(TAU * f * n * t * (1 + .0006 * np.sin(k))) for k, (n, a) in enumerate([(.5, .7), (1, 1), (2, .7), (3, .35), (4, .4), (6, .18), (8, .2)]) if f * n < 12000)
    return fade(x * env * (1 + .05 * np.sin(TAU * 5.8 * t)), .01, .05) * v * .15


def glide(notes, beat, v=1., slide=.16, wobble=.012):
    """A theremin: one voice that never lets go between the notes. notes as from tune()."""
    end = max(s + l for s, l, _ in notes) * beat
    t = times(end + .6)
    pitch, loud = np.full_like(t, np.nan), np.zeros_like(t)
    for s, l, n in notes:
        a, b = int(s * beat * SR), int((s + l) * beat * SR)
        pitch[a:b] = n
        loud[a:int(a + (b - a) * .96)] = 1
    known = np.where(~np.isnan(pitch))[0]
    pitch = np.interp(np.arange(len(t)), known, pitch[known])
    k = np.hanning(int(slide * SR)); k /= k.sum()
    pitch = fftconvolve(np.pad(pitch, len(k), mode="edge"), k, "same")[len(k):-len(k)]
    k = np.hanning(int(.09 * SR)); k /= k.sum()
    loud = np.clip(fftconvolve(loud, k, "same"), 0, 1)
    f = hz(pitch) * (1 + wobble * np.sin(TAU * 5.7 * t))
    p = TAU * np.cumsum(f) / SR
    return (np.sin(p) + .28 * np.sin(2 * p) + .1 * np.sin(3 * p)) * loud * v * .32


# ---- Things to beat ----

def hit(kind, v=1., seed=0):
    r = rng(kind, seed)
    n = lambda s: r.normal(size=int(s * SR))
    if kind == "stomp":
        t = times(.45)
        return fade(np.sin(TAU * (52 * t + 1.6 * (1 - np.exp(-t * 32)))) * np.exp(-t * 11) + .6 * band(n(.45) * np.exp(-t * 48), 150, 1500), .002) * v * .95
    if kind == "clap":
        t = times(.28)
        e = sum(np.where(t >= d, np.exp(-np.maximum(0, t - d) * q), 0) for d, q in ((0, 190), (.011, 190), (.024, 26)))
        return fade(band(n(.28) * e, 800, 3800), .001) * v * .6
    if kind == "shaker":
        t = times(.12)
        return fade(band(n(.12) * np.sin(np.pi * np.clip(t / .1, 0, 1)) ** 2, 5000, 11000), .01) * v * .22
    if kind == "brush":
        t = times(.3)
        return fade(band(n(.3) * np.exp(-t * 16) * np.clip(t / .012, 0, 1), 1500, 8000, 1), .005) * v * .2
    if kind == "wood":
        t = times(.16)
        return fade(partials(880 + 60 * r.normal(), t, [(1, 1, .09), (2.6, .4, .05)]), .001) * v * .4
    if kind == "castanet":
        t = times(.08)
        return fade(partials(1900 + 120 * r.normal(), t, [(1, 1, .03), (1.7, .6, .02)]) + band(n(.08) * np.exp(-t * 190), 2000, 6000), .0005, .01) * v * .33
    if kind == "timpani":
        t = times(1.5)
        return fade(partials(65.4, t, [(1, 1, 1.4), (1.5, .6, 1.), (1.99, .4, .7), (2.44, .25, .5)]) + .3 * band(n(1.5) * np.exp(-t * 50), 80, 500), .003, .2) * v * .7
    if kind == "drum":
        t = times(.5)
        return fade(np.sin(TAU * (88 * t + 1.1 * (1 - np.exp(-t * 26)))) * np.exp(-t * 10) + .2 * band(n(.5) * np.exp(-t * 45), 200, 1500), .002) * v * .8
    if kind == "sucker":
        # The mouth of an octopus arm letting go of something.
        t = times(.16)
        f = 320 * np.exp(t * 11) * (1 + .1 * r.normal())
        return fade(np.sin(TAU * np.cumsum(np.minimum(f, 1900)) / SR) * np.sin(np.pi * t / .16) ** .6, .003, .01) * v * .5
    raise KeyError(kind)


# ---- The room and the desk ----

class Mix:
    """A loop: whatever rings past the end comes back in at the beginning, echo and all."""

    def __init__(self, seconds, ring=0.):
        self.n = int(round(seconds * SR))
        self.size = self.n + int(ring * SR)
        self.dry = np.zeros((2, self.size))
        self.wet = np.zeros((2, self.size))

    def add(self, x, at, pan=0., room=.25, gain=1.):
        i = int(round(at * SR))
        angle = (pan + 1) * np.pi / 4
        for c, g in enumerate((np.cos(angle), np.sin(angle))):
            y = x * g * gain * 1.2
            pos, left = i % self.size, y
            while len(left):
                part = left[:self.size - pos]
                self.dry[c, pos:pos + len(part)] += part
                self.wet[c, pos:pos + len(part)] += part * room
                left, pos = left[len(part):], 0

    def done(self, seconds=1.9, dark=3600):
        t = times(seconds)
        out = self.dry.copy()
        for c in range(2):
            r = rng("room", c)
            ir = r.normal(size=len(t)) * np.exp(-t * 6.9 / seconds) * np.clip(t / .012, 0, 1)
            ir = band(band(ir, None, dark, 1), 160, None, 1)
            ir /= np.sqrt((ir ** 2).sum())
            spectrum = np.fft.rfft(self.wet[c]) * np.fft.rfft(np.concatenate([ir, np.zeros(max(0, self.size - len(ir)))])[:self.size])
            out[c] += np.fft.irfft(spectrum, self.size) * .8
        return out
