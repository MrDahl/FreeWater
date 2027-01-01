# The sound of FreeWater

Every sound and every piece of music is made here, by calculation. There are no samples, no recordings and no borrowed tunes, so nothing needs a licence or a credit.

- `synth.py`: the instruments. Strings, reeds, voices and drums built from sine waves and noise.
- `tunes.py`: the music, written for the game. One tune runs through the title, the hut, the prologue and the sea.
- `noises.py`: water, weather, animals, tackle and the small fanfares.
- `build.py`: makes the files in `godot/sound/`. `python3 tools/sound/build.py` makes all of them, `python3 tools/sound/build.py forest plop` only those. Needs numpy, scipy and ffmpeg. The result is the same every time.

Each legend has two loops of exactly the same length: the dance, and `_wild`, which is faded in when the line runs or is about to break.
