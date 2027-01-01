"""The music of FreeWater. All of it written for the game.

One tune runs through everything: the one the title plays. The sea has it slow and wide, the hut has it
on one guitar, and the prologue has it before the old man knows it is his."""
import numpy as np
from synth import *

# The tune of the whole game, in D. Three beats to a bar.
THEME_A = "A4:1 D5:1 E5:1 | F#5:2 D5:1 | E5:1.5 D5:.5 B4:1 | A4:3 | B4:1 D5:1 F#5:1 | G5:2 F#5:1 | E5:1 D5:1 B4:1 | E5:3 |"
THEME_A2 = "A4:1 D5:1 E5:1 | F#5:2 D5:1 | E5:1.5 D5:.5 B4:1 | A4:3 | B4:1 D5:1 E5:1 | F#5:1.5 E5:.5 C#5:1 | D5:3 | r:3 |"
THEME_B = "F#5:1 G5:1 A5:1 | B5:2 A5:1 | F#5:2 D5:1 | E5:3 | G5:1 F#5:1 E5:1 | F#5:2 B4:1 | D5:1 C#5:1 B4:1 | A4:3 |"
CHORDS_A = "D Bm G D Bm G Em7 A".split()
CHORDS_A2 = "D Bm G D G A D D".split()
CHORDS_B = "D G Bm A Em Bm G A".split()


class Band:
    def __init__(self, name, beat, bar, bars, ring=3.):
        self.name, self.beat, self.bar, self.bars = name, beat, bar, bars
        self.m = Mix(bars * bar * beat, ring)
        self.r = rng(name)
        self.count = 0

    def note(self, how, at, length, n, v=.8, pan=0., room=.25, loose=.007, **more):
        self.count += 1
        t = max(0, at * self.beat + self.r.normal() * loose)
        self.m.add(how(hz(n), length * self.beat, v * (1 + .07 * self.r.normal()), self.count, **more), t, pan, room)

    def lead(self, how, text, bar, v=.8, shift=0, pan=0., room=.35, length=.95, **more):
        for s, l, n in tune(text)[0]:
            strong = 1.06 if s % self.bar == 0 else .96
            self.note(how, bar * self.bar + s, l * length, n + shift, v * strong, pan, room, **more)

    def beat_(self, kind, at, v=.8, pan=0., room=.15):
        self.count += 1
        self.m.add(hit(kind, v * (1 + .1 * self.r.normal()), self.count), max(0, at * self.beat + self.r.normal() * .004), pan, room)


def voicing(name, low, count=4, shift=0):
    """Notes of a chord from low and upwards."""
    root, steps = chord(name)
    pitches = {(root + shift + s) % 12 for s in steps}
    return [n for n in range(low, low + 40) if n % 12 in pitches][:count]


def root(name, low, shift=0):
    n = (chord(name)[0] + shift) % 12
    return next(k for k in range(low, low + 12) if k % 12 == n)


def picking(b, chords, bar, order, how=guitar, v=.5, low=52, shift=0, step=.5, pan=-.25, room=.2, deep=True, **more):
    """A pattern of fingers over the strings. 0 is the lowest string, and so on."""
    for i, name in enumerate(chords):
        strings = voicing(name, low, 5, shift)
        at = (bar + i) * b.bar
        if deep:
            b.note(how, at, b.bar * .9, root(name, 40, shift), v * 1.15, pan, room, **more)
        for k, s in enumerate(order):
            if s is not None and not (deep and k == 0):
                b.note(how, at + k * step, step * 2.6, strings[s], v * (.82 + .1 * (k % 2 == 0)), pan, room, **more)


def carpet(b, chords, bar, how=pad, v=.5, low=50, shift=0, room=.5, count=4, **more):
    for i, name in enumerate(chords):
        for k, n in enumerate(voicing(name, low, count, shift)):
            b.note(how, (bar + i) * b.bar, b.bar, n, v, -.5 + k * .33, room, 0, **more)


