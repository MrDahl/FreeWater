"""Water, weather, animals, tackle and small fanfares. Made the same way as the music: from nothing."""
from synth import *
from tunes import whale_song, snore, THEME_A


# ---- Building blocks ----

def cloud(seconds, low, high, seed, slope=0., channels=2):
    """Noise that joins up with itself, so it can go round for ever."""
    n = int(seconds * SR)
    f = np.fft.rfftfreq(n, 1 / SR)
    shape = 1 / np.sqrt(1 + (low / np.maximum(f, 1)) ** 4) / np.sqrt(1 + (f / high) ** 4) * np.maximum(f, 20) ** slope
    out = []
    for c in range(channels):
        r = rng("cloud", seed, c)
        x = np.fft.irfft(shape * np.exp(1j * r.random(len(f)) * TAU), n)
        out.append(x / x.std())
    return np.array(out)


def ebb(seconds, slowest, count, seed, low=0., power=1.):
    """A slow, uneven rise and fall between low and 1 that also joins up with itself."""
    r = rng("ebb", seed)
    t = times(seconds)
    x = sum(r.normal() / (k - slowest + 1) ** .5 * np.sin(TAU * k * t / seconds + r.random() * TAU) for k in range(slowest, slowest + count))
    x = (x - x.min()) / (x.max() - x.min())
    return low + (1 - low) * x ** power


def bubble(f, size, v=1.):
    """One drop or bubble: a tone that bends upwards as it dies."""
    t = times(size * 5)
    return fade(np.sin(TAU * f * (t + .9 * t * t / (size * 5))) * np.exp(-t / size), .002, .01) * v


def scatter(m, make, every, seed, v=(.3, 1.), wide=.8, room=.2):
    r = rng("scatter", seed)
    seconds = m.n / SR
    at = 0.
    while at < seconds:
        m.add(make(r) * r.uniform(*v), at, r.uniform(-wide, wide), room)
        at += r.exponential(every)


def whoosh(length, lows, highs, seed, peak=.4):
    """Air: noise whose pitch moves from the first value over the second to the third."""
    t = times(length)
    u = t / length
    r = rng("whoosh", seed)
    x = np.zeros_like(t)
    n = r.normal(size=len(t))
    for k in range(8):
        centre = np.exp(np.interp(u, [0, peak, 1], np.log(lows))) * 2 ** ((k - 3.5) / 5)
        mid = lows[1] * 2 ** ((k - 3.5) / 5)
        x += band(n, mid * .8, min(mid * 1.25, 18000), 1) * np.exp(-((np.log2(centre / mid)) * 1.2) ** 2)
    return fade(x * np.interp(u, [0, peak, 1], [0, 1, 0]) ** 1.3, .01, .05) * highs


def water(length, seed, heavy=.5, drops=12):
    """A splash: the slap, the spray and what falls back."""
    t = times(length)
    r = rng("splash", seed)
    n = r.normal(size=len(t))
    x = band(n, 500 - 300 * heavy, 4200 - 1400 * heavy, 1) * np.exp(-t * (9 - 5.5 * heavy)) * np.clip(t / .006, 0, 1)
    x += .8 * heavy * band(n, 50, 260) * np.exp(-t * 8)
    x += .35 * band(n, 3000, 9000, 1) * np.exp(-((t - .12 * length) / (.16 * length)) ** 2)
    for _ in range(drops):
        b = bubble(r.uniform(350, 1700) * (1 - .5 * heavy), r.uniform(.008, .03), r.uniform(.15, .5))
        i = int(r.uniform(.05, .75) * length * SR)
        b = b[:len(x) - i]
        x[i:i + len(b)] += b
    return fade(x, .001, .15)


def lay(seconds, *parts, room=.25, tail=.9):
    """(sound, start, pan) on a stretch of silence, with some room around it."""
    m = Mix(seconds, 0)
    for p in parts:
        x, at = p[0], p[1]
        x = x[:max(0, m.size - int(at * SR))]
        m.add(x, at, p[2] if len(p) > 2 else 0., room)
    out = m.done(tail)
    out[:, -int(.1 * SR):] *= np.linspace(1, 0, int(.1 * SR))
    return out


# ---- Places. Loops, in stereo. ----

def lake():
    x = cloud(26, 180, 900, "lake", -.3) * ebb(26, 5, 12, "lake", .12, 1.6) * .3
    m = Mix(26)
    scatter(m, lambda r: bubble(r.uniform(260, 900), r.uniform(.015, .045)), .32, "lap", (.05, .32))
    return x + m.done(.8)


