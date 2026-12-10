#!/usr/bin/env python3
"""HIBI Market's placeholder Japanese voices (D231; the owner: "character voices in Japanese"). Short market lines,
spoken by the macOS Japanese voices (`say`), shaped with ffmpeg (children higher, spirits lower with an echo).
PLACEHOLDERS ONLY: Apple's system voices are not licensed for a sold game. Replace them with recorded voice actors
before release (docs/decisions.md D231).

  python3 tools/audio/generate_voices.py
Writes assets/audio/voice/<set>/<line>.ogg (needs macOS `say` and ffmpeg).
"""
import os
import subprocess
import tempfile

OUT = "assets/audio/voice"
LINES = {
    "hello": "こんにちは！",
    "welcome": "いらっしゃいませ！",
    "buy": "これください！",
    "thanks": "ありがとう！",
    "yum": "わあ、おいしそう！",
    "order": "お願いします！",
    "yay": "やったー！",
    "bye": "またね！",
}
# voice set -> [macOS voice, pitch factor, spirit echo]
SETS = {
    "girl": ["Flo (Japanese (Japan))", 1.14, False],
    "boy": ["Reed (Japanese (Japan))", 1.2, False],
    "woman_a": ["Kyoko", 1.0, False],
    "woman_b": ["Shelley (Japanese (Japan))", 1.0, False],
    "woman_c": ["Sandy (Japanese (Japan))", 1.0, False],
    "man_a": ["Eddy (Japanese (Japan))", 1.0, False],
    "man_b": ["Rocko (Japanese (Japan))", 1.0, False],
    "man_c": ["Reed (Japanese (Japan))", 0.96, False],
    "grandma": ["Grandma (Japanese (Japan))", 1.0, False],
    "grandpa": ["Grandpa (Japanese (Japan))", 1.0, False],
    "spirit_f": ["Kyoko", 0.9, True],
    "spirit_m": ["Grandpa (Japanese (Japan))", 0.88, True],
}


def main():
    tmp = tempfile.mkdtemp()
    for name, (voice, pitch, echo) in SETS.items():
        os.makedirs(os.path.join(OUT, name), exist_ok=True)
        for line, text in LINES.items():
            raw = os.path.join(tmp, f"{name}_{line}.aiff")
            subprocess.run(["say", "-v", voice, "-o", raw, text], check=True)
            filters = [f"asetrate=22050*{pitch}", "aresample=32000", f"atempo={1 / pitch:.3f}"] if pitch != 1.0 else ["aresample=32000"]
            if echo:
                filters += ["aecho=0.8:0.7:120|260:0.35|0.2", "volume=0.9"]
            filters += ["highpass=f=90", "afade=t=out:st=0:d=0.01:curve=tri"]
            out = os.path.join(OUT, name, line + ".ogg")
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", raw, "-af", ",".join(filters[:-1]), "-ac", "2",
                            "-c:a", "vorbis", "-strict", "-2", "-q:a", "4", out], check=True)
        print("VOICE", name)


if __name__ == "__main__":
    main()