def walk(b, chords, bar, beats, how=bass, v=.6, low=33, shift=0, fifth=True):
    for i, name in enumerate(chords):
        for k, at in enumerate(beats):
            b.note(how, (bar + i) * b.bar + at, b.bar / len(beats) * .85, root(name, low, shift) + (7 if fifth and k % 2 else 0), v, .05, .1)


# ---- Calm pieces. They are played once, and then the water has the word for a while. ----

def title():
    b = Band("title", 60 / 98, 3, 4 + 16 + 8 + 8 + 8)
    wave3 = [0, 2, 3, 4, 3, 2]
    form = ["D"] * 2 + ["G", "D"] + CHORDS_A + CHORDS_A2 + CHORDS_B + CHORDS_A2 + ["G", "A", "Bm", "G", "Em7", "A", "D", "D"]
    picking(b, form, 0, wave3, v=.64)
    walk(b, form[4:], 4, [0], v=.5)
    b.lead(whistle, THEME_A, 4, .8, 0, .15)
    b.lead(whistle, THEME_A2, 12, .8, 0, .15)
    b.lead(bowed, THEME_B, 20, .75, 0, .2)
    b.lead(whistle, THEME_B, 20, .35, 0, -.1)
    b.lead(whistle, THEME_A2, 28, .8, 0, .15)
    b.lead(bowed, "D4:3 | F#4:3 | G4:3 | F#4:3 | G4:3 | A4:3 | F#4:3 | D4:3 |", 28, .5, 0, -.35)
    b.lead(squeeze, "B4:1 D5:1 G5:1 | F#5:1.5 E5:.5 C#5:1 | D5:2 B4:1 | B4:3 | E5:1 G5:1 B5:1 | A5:1.5 G5:.5 E5:1 | F#5:3 | D5:3 |", 36, .55, 0, .2)
    carpet(b, form[12:], 12, v=.5)
    for bar in range(12, 42):
        b.beat_("stomp", bar * 3, .28)
        for k in (1, 2): b.beat_("brush", bar * 3 + k, .7, .3)
    return b


def forest():
    b = Band("forest", 60 / 84, 4, 2 + 8 + 8 + 8 + 2)
    A = "G Em C D G Em Am G".split()
    B = "Em Bm C G Am Em C D".split()
    form = ["G", "C"] + A + B + A + ["C", "G"]
    picking(b, form, 0, [0, 2, 3, 2, 4, 2, 3, 2], v=.5)
    tune_a = "D5:1.5 B4:.5 G4:1 A4:1 | B4:3 r:1 | E5:1.5 D5:.5 C5:1 E5:1 | D5:4 | D5:1.5 B4:.5 G4:1 A4:1 | B4:2 G4:1 B4:1 | A4:1 C5:1 B4:1 A4:1 | G4:4 |"
    b.lead(whistle, tune_a, 2, .72, 0, .2)
    b.lead(kalimba, "G5:1.5 F#5:.5 E5:2 | D5:1.5 B4:.5 D5:2 | E5:1 G5:1 E5:1 C5:1 | D5:4 | C5:1.5 B4:.5 A4:1 C5:1 | B4:1.5 A4:.5 G4:1 B4:1 | A4:1 G4:1 E4:1 G4:1 | A4:4 |", 10, .85, 0, .25)
    b.lead(whistle, tune_a, 18, .66, 0, .2)
    b.lead(kalimba, "r:2 D5:1 G5:1 | r:2 E5:1 G5:1 | r:2 E5:1 G5:1 | r:2 F#5:1 A5:1 | r:2 D5:1 G5:1 | r:2 E5:1 G5:1 | r:2 C5:1 E5:1 | r:2 D5:1 G5:1 |", 18, .5, 0, -.45)
    walk(b, form[10:26], 10, [0, 2], v=.45)
    carpet(b, B + A, 10, v=.38)
    return b