def brook():
    x = cloud(22, 350, 2600, "brook", -.25) * ebb(22, 9, 20, "brook", .7) * .3
    m = Mix(22)
    scatter(m, lambda r: bubble(r.uniform(420, 2600), r.uniform(.006, .02)), .016, "stream", (.04, .22), .9, .1)
    return x + m.done(.5)


def sea():
    x = cloud(32, 60, 500, "swell", -.4) * ebb(32, 4, 3, "swell", .15, 1.4) * .5
    x += cloud(32, 700, 4500, "foam", -.2) * ebb(32, 4, 3, "swell", .02, 2.6) * .28
    return x


def wind():
    a = cloud(28, 120, 420, "low", -.2) * ebb(28, 2, 6, "low", .15, 1.3)
    b = cloud(28, 500, 900, "mid") * ebb(28, 3, 7, "mid", 0., 2.2) * .5
    return (a + b) * .4


def rain():
    x = cloud(20, 1400, 7500, "rain", -.15) * ebb(20, 3, 9, "rain", .8) * .25 + cloud(20, 200, 900, "drum", -.3) * .07
    m = Mix(20)
    scatter(m, lambda r: bubble(r.uniform(900, 3800), r.uniform(.003, .01)), .009, "drops", (.05, .3), .95, .05)
    return x + m.done(.4)


def fire():
    x = cloud(18, 70, 260, "roar", -.3) * ebb(18, 6, 14, "roar", .4) * .14
    m = Mix(18)
    def crack(r):
        t = times(.05)
        return fade(band(r.normal(size=len(t)) * np.exp(-t * r.uniform(120, 500)), r.uniform(700, 2200), r.uniform(4000, 9000), 1), .0005, .005)
    scatter(m, crack, .085, "crackle", (.05, .5), .5, .12)
    scatter(m, lambda r: hit("wood", 1, int(r.integers(99))) * .5, 2.2, "pop", (.2, .8), .4, .2)
    return x + m.done(.4)


def crickets():
    m = Mix(24)
    for k in range(5):
        r = rng("cricket", k)
        f, rate, pan, v = r.uniform(3900, 4900), r.uniform(1.6, 2.6), r.uniform(-.9, .9), r.uniform(.03, .1)
        beats = int(24 * rate)
        for i in range(beats):
            if r.random() < .12: continue
            t = times(.16)
            x = np.sin(TAU * f * t) * np.maximum(0, np.sin(TAU * 31 * t)) ** 1.5 * np.sin(np.pi * t / .16)
            m.add(x * v * r.uniform(.7, 1), i * 24 / beats, pan, .5)
    return m.done(1.2, 7000) + cloud(24, 3000, 7000, "leaves") * .004


def marsh():
    m = Mix(28)
    scatter(m, lambda r: frog(r.uniform(.8, 1.25), int(r.integers(99))), 1.5, "frogs", (.06, .4), .9, .7)
    scatter(m, lambda r: bubble(r.uniform(150, 420), r.uniform(.03, .07)), 1.1, "gas", (.05, .22), .8, .4)
    hum = cloud(28, 2600, 4800, "gnats") * ebb(28, 4, 9, "gnats", .2) * .012
    return m.done(1.5) + hum


def wash():
    """The water along the side of a boat on its way."""
    x = cloud(8, 350, 2400, "wash", -.25) * ebb(8, 7, 9, "wash", .45) * .3
    m = Mix(8)
    scatter(m, lambda r: bubble(r.uniform(300, 1300), r.uniform(.01, .03)), .05, "bow", (.05, .3), .6, .1)
    return x + m.done(.4)


# ---- Voices of animals and sky ----

def frog(size=1., seed=0):
    t = times(.5)
    r = rng("frog", seed)
    pulses = np.maximum(0, np.sin(TAU * (19 + 3 * r.random()) * t)) ** 3 * (t < .1 + .34 * r.random())
    f = 480 * size
    return fade((np.sin(TAU * f * t) + .5 * np.sin(TAU * f * 2.1 * t)) * pulses, .003, .03) * .6


def whistles(notes, v=1.):
    """(start, length, from Hz, to Hz, trill). What small birds do."""
    end = max(s + l for s, l, *_ in notes) + .1
    x = np.zeros(int(end * SR))
    for s, l, a, b, trill in notes:
        t = times(l)
        f = a + (b - a) * t / l + trill * np.sin(TAU * 26 * t)
        y = np.sin(TAU * np.cumsum(f) / SR) * np.sin(np.pi * t / l) ** .7
        i = int(s * SR)
        x[i:i + len(y)] += y
    return x * v


