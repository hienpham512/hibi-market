#!/usr/bin/env python3
"""HIBI Market's placeholder Japanese voices (D231; the owner: "character voices in Japanese"). Short market lines,
spoken by the macOS Japanese voices (`say`), shaped with ffmpeg (children higher, spirits lower with an echo).
PLACEHOLDERS ONLY: Apple's system voices are not licensed for a sold game. Replace them with recorded voice actors
before release (docs/decisions.md D231).

  python3 tools/audio/generate_voices.py
Writes assets/audio/voice/<set>/<line>.ogg (needs macOS `say` and ffmpeg).
"""
import os
import re
import subprocess
import tempfile

OUT = "assets/audio/voice"
# D544 (the owner's list: "short, cute, friendly; in Japanese, clearly"): the market's lines. order and yay stay for
# the farm's helpers and the orders (D231).
# D549 (the owner: "faster, happy, longer at the end"): the endings drawn out, as cheerful sellers call.
LINES = {
    "welcome": "いらっしゃいませー！",       # sellers
    "hello": "こんにちはー！",
    "morning": "おはようございまーす！",    # early day
    "thanks": "ありがとうございまーす！",
    "thanks_casual": "ありがとー！",        # customers, casual
    "yum": "おいしーい！",
    "buy": "これくださーい！",
    "come_again": "また来てねー！",
    "itterasshai": "いってらっしゃーい！",
    "bye": "さようならー！",
    "dozo": "どうぞー！",
    "kawaii": "かわいいー！",
    "order": "お願いしまーす！",
    "yay": "やったー！",
}
# voice set -> [macOS voice, pitch factor, spirit echo]
SETS = {
    # (D545, the owner: "happy voices": everyone a little higher, brighter and quicker: smiling, still clear)
    "girl": ["Flo (Japanese (Japan))", 1.12, False],
    "boy": ["Reed (Japanese (Japan))", 1.12, False],
    "woman_a": ["Kyoko", 1.08, False],
    "woman_b": ["Shelley (Japanese (Japan))", 1.08, False],
    "woman_c": ["Sandy (Japanese (Japan))", 1.08, False],
    "man_a": ["Eddy (Japanese (Japan))", 1.05, False],
    "man_b": ["Rocko (Japanese (Japan))", 1.05, False],
    "man_c": ["Reed (Japanese (Japan))", 1.03, False],
    "grandma": ["Grandma (Japanese (Japan))", 1.0, False, "[[pbas 60]][[pmod 80]]"],
    # D548 (the owner: "the Japanese voice background: only the young girl and boy, the little girl and boy, the grandmother")
    # D550 (the owner: "higher, happy, the end drawn out like real Japanese sellers"): the voice's own pitch and a wide,
    # sing-song intonation ([[pbas]] [[pmod]]: clearer than shifting the recording), the children a touch smaller
    # D551 (the owner: "the voice sounds weird: like a real human voice; keep only the young girl and the young boy"):
    # the voices as they are, no pitch commands, no stretching (that sounded robotic); the long endings in the text
    # D556 (the owner: "a young girl about 18, a high tone, talking like hellooooo, thank youuuuu"): the voice's own
    # pitch raised (no sing-song), every line ending in a held vowel the voice reads itself (ーーー)
    "young_girl": ["Flo (Japanese (Japan))", 1.0, False, "[[pbas 57]]", "natural", "held"],  # (D556: "clarity": a touch lower, slower)
    "young_boy": ["Reed (Japanese (Japan))", 1.0, False, "", "natural"],
    "little_girl": ["Flo (Japanese (Japan))", 1.05, False, "[[pbas 64]][[pmod 90]]"],
    "little_boy": ["Reed (Japanese (Japan))", 1.06, False, "[[pbas 60]][[pmod 85]]"],
    "grandpa": ["Grandpa (Japanese (Japan))", 1.04, False],
    "spirit_f": ["Kyoko", 0.95, True],
    "spirit_m": ["Grandpa (Japanese (Japan))", 0.94, True],
}


def draw_out(path, tmp, tail_s=0.22, stretch=3.4):
    """D550: the line's last vowel held, as a seller calls いらっしゃいませ〜: the last `tail_s` of its voiced part
    slowed `stretch` times (its pitch kept), joined on smoothly, fading out at the end."""
    wav = os.path.join(tmp, "draw_in.wav")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", path, "-af",
                    "silenceremove=start_periods=1:start_threshold=-45dB,areverse,silenceremove=start_periods=1:start_threshold=-45dB,areverse",
                    "-ac", "1", "-ar", "22050", wav], check=True)
    dur = float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", wav],
                               capture_output=True, text=True, check=True).stdout)
    cut = max(0.1, dur - tail_s)
    head, tail, out = (os.path.join(tmp, n) for n in ("draw_head.wav", "draw_tail.wav", "draw_out.wav"))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-t", f"{cut + 0.03:.3f}", head], check=True)
    tempo = 1.0 / stretch
    chain = []
    while tempo < 0.5:  # (atempo takes 0.5..2 a step)
        chain.append("atempo=0.5")
        tempo /= 0.5
    chain.append(f"atempo={tempo:.3f}")
    held = tail_s * stretch
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-ss", f"{cut:.3f}", "-i", wav, "-af",
                    ",".join(chain) + f",afade=t=out:st={held * 0.45:.3f}:d={held * 0.55:.3f}", tail], check=True)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", head, "-i", tail, "-filter_complex", "acrossfade=d=0.03:c1=tri:c2=tri", out],
                   check=True)
    return out


def main():
    tmp = tempfile.mkdtemp()
    for name, spec in SETS.items():
        voice, pitch, echo = spec[:3]
        embed = spec[3] if len(spec) > 3 else ""
        natural = len(spec) > 4  # (D551: the background voices: the natural voice, a natural speed, no effects)
        drawn = len(spec) > 3 and not natural  # (D550: the other tuned voices draw their last vowel out)
        os.makedirs(os.path.join(OUT, name), exist_ok=True)
        for line, text in LINES.items():
            raw = os.path.join(tmp, f"{name}_{line}.aiff")
            said = text
            if len(spec) > 5 and spec[5] == "held":  # (D556: the last vowel held: こんにちはーーー！)
                said = re.sub(r"ー*[！!]$", "ーーー！", text)
            subprocess.run(["say", "-v", voice, "-r", "160" if natural else "240", "-o", raw, embed + said], check=True)
            if drawn:
                raw = draw_out(raw, tmp)  # (D544 clear; D545, D546 the owner: "faster")
            filters = [f"asetrate=22050*{pitch}", "aresample=32000", f"atempo={1 / pitch:.3f}"] if pitch != 1.0 else ["aresample=32000"]
            if echo:
                filters += ["aecho=0.8:0.6:110:0.22"]  # (D544: one light echo, the words still clear)
            if not echo:  # (D545: a brighter, smiling tone: a lift in the presence, less boom)
                filters += ["equalizer=f=3200:t=h:width=2400:g=4", "equalizer=f=180:t=h:width=120:g=-3"]
            filters += ["loudnorm=I=-17:TP=-2:LRA=7", "aresample=32000"]  # (D544: every line as loud as the next)
            filters += ["highpass=f=90", "afade=t=out:st=0:d=0.01:curve=tri"]
            out = os.path.join(OUT, name, line + ".ogg")
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", raw, "-af", ",".join(filters[:-1]), "-ac", "2",
                            "-c:a", "vorbis", "-strict", "-2", "-q:a", "4", out], check=True)
        print("VOICE", name)


if __name__ == "__main__":
    main()