def brook():
    b = Band("brook", 60 / 72 / 3, 6, 4 + 8 + 8 + 8 + 8 + 8 + 2)
    A = "A D A E F#m D E A".split()
    B = "F#m A D E F#m A E A".split()
    form = ["A", "D", "A", "D"] + A + A + B + A + B + ["D", "A"]
    picking(b, form, 0, [0, 1, 2, 3, 2, 1], v=.42, low=57, step=1, pan=-.3)
    for i, name in enumerate(form[12:], 12):
        s = voicing(name, 69, 5)
        for k, q in enumerate([0, 2, 1, 3, 2, 4]):
            if i % 2 or k % 2 == 0: b.note(marimba, i * 6 + k, 1, s[q], .22, .5, .35)
    tune_a = "E5:2 C#5:1 A4:2 B4:1 | D5:3 F#5:3 | E5:2 C#5:1 E5:3 | B4:6 | A4:2 C#5:1 F#5:2 E5:1 | D5:2 F#5:1 A5:3 | G#5:2 E5:1 B4:2 D5:1 | C#5:6 |"
    tune_b = "F#5:2 G#5:1 A5:3 | E5:2 C#5:1 A4:3 | D5:2 E5:1 F#5:2 D5:1 | E5:6 | F#5:2 G#5:1 A5:2 F#5:1 | E5:2 C#5:1 A4:2 C#5:1 | B4:2 C#5:1 D5:2 B4:1 | A4:6 |"
    b.lead(bowed, tune_a, 4, .68, 0, .2)
    b.lead(whistle, tune_a, 12, .55, 0, .1)
    b.lead(bowed, tune_b, 20, .7, 0, .2)
    b.lead(bowed, tune_a, 28, .6, 0, .25)
    b.lead(whistle, tune_a, 28, .42, 12, -.1)
    b.lead(bowed, tune_b, 36, .66, 0, .2)
    walk(b, form[4:], 4, [0, 3], v=.5)
    for bar in range(12, 44):
        for k in (0, 2, 3, 5): b.beat_("shaker", bar * 6 + k, .6 if k % 3 == 0 else .35, .4)
    return b


def mountain():
    b = Band("mountain", 1., 4, 24, 5)
    A = "Cmaj7 Em G D C Em Am B7".split()
    B = "G D Em C G D C B7".split()
    form = A + B + A[:6] + ["C", "Em"]
    carpet(b, form, 0, v=.4, low=47)
    for i, name in enumerate(form):
        s = voicing(name, 64, 5)
        for k, q in enumerate([0, 2, 4, 3]):
            b.note(glass, i * 4 + k + (.5 if i % 2 else 0), 1, s[q], .42 - .05 * k, -.5 + .33 * k, .7, .03)
        b.note(bass, i * 4, 3.6, root(name, 28), .5, 0, .2)
    line = "B4:3 E5:1 | G5:4 | F#5:3 D5:1 | A4:4 | G4:2 C5:2 | B4:4 | C5:1 B4:1 A4:2 | F#4:4 |"
    b.lead(bowed, line, 0, .9, -12, .15, .5)
    b.lead(whistle, "D5:3 B4:1 | A4:2 D5:2 | G5:3 F#5:1 | E5:4 | D5:2 G5:2 | F#5:3 A5:1 | G5:2 E5:2 | D#5:4 |", 8, .58, 0, .2, .7)
    b.lead(bowed, "B4:3 E5:1 | G5:4 | F#5:3 D5:1 | A4:4 | G4:2 C5:2 | B4:4 | C5:2 B4:2 | E4:4 |", 16, .85, -12, .1, .5)
    b.lead(whistle, "r:4 | r:2 B5:2 | r:4 | r:2 F#5:2 | r:4 | r:2 G5:2 | r:4 | r:4 |", 16, .3, 0, -.4, .9)
    return b