def bird(k):
    r = rng("bird", k)
    if k == 0:    # Two tones, over and over, like a small saw
        notes = [(i * .19, .13, 4300 if i % 2 else 3500, 4250 if i % 2 else 3450, 0) for i in range(8)]
    elif k == 1:  # A falling run with a turn at the end
        notes = [(i * .085 + .004 * i * i, .07, 5200 - 260 * i, 4700 - 260 * i, 60) for i in range(9)] + [(1.15, .2, 2700, 4100, 180)]
    elif k == 2:  # Slow and clear, with long thoughts between
        notes = [(0, .3, 2350, 2300, 0), (.38, .22, 2900, 2860, 0), (.68, .4, 2050, 2150, 30), (1.5, .12, 3300, 3900, 0), (1.66, .35, 2600, 2400, 90)]
    else:         # Chatter
        notes, at = [], 0.
        for _ in range(14):
            f = r.uniform(3000, 5600)
            notes.append((at, r.uniform(.03, .08), f, f * r.uniform(.8, 1.25), r.uniform(0, 250)))
            at += r.uniform(.06, .14)
    return lay(3., (whistles(notes, .5), .05), room=.5, tail=1.6)


def gull():
    parts = []
    for i, (at, l, top) in enumerate([(0, .42, 1250), (.55, .3, 1180), (.9, .28, 1120), (1.22, .26, 1060)]):
        t = times(l)
        f = top * np.interp(t / l, [0, .25, 1], [.72, 1, .8]) * (1 + .012 * np.sin(TAU * 38 * t))
        p = TAU * np.cumsum(f) / SR
        x = harmonics(p, top, [.7, 1, .7, .45, .25, .12]) * np.sin(np.pi * np.clip(t / l, 0, 1)) ** .5
        parts.append((band(x, 700, 4500, 1) * (.3 - .04 * i), at + .05))
    return lay(3.2, *parts, room=.45, tail=1.8)


def owl():
    def hoo(l, f):
        t = times(l)
        return np.sin(TAU * np.cumsum(f * (1 + .03 * np.sin(np.pi * t / l))) / SR) * np.sin(np.pi * t / l) ** .8 * .5
    return lay(4.4, (hoo(.5, 375), .1), (hoo(.16, 380), 1.1), (hoo(.16, 385), 1.36), (hoo(.9, 372), 1.66), room=.8, tail=2.4)


def loon():
    t = times(2.4)
    f = np.interp(t, [0, .35, .5, 1.5, 1.7, 2.4], [620, 640, 980, 960, 720, 690]) * (1 + .006 * np.sin(TAU * 6 * t))
    p = TAU * np.cumsum(f) / SR
    return lay(5., ((np.sin(p) + .18 * np.sin(2 * p)) * np.sin(np.pi * t / 2.4) ** .6 * .4, .05), room=1., tail=2.8)


def thunder(k):
    r = rng("thunder", k)
    t = times(7)
    n = r.normal(size=len(t))
    env = np.zeros_like(t)
    for _ in range(9):
        at = r.exponential(1.1)
        env += r.uniform(.2, 1) * np.where(t > at, np.exp(-np.maximum(0, t - at) * r.uniform(1, 2.4)) * np.clip((t - at) / .12, 0, 1), 0)
    x = band(n, 28, 130) * env + .25 * band(n, 130, 480, 1) * env ** 1.6
    return lay(7.5, (fade(x, .05, 1.5) * .7, 0), room=.5, tail=2.6)


# ---- Hands and tackle ----

def tap():
    t = times(.07)
    return fade(partials(620, t, [(1, 1, .05), (2.4, .35, .025)]) + .2 * band(rng("tap").normal(size=len(t)) * np.exp(-t * 260), 600, 3000), .001, .01) * .5

def page():
    return whoosh(.3, (1500, 4200, 2600), .5, "page", .45) + .0

def latch():
    a = hit("wood", .8, 3)
    return lay(.5, (a, 0), (hit("stomp", .25, 2), .05), room=.15, tail=.3)

