"""Makes every sound in godot/sound/. Run from anywhere: python3 tools/sound/build.py [names...]
Needs numpy, scipy and ffmpeg."""
import subprocess, sys, wave as wavefile
from pathlib import Path
from synth import *
import tunes

OUT = Path(__file__).resolve().parents[2] / "godot" / "sound"


def weight(x):
    """How loud it seems, roughly as an ear hears it, in dB. The quiet parts do not count."""
    y = band(band(x if x.ndim > 1 else x[None], 60, None, 1), 1500, None, 1) * .8 + band(x if x.ndim > 1 else x[None], 60, None, 1)
    n = int(.4 * SR)
    power = (y ** 2).sum(0)
    if len(power) < n: power = np.pad(power, (0, n - len(power)))
    total = np.concatenate([[0], np.cumsum(power)])
    blocks = ((total[n:] - total[:-n]) / n)[::n // 4]
    blocks = blocks[blocks > blocks.max() * .03]
    return 10 * np.log10(blocks.mean() + 1e-12)


def save(name, x, quality, gain):
    x = np.atleast_2d(x) * gain
    # Round the very tops instead of cutting them.
    x = np.where(np.abs(x) > .7, np.sign(x) * (.7 + .27 * np.tanh((np.abs(x) - .7) / .27)), x)
    OUT.mkdir(exist_ok=True)
    data = (x.T * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", str(len(x)), "-i", "-",
                    "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
                    "-c:a", "libvorbis", "-q:a", str(quality), str(OUT / (name + ".ogg"))], input=data, check=True)
    print("%-14s %6.1f s  %6.0f kB  top %.2f" % (name, x.shape[1] / SR, (OUT / (name + ".ogg")).stat().st_size / 1000, np.abs(x).max()), flush=True)


def music(want):
    for piece in tunes.CALM:
        if want(piece.__name__):
            x = piece().m.done()
            save("music_" + piece.__name__, x, 2, 10 ** ((-19 - weight(x)) / 20))
    for piece in tunes.LEGENDS:
        if want(piece.__name__):
            calm, wild = (b.m.done(1.1) for b in piece())
            gain = 10 ** ((-17 - weight(calm)) / 20)
            # Never so loud that it drowns the dance.
            more = gain * min(1, 10 ** ((weight(calm) - 1 - weight(wild)) / 20))
            save("music_" + piece.__name__, calm, 2, gain)
            save("music_" + piece.__name__ + "_wild", wild, 2, more)


if __name__ == "__main__":
    names = sys.argv[1:]
    want = lambda n: not names or n in names
    music(want)
    try:
        import noises
    except ImportError:
        noises = None
    if noises: noises.build(save, weight, want)