def marsh():
    b = Band("marsh", 60 / 88, 3, 4 + 8 + 8 + 8 + 8 + 2)
    A = "Dm G Dm C Am G Am Dm".split()
    B = "F C G Dm F C Am Am".split()
    form = ["Dm", "G", "Dm", "G"] + A + A + B + A + ["G", "Dm"]
    for i, name in enumerate(form):
        s = voicing(name, 57, 5)
        for at, q in [(0, 0), (1, 2), (1.5, 1), (2, 3), (2.5, 2)]:
            b.note(marimba, i * 3 + at, .5, s[q], .5 if at else .6, -.3, .3)
        b.note(pizz, i * 3, 1, root(name, 38), .75, .1, .2)
        if i % 2: b.note(pizz, i * 3 + 2, 1, root(name, 38) + 7, .5, .1, .2)
    tune_a = "D4:2 F4:1 | G4:1.5 A4:.5 B4:1 | A4:2 F4:1 | E4:3 | C5:2 A4:1 | B4:1.5 A4:.5 G4:1 | A4:1 F4:1 E4:1 | D4:3 |"
    b.lead(reed, tune_a, 4, .8, 0, .2)
    b.lead(reed, tune_a, 12, .72, 0, .2)
    b.lead(whistle, "r:2 A5:1 | r:3 | r:2 F5:1 | G5:3 | r:3 | r:2 B5:1 | r:3 | A5:2 r:1 |", 12, .32, 0, -.5, .8)
    b.lead(squeeze, "A4:1 C5:1 F5:1 | E5:2 C5:1 | D5:1.5 B4:.5 G4:1 | A4:3 | F5:1 E5:1 C5:1 | E5:1.5 D5:.5 C5:1 | B4:1 C5:1 E4:1 | A4:3 |", 20, .62, 0, .1)
    b.lead(reed, tune_a, 28, .8, 0, .2)
    b.lead(voices, "D4:3 | D4:3 | F4:3 | E4:3 | E4:3 | D4:3 | C4:3 | D4:3 |", 28, .3, 0, -.3, .7)
    carpet(b, form[12:], 12, v=.34)
    for bar in range(12, 36):
        b.beat_("wood", bar * 3 + 2.5, .22, .5, .4)
    return b


def sea():
    b = Band("sea", 60 / 76, 3, 2 + 8 + 8 + 8 + 8 + 2, 4)
    form = ["D", "G"] + CHORDS_A + CHORDS_A2 + CHORDS_B + CHORDS_A2 + ["G", "D"]
    down = -2  # In C
    carpet(b, form, 0, v=.42, low=48, shift=down)
    for i, name in enumerate(form):
        s = voicing(name, 55, 6, down)
        for k, q in enumerate([0, 2, 3, 5, 3, 2]):
            b.note(piano, i * 3 + k * .5, 1.4, s[q], .21 if k else .28, -.25 + .1 * k, .4)
        b.note(bass, i * 3, 2.8, root(name, 28, down), .6, 0, .15)
    b.lead(bowed, THEME_A, 2, 1., down - 12, .15, .5)
    b.lead(squeeze, THEME_A2, 10, .85, down, .2, .45)
    b.lead(bowed, THEME_B, 18, .95, down - 12, .15, .5)
    b.lead(whistle, THEME_B, 18, .4, down, -.2, .6)
    b.lead(squeeze, THEME_A2, 26, .75, down, .2, .45)
    b.lead(bowed, THEME_A2, 26, .55, down - 12, -.1, .5)
    b.lead(voices, "F#4:3 | D4:3 | D4:3 | F#4:3 | G4:3 | E4:3 | F#4:3 | F#4:3 |", 26, .32, down, 0, .8)
    for bar in range(18, 34): b.beat_("timpani", bar * 3, .16 if bar % 2 else .26, 0, .5)
    return b