def cast():
    """The rod through the air, and the line running out after it."""
    t = times(.62)
    ticks = np.maximum(0, np.sin(TAU * np.cumsum(np.interp(t, [0, .15, .62], [20, 95, 40])) / SR)) ** 10
    line = band(rng("line").normal(size=len(t)), 2500, 7000) * ticks * np.interp(t, [0, .12, .2, .62], [0, 0, 1, .2])
    return lay(.75, (whoosh(.34, (500, 1900, 900), .9, "rod", .5), 0), (line * .35, 0), room=.08, tail=.4)

def plop():
    return lay(.7, (bubble(310, .035, .8), .0), (bubble(520, .02, .35), .07), (water(.3, "plop", .1, 4) * .25, 0), room=.2, tail=.5)

def nibble():
    return lay(.35, (bubble(640, .016, .5), 0), (bubble(820, .01, .25), .05), room=.15, tail=.3)

def bite():
    """The float goes under. It should make him sit up."""
    return lay(.9, (bubble(190, .07, 1.), 0), (water(.6, "bite", .45, 9) * .6, .02), (marimba(hz(81), .2, .5), .03), (marimba(hz(86), .2, .6), .12), room=.2, tail=.5)

def reel():
    """One second of a reel being wound. Goes round."""
    m = Mix(1.)
    for i in range(16):
        r = rng("click", i)
        t = times(.03)
        m.add(fade(partials(2300 + 150 * r.normal(), t, [(1, 1, .012), (1.6, .5, .008)]) + .5 * band(r.normal(size=len(t)) * np.exp(-t * 400), 1500, 6000), .0005, .004) * r.uniform(.2, .3), i / 16, 0, .05)
    return m.done(.3) + cloud(1, 300, 900, "gear") * .012

def run():
    """The line tearing out while the fish runs. Goes round."""
    m = Mix(1.)
    for i in range(46):
        r = rng("zing", i)
        t = times(.016)
        m.add(fade(partials(1750 + 90 * r.normal(), t, [(1, 1, .01), (1.5, .4, .007)]), .0005, .003) * r.uniform(.14, .2), i / 46, 0, .05)
    return m.done(.3) + cloud(1, 900, 2600, "line") * .01

def creak():
    t = times(.5)
    r = rng("creak")
    gaps = np.cumsum(np.interp(t, [0, .5], [45, 105]) * (1 + .1 * np.sin(TAU * 7 * t))) / SR
    x = np.maximum(0, np.sin(TAU * gaps)) ** 14
    return fade(band(x, 350, 2200, 1) * np.sin(np.pi * t / .5) ** .6 + .0 * r.random(), .02, .08) * .8

def snap():
    t = times(.5)
    f = 900 * np.exp(-t * 7) + 120
    twang = np.sin(TAU * np.cumsum(f) / SR + 2 * np.sin(TAU * 31 * t)) * np.exp(-t * 9)
    return lay(.8, (hit("castanet", 2.2, 5), 0), (twang * .5, .005), (water(.4, "snap", .2, 5) * .3, .06), room=.2, tail=.5)

def splash():
    return lay(1.1, (water(.9, "small", .35) * .6, 0), room=.2, tail=.6)

def plunge():
    return lay(2.4, (water(1.9, "big", 1., 30) * .8, 0), (hit("stomp", .9, 9), 0), (water(1.2, "late", .6, 20) * .4, .5), room=.35, tail=1.2)

def bump():
    return lay(.7, (hit("stomp", .8, 4), 0), (hit("drum", .5, 2), .01), (partials(210, times(.3), [(1, .5, .2), (2.3, .25, .1)]), .005), (creak() * .5, .1), room=.15, tail=.4)

def wood():
    return lay(.6, (hit("wood", .9, 1), 0), (hit("wood", .7, 8), .09), (marimba(hz(55), .2, .6), .0), room=.15, tail=.4)

def clank():
    t = times(.8)
    x = partials(410, t, [(1, .6, .5), (1.47, .7, .4), (2.09, .5, .45), (3.38, .35, .2), (5.1, .25, .12)])
    return lay(1.2, (fade(x, .001, .1) * .4, .05), (water(.5, "drip", .2, 14) * .35, 0), room=.25, tail=.6)

def coins():
    parts = []
    for i in range(7):
        r = rng("coin", i)
        f = r.uniform(2700, 4300)
        parts.append((partials(f, times(.35), [(1, .5, .28), (1.52, .4, .2), (2.27, .25, .1)]) * .35, i * .055 + r.uniform(0, .02), r.uniform(-.4, .4)))
    return lay(.95, *parts, room=.15, tail=.4)

def hammer():
    parts = []
    for at, v in ((0, .7), (.2, .8), (.4, 1.)):
        parts += [(hit("wood", v, int(at * 10)), at), (hit("drum", v * .5, 3), at), (partials(1500, times(.12), [(1, .2 * v, .07), (2.7, .12 * v, .04)]), at)]
    return lay(1.6, *parts, *[(marimba(hz(n), .3, .7), .62 + .09 * i) for i, n in enumerate((62, 66, 69, 74))], room=.25, tail=.7)

def ping():
    t = times(2.6)
    return lay(3.2, (partials(1180, t, [(1, .6, 2.2), (2, .08, .8)]) * np.clip(t / .004, 0, 1), 0), (partials(1180, t, [(1, .18, 1.6)]), .55, .4), (partials(1180, t, [(1, .07, 1.2)]), 1.1, -.4), room=.7, tail=2.2)

def answer():
    """Something enormous heard the sonar, and hums back."""
    t = times(3.2)
    f = 62 * (1 + .12 * np.sin(np.pi * t / 3.2) ** 2)
    p = TAU * np.cumsum(f) / SR
    x = (np.sin(p) + .6 * np.sin(2 * p) + .35 * np.sin(3 * p) + .2 * np.sin(5 * p)) * np.sin(np.pi * t / 3.2) ** 1.2
    return lay(6., (ping()[0][:int(2.6 * SR)] * .55, 0), (x * .5, 1.3), room=.8, tail=3.)

def notch():
    return lay(.5, (kalimba(hz(74), .2, .8), 0), (hit("wood", .5, 7), 0), room=.25, tail=.5)


# ---- The three of them, when they come up ----

def up_whale():
    return lay(4.6, (plunge().mean(0) * 1.1, 0), (whale_song(7) * 1.6, .7, -.1), (whoosh(1.2, (700, 2600, 1100), .7, "spout", .15), .25), room=.7, tail=2.4)

def up_kraken():
    parts = [(plunge().mean(0) * 1.1, 0)]
    for i in range(12):
        parts.append((hit("sucker", .7, i), .5 + i * .11 + .05 * rng("arm", i).random(), -.8 + .145 * i))
    t = times(1.7)
    f = 95 * np.interp(t, [0, .5, 1.7], [.7, 1.15, .6]) * (1 + .09 * np.sin(TAU * 21 * t))
    growl = band(harmonics(TAU * np.cumsum(f) / SR, 95, [1 / n ** .6 for n in range(1, 24)]), 150, 1300, 1) * np.sin(np.pi * t / 1.7)
    return lay(4., *parts, (growl * .35, .35), room=.45, tail=1.6)

def up_sleeper():
    """Ten thousand years of sleep, and somebody rings the bell. A yawn."""
    t = times(3.)
    u = t / 3
    f = 88 * np.interp(u, [0, .35, .6, 1], [.8, 1.5, 1.35, .6]) * (1 + .01 * np.sin(TAU * 4 * t))
    buzz = harmonics(TAU * np.cumsum(f) / SR, 88, [1 / n ** .8 for n in range(1, 40)])
    wide = np.sin(np.pi * np.clip(u * 1.1, 0, 1))
    yawn = band(buzz, 250, 480, 1) * (1 - .6 * wide) + band(buzz, 560, 1000, 1) * wide * 1.3 + .3 * band(buzz, 1000, 1500, 1) * wide
    yawn += .25 * band(rng("yawn").normal(size=len(t)), 400, 1800, 1) * wide
    return lay(6., (plunge().mean(0), 0), (fade(yawn * np.sin(np.pi * u) ** .7, .1, .3) * .5, .6), (snore(3, False) * .5, 3.5), room=.7, tail=2.8)


# ---- Small fanfares, all from the tune of the game ----

def got():
    return lay(1.7, *[(kalimba(hz(n), .5, .8), i * .11, -.2 + .15 * i) for i, n in enumerate((69, 74, 76, 78))], (guitar(hz(50), 1., .6), .33), (guitar(hz(57), 1., .5), .35), room=.35, tail=.9)

def new():
    notes = [(69, 0), (74, .14), (76, .28), (78, .42), (81, .62), (86, .82)]
    return lay(2.8, *[(musicbox(hz(n + 12), .6, .8), t) for n, t in notes], *[(guitar(hz(n), 1.6, .7), .82 + .02 * i, -.3 + .2 * i) for i, n in enumerate((50, 57, 62, 66))], (whistle(hz(86), .8, .5), .82, .2), room=.45, tail=1.3)