def night():
    b = Band("night", 60 / 63, 3, 2 + 8 + 8 + 8 + 2, 4)
    A = "F Dm Bb C Am Bb C F".split()
    B = "Bb F Gm C Bb F C C".split()
    form = ["F", "Bb"] + A + B + A + ["Bb", "F"]
    carpet(b, form, 0, v=.42, low=48)
    for i, name in enumerate(form):
        s = voicing(name, 60, 4)
        b.note(guitar, i * 3, 2.6, root(name, 41), .42, -.2, .35, soft=1.6)
        for k in (1, 2): b.note(guitar, i * 3 + k, 1.6, s[k], .3, -.2, .35, soft=1.6)
    line = "C5:2 A4:1 | F4:3 | D5:2 Bb4:1 | C5:3 | E5:2 C5:1 | D5:2 Bb4:1 | A4:1 G4:2 | F4:3 |"
    b.lead(musicbox, line, 2, .8, 12, .2, .55)
    b.lead(whistle, "D5:1 F5:1 D5:1 | C5:3 | Bb4:1 D5:1 Bb4:1 | G4:3 | D5:1 F5:1 G5:1 | F5:2 C5:1 | D5:1 C5:1 Bb4:1 | C5:3 |", 10, .46, 0, .1, .7)
    b.lead(musicbox, line, 18, .7, 12, .2, .55)
    b.lead(voices, "A4:3 | A4:3 | F4:3 | G4:3 | A4:3 | F4:3 | E4:3 | F4:3 |", 18, .4, -12, -.3, .8, vowel="mm")
    return b


def hut():
    """One man, one guitar, and plenty of time."""
    b = Band("hut", 60 / 80, 3, 8 + 8 + 8 + 8)
    form = CHORDS_A + CHORDS_A2 + CHORDS_B + CHORDS_A2
    up = 5  # In G
    for i, name in enumerate(form):
        s = voicing(name, 50, 4, up)
        b.note(guitar, i * 3, 2.8, root(name, 40, up), .6, -.1, .25, soft=1.3)
        for k in (1, 2):
            for q in (1, 2): b.note(guitar, i * 3 + k + q * .018, 1.2, s[q], .5, -.1, .25, soft=1.2)
    for k, text in enumerate([THEME_A, THEME_A2, THEME_B, THEME_A2]):
        b.lead(guitar, text, k * 8, .8, up - 12 if k != 2 else up - 12, .15, .3, 1.2, soft=.8)
    return b


def prologue():
    """The same tune in the city, where it is always raining a little."""
    b = Band("prologue", 60 / 66, 3, 24, 4)
    sad_a, sad_b = "Bm G Em7 F#m G Em7 C#m7b5 F#7".split(), "Bm G Em7 F#m G F#7 Bm Bm".split()
    form = sad_a + sad_b + "G D Em Bm G D G A".split()
    for i, name in enumerate(form):
        s = voicing(name, 54, 4)
        b.note(piano, i * 3, 2.9, root(name, 35), .42, -.15, .45)
        for k, q in ((1, 1), (2, 2)): b.note(piano, i * 3 + k, 1.9, s[q], .26, -.05, .45)
    b.lead(piano, "B4:1 D5:1 E5:1 | F#5:2 D5:1 | E5:1.5 D5:.5 B4:1 | A4:3 | B4:1 D5:1 F#5:1 | G5:2 F#5:1 | E5:1 D5:1 B4:1 | C#5:3 |", 0, .55, 0, .15, .5)
    b.lead(piano, "B4:1 D5:1 E5:1 | F#5:2 D5:1 | E5:1.5 D5:.5 B4:1 | A4:3 | B4:1 D5:1 E5:1 | F#5:1.5 E5:.5 A#4:1 | B4:3 | r:3 |", 8, .53, 0, .15, .5)
    b.lead(bowed, "B4:3 | D5:3 | B4:3 | C#5:3 | B4:3 | C#5:3 | D5:3 | B4:3 |", 8, .36, -12, -.3, .6)
    b.lead(guitar, "B4:1 D5:1 G5:1 | F#5:2 D5:1 | E5:1.5 D5:.5 B4:1 | D5:3 | G5:1 F#5:1 E5:1 | F#5:2 D5:1 | E5:1 D5:1 B4:1 | A4:3 |", 16, 1.25, 0, .2, .4)
    carpet(b, form[8:], 8, v=.4)
    return b


# ---- The three legends. Each is two loops of the same length: the dance, and what is added when it gets wild. ----

def pair(name, beat, bar, bars):
    return Band(name, beat, bar, bars, 0), Band(name + "_wild", beat, bar, bars, 0)


def whale():
    """A shanty for somebody who has been hunted by people who sang them. He has learnt the tune, and sings along."""
    b, w = pair("whale", 60 / 100 / 3, 6, 32)
    A, B = "Dm Dm C Am Dm F A Dm".split(), "F C Gm A F C A Dm".split()
    form = A + B + A + B
    tune_a = "A4:2 A4:1 D5:2 E5:1 | F5:2 E5:1 D5:3 | E5:2 D5:1 C5:2 G4:1 | A4:6 | A4:2 A4:1 D5:2 E5:1 | F5:2 G5:1 A5:3 | G5:2 E5:1 C#5:2 E5:1 | D5:6 |"
    tune_b = "A5:3 F5:2 A5:1 | G5:3 E5:3 | Bb4:2 D5:1 G5:2 F5:1 | E5:6 | A5:3 F5:2 A5:1 | G5:2 F5:1 E5:2 C5:1 | C#5:2 D5:1 E5:2 G5:1 | D5:6 |"
    b.lead(squeeze, tune_a, 0, .8, 0, .15, .2)
    b.lead(squeeze, tune_b, 8, .8, 0, .15, .2)
    b.lead(bowed, tune_a, 16, .8, 0, .2, .25)
    b.lead(squeeze, tune_b, 24, .75, 0, .1, .2)
    b.lead(bowed, tune_b, 24, .5, -12, .25, .25)
    for i, name in enumerate(form):
        s = voicing(name, 53, 3)
        b.note(tuba, i * 6, 2.2, root(name, 33), 1.15, 0, .1)
        b.note(tuba, i * 6 + 3, 2.2, root(name, 33) + (7 if i % 2 == 0 else 0), .95, 0, .1)
        for k in (2, 5):
            for n in s: b.note(squeeze, i * 6 + k, .7, n, .4, -.35, .15)
        b.beat_("stomp", i * 6, .8)
        b.beat_("stomp", i * 6 + 3, .5)
        # He answers at the end of each line, in his own time.
        if i % 4 == 3:
            b.m.add(whale_song(i), (i * 6 + 1) * b.beat, -.4, .9, .55)
    for i, name in enumerate(form):
        for k in (3,): w.beat_("clap", i * 6 + k, .9, .2)
        for k in range(6): w.beat_("shaker", i * 6 + k, .9 if k % 3 == 0 else .5, .45)
        w.beat_("drum", i * 6, .8); w.beat_("drum", i * 6 + 4, .45); w.beat_("drum", i * 6 + 5, .55)
        s = voicing(name, 69, 4)
        for k, q in enumerate([0, 1, 2, 3, 2, 1]): w.note(whistle, i * 6 + k, .8, s[q], .36, -.45, .25)
        if i % 4 == 3:  # Everybody: hey!
            for n in voicing(name, 57, 3): w.note(voices, i * 6 + 3, 1.3, n, .34, 0, .3, vowel="hey", a=.03, r=.15)
    return b, w


def whale_song(seed):
    r = rng("song", seed)
    t = times(2.2)
    f = 190 * 2 ** ((5 * np.sin(np.pi * t / 2.2) ** 2 + 2 * np.sin(TAU * 1.1 * t + r.random() * 6) + 7 * np.clip((t - 1.5) / .6, 0, 1) ** 2) / 12)
    p = TAU * np.cumsum(f) / SR
    x = np.sin(p) + .4 * np.sin(2 * p) + .15 * np.sin(3 * p)
    return fade(x * np.sin(np.pi * t / 2.2) ** .8 * .4, .1, .3)