def star():
    return lay(3.2, *[(musicbox(hz(n), .5, .8), i * .075, -.6 + .13 * i) for i, n in enumerate((74, 78, 81, 86, 90, 93, 98))],
               *[(voices(hz(n), 1.3, .8, i, "ah", .1, .5), .5, -.3 + .3 * i) for i, n in enumerate((62, 66, 69))], (glass(hz(86), 1., .7), .52), room=.55, tail=1.7)

def done():
    return lay(2.1, *[(marimba(hz(n), .3, .8), t) for n, t in ((74, 0), (71, .13), (74, .26), (78, .39), (81, .6))], (guitar(hz(50), 1.2, .6), .6), (guitar(hz(62), 1.2, .5), .62), (guitar(hz(66), 1.2, .5), .64), room=.35, tail=1.)

def chapter():
    """The first line of the tune, on a guitar, when something new begins."""
    notes, _ = tune(THEME_A)
    return lay(6., *[(guitar(hz(n), l * .5, .8), s * .5, .1) for s, l, n in notes if s < 9], *[(guitar(hz(n), 1.4, .45), b * 1.5 + .02 * k, -.2) for b, c in enumerate(((50, 57, 66), (47, 54, 62), (43, 55, 59))) for k, n in enumerate(c)], (pad(hz(62), 3, .5), .0), room=.4, tail=1.6)

def legend():
    """Somebody nobody ever caught."""
    parts, beat = [], .3
    for s, l, n in tune("A4:1 D5:1 E5:1 | F#5:2 G5:1 | A5:3 | B5:1 A5:1 G5:1 | A5:3 |")[0]:
        parts += [(bowed(hz(n), l * beat, .9), s * beat, .2), (squeeze(hz(n - 12), l * beat, .7), s * beat, -.2), (whistle(hz(n), l * beat, .4), s * beat, 0)]
    for at, root_, top in ((0, 38, (62, 66, 69)), (3, 35, (62, 66, 71)), (6, 43, (62, 67, 71)), (9, 45, (61, 64, 69)), (12, 38, (62, 66, 69))):
        long = 2.4 if at == 12 else .85
        parts += [(tuba(hz(root_), long, .9), at * beat), (hit("timpani", .8, at), at * beat)] + [(voices(hz(n), long, 1., n, "ah", .06, .4), at * beat, (k - 1) * .5) for k, n in enumerate(top)]
    return lay(8., *parts, room=.5, tail=2.2)

def lost():
    return lay(1.9, *[(reed(hz(n), l, .8), t) for n, t, l in ((69, 0, .22), (66, .26, .22), (62, .52, .22), (61, .78, .7))], (pizz(hz(45), .5, .7), .78), room=.35, tail=1.)


# How loud each kind of thing should seem, in dB. Small frequent things are kept small.
PLACES = {lake: -27, brook: -27, sea: -25, wind: -28, rain: -25, fire: -27, crickets: -34, marsh: -32, wash: -27}
ANIMALS = {"bird1": (bird, 0, -33), "bird2": (bird, 1, -33), "bird3": (bird, 2, -32), "bird4": (bird, 3, -34), "gull": (gull, None, -30),
           "owl": (owl, None, -30), "loon": (loon, None, -29), "thunder1": (thunder, 1, -23), "thunder2": (thunder, 2, -24)}
EFFECTS = {tap: -26, page: -28, latch: -25, cast: -24, plop: -24, nibble: -23, bite: -17, reel: -27, run: -29, creak: -27, snap: -19, splash: -23,
           plunge: -17, bump: -19, wood: -21, clank: -21, coins: -23, hammer: -20, ping: -23, answer: -21, notch: -22,
           up_whale: -16, up_kraken: -16, up_sleeper: -16, got: -19, new: -18, star: -18, done: -19, chapter: -19, legend: -16, lost: -20}


def build(save, weight, want):
    def out(name, x, loud, quality):
        x = np.atleast_2d(x)
        save(name, x, quality, 10 ** ((loud - weight(x)) / 20))
    for make, loud in PLACES.items():
        if want("air_" + make.__name__): out("air_" + make.__name__, make(), loud, 1)
    for name, (make, k, loud) in ANIMALS.items():
        if want(name): out(name, make() if k is None else make(k), loud, 1)
    for make, loud in EFFECTS.items():
        if want(make.__name__):
            x = make()
            out(make.__name__, x, loud, 2)