def kraken():
    """A tango. It takes two, and she has arms for five of them."""
    b, w = pair("kraken", 60 / 116, 4, 32)
    A, B = "Am Am E7 Am Am Dm E7 Am".split(), "F C E7 Am Dm Am B7 E7".split()
    form = A + B + A + B
    tune_a = "E5:.5 D#5:.5 E5:1 C5:1 A4:1 | B4:1.5 C5:.5 A4:2 | D5:.5 C#5:.5 D5:1 B4:1 G#4:1 | A4:1.5 B4:.5 E4:2 | E5:.5 D#5:.5 E5:1 A5:1 G#5:1 | F5:1.5 E5:.5 D5:2 | C5:.5 B4:.5 A4:1 G#4:1 B4:1 | A4:3 r:1 |"
    tune_b = "A5:1 F5:.5 G5:.5 A5:2 | G5:1 E5:.5 F5:.5 G5:2 | G#5:1 E5:.5 F5:.5 G#5:2 | A5:3 r:1 | F5:1 D5:.5 E5:.5 F5:2 | E5:1 C5:.5 D5:.5 E5:2 | D#5:1 F#5:1 A5:1 F#5:1 | E5:3 r:1 |"
    b.lead(squeeze, tune_a, 0, .85, 0, .15, .2, .8)
    b.lead(bowed, tune_b, 8, .85, 0, .2, .3)
    b.lead(squeeze, tune_a, 16, .85, 0, .15, .2, .8)
    b.lead(bowed, tune_a, 16, .5, -12, .3, .3)
    b.lead(bowed, tune_b, 24, .8, 0, .2, .3)
    b.lead(squeeze, tune_b, 24, .5, 0, -.1, .2, .85)
    for i, name in enumerate(form):
        s = voicing(name, 52, 4)
        for at, v in ((0, 1.4), (1.5, .95), (2, 1.1), (3, .95)):  # The habanera under every tango
            b.note(pizz, i * 4 + at, 1, root(name, 33) + (7 if at in (1.5, 3) else 0), v, 0, .12)
        for at in (1, 2, 3, 3.5):
            for n in s[1:]: b.note(pizz, i * 4 + at, .5, n + 0, .28, -.35, .2)
        b.beat_("castanet", i * 4 + 1.5, .6, .45); b.beat_("castanet", i * 4 + 3, .5, .45); b.beat_("castanet", i * 4 + 3.5, .6, .45)
        # Suckers. Pop, pop.
        b.beat_("sucker", i * 4 + 2.5, .55, -.5, .25)
        if i % 2: b.beat_("sucker", i * 4 + 3.25, .4, .5, .25); b.beat_("sucker", i * 4 + 3.75, .6, -.2, .25)
    for i, name in enumerate(form):
        s = voicing(name, 64, 4)
        for k in range(8): w.note(bowed, i * 4 + k * .5, .3, s[[0, 2, 1, 2, 3, 2, 1, 2][k]], .42, -.4, .2, dark=.8)
        for at, v in ((0, 1.), (1.5, .6), (2, .75), (3, .7)): w.beat_("drum", i * 4 + at, v)
        for k in range(16): w.beat_("castanet", i * 4 + k * .25, (.55 if k % 4 == 0 else .25) if k % 4 != 3 else .12, .5)
        w.beat_("clap", i * 4 + 2, .6, .1)
        if i % 8 == 7:
            for k in range(4): w.beat_("sucker", i * 4 + 3 + k * .25, .5 + .15 * k, -.6 + .4 * k, .3)
    return b, w


def sleeper():
    """A lullaby that keeps being interrupted. Somebody is trying to sleep to it, and somebody snores."""
    b, w = pair("sleeper", 60 / 92, 4, 32)
    A, B = "Cm Cm Ab G7 Cm Fm G7 Cm".split(), "Fm Cm G7 Cm Ab Eb Dm7b5 G7".split()
    form = A + B + A + B
    tune_a = "G4:2 Eb5:2 | D5:1 Eb5:1 C5:2 | C5:2 Ab4:1 C5:1 | B4:4 | G4:2 Eb5:2 | F5:1 Eb5:1 C5:2 | B4:1 C5:1 D5:1 F5:1 | Eb5:2 C5:2 |"
    tune_b = "Ab5:2 F5:2 | G5:2 Eb5:2 | F5:1 D5:1 B4:1 D5:1 | C5:4 | C5:1 Eb5:1 Ab5:2 | G5:1 Bb4:1 Eb5:2 | F5:2 D5:1 Ab4:1 | G4:4 |"
    for bar, text, how in ((0, tune_a, "box"), (8, tune_b, "glide"), (16, tune_a, "glide"), (24, tune_b, "box")):
        if how == "glide":
            b.m.add(glide(tune(text)[0], b.beat, .75), bar * 4 * b.beat, .2, .5)
        else:
            b.lead(musicbox, text, bar, 1., 12, .2, .4)
            b.lead(reed, text, bar, .55, -12, -.15, .3)
    for i, name in enumerate(form):
        s = voicing(name, 55, 3)
        b.note(tuba, i * 4, .8, root(name, 29), 1., 0, .15)
        b.note(tuba, i * 4 + 2, .8, root(name, 29) + (7 if i % 2 == 0 else -5), .85, 0, .15)
        for at in (1, 3):
            for n in s: b.note(reed, i * 4 + at, .32, n, .36, -.35, .2)
            b.beat_("brush", i * 4 + at, .9, .3)
        b.beat_("stomp", i * 4, .5)
        if i % 2 == 0: b.m.add(snore(i, True), (i * 4 + .1) * b.beat, -.3, .3, .34)
        else: b.m.add(snore(i, False), (i * 4 + .1) * b.beat, -.3, .3, .3)
    for i, name in enumerate(form):
        for k, n in enumerate(voicing(name, 48, 4)):
            w.note(organ, i * 4, 3.7, n, .7, -.3 + .2 * k, .5)
        for n in voicing(name, 60, 3): w.note(voices, i * 4 + .0, 3.4, n, .32, 0, .6, vowel="ah", a=.12, r=.3)
        w.beat_("timpani", i * 4, 1., 0, .4)
        w.beat_("timpani", i * 4 + 2.5, .5, 0, .4); w.beat_("timpani", i * 4 + 3, .6, 0, .4)
        for k in range(4): w.beat_("drum", i * 4 + k, .5); w.beat_("shaker", i * 4 + k + .5, .9, .4)
        # Alarm clock, far too early.
        if i % 8 == 7:
            for k in range(8): w.note(musicbox, i * 4 + 2 + k * .25, .2, 91 if k % 2 else 88, .4, .5, .3)
    return b, w


def snore(seed, inwards):
    r = rng("snore", seed)
    t = times(2.1)
    rate = (26 if inwards else 19) * (1 + .15 * np.sin(np.pi * t / 2.1))
    flutter = (.5 + .5 * np.sin(TAU * np.cumsum(rate) / SR)) ** 3
    x = r.normal(size=len(t))
    x = band(x, 140, 420) * (.25 + flutter) * 1.2 if inwards else band(x, 300, 1300, 1) * (.5 + .3 * flutter) * .7
    if not inwards:  # A small whistle on the way out
        x = x + .1 * np.sin(TAU * np.cumsum(900 - 260 * t / 2.1) / SR) * np.clip(t / .3, 0, 1)
    return fade(x * np.sin(np.pi * t / 2.1) ** 1.3 * .8, .05, .2)


CALM = [title, forest, brook, mountain, marsh, sea, night, hut, prologue]
LEGENDS = [whale, kraken, sleeper]
