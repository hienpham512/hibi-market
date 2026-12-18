#!/usr/bin/env python3
"""HIBI Market's placeholder music and ambient loops (D231; docs/music-sound.md: "in-house generated placeholder music
until the composer's tracks exist"). Everything is synthesized here from math, no samples or recordings:
  koto        plucked zither: decaying harmonics, the higher ones fading faster, a soft attack click
  shamisen    brighter, shorter pluck with a little sawari buzz
  shakuhachi  breathy bamboo flute: a slow swell, vibrato that grows, breath noise
  shinobue    the festival flute: higher and brighter
  taiko       a deep drum: a falling sine and a thump of noise
  kane / rin  temple bells: inharmonic partials ringing long
  pad         soft held chords for the night
  music box   a toy celesta's bright tine, for the night lullabies (D233)
Melodies are built from short motifs in Japanese scales (the bright yo; the night tracks are cute lullabies too, D233), four phrases a track, over
drones and koto arpeggios, then put in a small room (convolution reverb) and made to loop without a seam.
Deterministic (fixed seeds): the same files every run.

  python3 tools/audio/generate_music.py            (everything)
  python3 tools/audio/generate_music.py market_day farm_night
Writes assets/audio/music/<id>.ogg and assets/audio/ambient/<id>.ogg (needs ffmpeg).
"""
import os
import subprocess
import sys
import wave

import numpy as np

RATE = 32000
MUSIC_DIR = "assets/audio/music"
AMBIENT_DIR = "assets/audio/ambient"

YO = [0, 2, 5, 7, 9]          # Japanese "yo" (bright, folk)
MIYAKO = [0, 1, 5, 7, 8]      # "miyako-bushi" (in scale: dusky, mysterious)
MINYO = [0, 3, 5, 7, 10]      # D542: the min'yō folk pentatonic (warm, relaxed: the owner's shamisen-ambient reference)


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12.0)


def t_axis(seconds):
    return np.arange(int(seconds * RATE)) / RATE


# --- instruments ---------------------------------------------------------------------------------------------------

def koto(f, dur, vel=1.0, bright=1.0, bend=0.0):
    t = t_axis(dur + 1.6)
    out = np.zeros_like(t)
    pitch = f * (1.0 + bend * np.exp(-t * 18.0))  # (oshide: the string pressed, easing back)
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    for n in range(1, 11):
        amp = (1.0 / n ** (1.35 / bright)) * (0.6 if n == 2 else 1.0)
        decay = 2.2 + 1.1 * n
        out += amp * np.sin(phase * n * (1 + 0.0007 * n * n)) * np.exp(-t * decay)
    click = np.random.default_rng(int(f * 10)).normal(0, 1, len(t)) * np.exp(-t * 900) * 0.25
    out = (out + click) * np.minimum(1.0, t * 600)
    return out * vel * 0.32


def shamisen(f, dur, vel=1.0, slide=0.0, warm=False):
    """D542: `slide` semitones below, gliding up into the note (suri); `warm`: rounder, longer ringing (the ambient
    tracks' lead)."""
    t = t_axis(dur + (1.4 if warm else 0.8))
    out = np.zeros_like(t)
    pitch = f * 2 ** (-slide * np.exp(-t * 22.0) / 12.0)
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    for n in range(1, 14):
        amp = 1.0 / n ** (1.15 if warm else 0.8)
        out += amp * np.sin(phase * n) * np.exp(-t * ((2.6 + 1.2 * n) if warm else (5.0 + 1.6 * n)))
    buzz = np.sin(2 * np.pi * f * 3 * t + 0.6 * np.sin(2 * np.pi * f * 0.5 * t)) * np.exp(-t * 9) * 0.25  # (sawari)
    return (out + buzz) * np.minimum(1.0, t * 900) * vel * 0.22


def breath(n, seed, lo=0.02, hi=0.25):
    """Band-limited noise (FFT mask): lo..hi as fractions of the Nyquist frequency."""
    x = np.random.default_rng(seed).normal(0, 1, n)
    spec = np.fft.rfft(x)
    freqs = np.linspace(0, 1, len(spec))
    spec *= (freqs > lo) & (freqs < hi)
    return np.fft.irfft(spec, n)


def flute(f, dur, vel=1.0, kind="shakuhachi"):
    t = t_axis(dur + 0.3)
    attack = 0.14 if kind == "shakuhachi" else 0.05
    env = np.minimum(1.0, t / attack) * np.clip((dur + 0.25 - t) / 0.25, 0, 1)
    vib = 1 + (0.006 if kind == "shakuhachi" else 0.004) * np.sin(2 * np.pi * 5.2 * t) * np.minimum(1, t / 0.5)
    phase = 2 * np.pi * np.cumsum(f * vib) / RATE
    if kind == "shakuhachi":
        tone = np.sin(phase) + 0.28 * np.sin(2 * phase) + 0.08 * np.sin(3 * phase)
        air = breath(len(t), int(f), 0.01, 0.12) * 0.10
    else:
        tone = np.sin(phase) + 0.18 * np.sin(2 * phase) + 0.12 * np.sin(3 * phase)
        air = breath(len(t), int(f) + 7, 0.05, 0.3) * 0.05
    return (tone + air * (1.5 - env)) * env * vel * 0.22


def taiko(dur=0.9, vel=1.0, high=False):
    t = t_axis(dur)
    f0, f1 = (190.0, 110.0) if high else (110.0, 52.0)
    sweep = f1 + (f0 - f1) * np.exp(-t * 18)
    body = np.sin(2 * np.pi * np.cumsum(sweep) / RATE) * np.exp(-t * (7 if high else 4.5))
    thump = breath(len(t), 3 if high else 5, 0.0, 0.05) * np.exp(-t * 30) * 0.6
    return (body + thump) * vel * 0.5


def bell(f, dur=4.0, vel=1.0):
    t = t_axis(dur)
    out = np.zeros_like(t)
    for ratio, amp, decay in ((1.0, 1.0, 0.7), (2.76, 0.45, 1.3), (5.40, 0.25, 2.2), (8.93, 0.12, 3.5), (0.5, 0.2, 0.5)):
        out += amp * np.sin(2 * np.pi * f * ratio * t) * np.exp(-t * decay)
    return out * np.minimum(1, t * 800) * vel * 0.18


def music_box(f, dur, vel=1.0):
    """D233: a music box / toy celesta: a bright tine, its octave and a little shimmer, ringing out softly."""
    t = t_axis(dur + 2.0)
    out = np.zeros_like(t)
    for ratio, amp, decay in ((1.0, 1.0, 1.8), (2.0, 0.45, 2.6), (3.0, 0.18, 3.8), (4.2, 0.10, 5.5), (6.27, 0.05, 8.0)):
        out += amp * np.sin(2 * np.pi * f * ratio * t) * np.exp(-t * decay)
    return out * np.minimum(1, t * 1500) * vel * 0.20


def chanchiki(dur=0.3, vel=1.0):
    """D234: the festival's little hand gong (atarigane): a bright metallic ting."""
    t = t_axis(dur)
    out = np.zeros_like(t)
    for ratio, amp in ((1.0, 1.0), (2.41, 0.6), (3.87, 0.4), (5.13, 0.25)):
        out += amp * np.sin(2 * np.pi * 1850.0 * ratio * t)
    return out * np.exp(-t * 26) * np.minimum(1, t * 3000) * vel * 0.10


def sub(f, dur, vel=1.0):
    """D542: a soft sub-bass under the pads (a sine and its octave, slow in and out)."""
    t = t_axis(dur)
    env = np.minimum(1, t / 0.8) * np.minimum(1, (dur - t) / 1.2)
    return (np.sin(2 * np.pi * f * t) + 0.25 * np.sin(4 * np.pi * f * t)) * env * vel * 0.09


def warm_pad(fs, dur, vel=1.0):
    """D542: the ambient bed: a wide, slowly breathing chord (detuned voices, a slow swell), long fades so the chords
    melt into each other."""
    t = t_axis(dur)
    env = np.minimum(1, t / 2.2) * np.minimum(1, (dur - t) / 2.2)
    swell = 0.8 + 0.2 * np.sin(2 * np.pi * t / 6.0)
    out = np.zeros_like(t)
    for f in fs:
        for det in (-0.16, -0.05, 0.06, 0.15):
            ff = f * 2 ** (det / 12)
            out += np.sin(2 * np.pi * ff * t) + 0.12 * np.sin(4 * np.pi * ff * t) + 0.04 * np.sin(6 * np.pi * ff * t)
    return out * env * swell * vel * 0.035 / max(1, len(fs))


def pad(fs, dur, vel=1.0):
    t = t_axis(dur)
    env = np.minimum(1, t / 1.2) * np.minimum(1, (dur - t) / 1.2)
    out = np.zeros_like(t)
    for f in fs:
        for det in (-0.12, 0.0, 0.11):
            ff = f * 2 ** (det / 12)
            out += np.sin(2 * np.pi * ff * t) + 0.2 * np.sin(4 * np.pi * ff * t)
    return out * env * vel * 0.04 / max(1, len(fs))


# --- the mixer -----------------------------------------------------------------------------------------------------

class Track:
    def __init__(self, seconds):
        self.n = int(seconds * RATE)
        self.buf = np.zeros(self.n + RATE * 6)

    def add(self, at, sound, pan=0.0):
        i = int(at * RATE)
        j = min(len(self.buf), i + len(sound))
        self.buf[i:j] += sound[: j - i]


def reverb(x, seconds=2.2, wet=0.28, seed=11):
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    ir = np.random.default_rng(seed).normal(0, 1, n) * np.exp(-t * 3.2)
    ir[0] = 0
    size = 1 << int(np.ceil(np.log2(len(x) + n)))
    y = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(ir, size), size)[: len(x)]
    y /= max(1e-9, np.max(np.abs(y))) / max(1e-9, np.max(np.abs(x)))
    return x * (1 - wet) + y * wet


def finish(track, loop_seconds, wet=0.28, room=2.2):
    """A seamless loop: what rings past the end is laid back over the start; then a soft limiter."""
    n = int(loop_seconds * RATE)
    x = reverb(track.buf, seconds=room, wet=wet)
    loop = x[:n].copy()
    tail = x[n:]
    loop[: len(tail)] += tail[: n]
    peak = np.max(np.abs(loop))
    loop = np.tanh(loop / peak * 1.4) / np.tanh(1.4) * 0.85
    return loop


def write_ogg(path, samples):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    wav = path[:-4] + ".tmp.wav"
    with wave.open(wav, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((np.clip(samples, -1, 1) * 32000).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-ac", "2", "-c:a", "vorbis", "-strict", "-2", "-q:a", "5", path], check=True)
    os.remove(wav)
    print("WROTE", path, "%.1f s" % (len(samples) / RATE))


# --- composing -----------------------------------------------------------------------------------------------------

RHYTHMS = [[1, 0.5, 0.5, 1, 1], [0.5, 0.5, 1, 2], [1.5, 0.5, 1, 1], [1, 1, 2], [0.5, 0.5, 0.5, 0.5, 2], [2, 1, 1]]
SPARSE = [[2, 1, 1], [1.5, 0.5, 2], [3, 1], [1, 1, 2], [2, 2], [1, 3]]  # (D542: room between the notes)


def degree(root, scale, d):
    octave, step = divmod(d, len(scale))
    return root + 12 * octave + scale[step]


def phrase(rng, length_bars, start_deg, end_deg, rhythms=None):
    """Notes of a phrase: [(beat offset, beats, degree)], motif-based, ending on end_deg."""
    RHYTHMS = rhythms or globals()["RHYTHMS"]
    notes = []
    beat = 0.0
    motif = RHYTHMS[rng.integers(len(RHYTHMS))]
    contour = [int(x) for x in rng.integers(-2, 3, len(motif))]
    d = start_deg
    for bar in range(length_bars):
        rhythm = motif if bar % 2 == 0 else RHYTHMS[rng.integers(len(RHYTHMS))]
        for k, dur in enumerate(rhythm):
            if bar == length_bars - 1 and k == len(rhythm) - 1:
                d = end_deg
            elif bar % 2 == 0 and k < len(contour):
                d = max(-2, min(9, d + contour[k]))
            else:
                d = max(-2, min(9, d + int(rng.integers(-2, 3))))
            notes.append((beat, dur, d))
            beat += dur
    return notes


def compose(name, spec):
    rng = np.random.default_rng(spec["seed"])
    bpm, root, scale, bars = spec["bpm"], spec["root"], spec["scale"], spec["bars"]
    beat_s = 60.0 / bpm
    total = bars * 4 * beat_s
    tr = Track(total)
    roots = spec["roots"]  # (the drone's scale degree for each phrase's two-bar step)
    lead = spec["lead"]
    # four phrases of bars/4 bars: A A' B A''
    q = bars // 4
    rh = SPARSE if spec.get("sparse") else None
    a = phrase(rng, q, 2, 0, rh)
    b = phrase(rng, q, 4, 1, rh)
    plan = [a, [(o, l, d + (1 if i % 5 == 2 else 0)) for i, (o, l, d) in enumerate(a)], b, a]
    for p_i, notes in enumerate(plan):
        base = p_i * q * 4 * beat_s
        voice = lead[p_i % len(lead)]
        for off, dur, d in notes:
            m = degree(root + 12, scale, d)
            at = base + off * beat_s
            length = dur * beat_s
            if voice == "musicbox":
                tr.add(at, music_box(hz(m + 12), length, 0.9))
            elif voice == "koto":
                tr.add(at, koto(hz(m), length, 0.9, bend=0.03 if dur >= 2 and rng.random() < 0.5 else 0.0))
            elif voice == "shamisen":
                slide = 2.0 if dur >= 1.5 and rng.random() < 0.5 else 0.0
                tr.add(at, shamisen(hz(m), length, 0.9, slide=slide, warm=bool(spec.get("ambient"))))
                if spec.get("echo"):  # (D542: the lead echoes softly, dotted-eighth and again)
                    for k, v in ((0.75, 0.32), (1.5, 0.14)):
                        tr.add(at + k * beat_s, shamisen(hz(m), length, v, warm=True))
            else:
                tr.add(at, flute(hz(m + (12 if voice == "shinobue" else 0)), length * 0.95, 0.9, voice))
    # the accompaniment, bar by bar
    for bar in range(bars):
        at = bar * 4 * beat_s
        r = roots[(bar // 2) % len(roots)]
        drone = degree(root - 12, scale, r)
        tr.add(at, koto(hz(drone), 4 * beat_s, 0.4 if spec.get("ambient") else 0.7, bright=0.7))
        if spec.get("arp"):
            pattern = [0, 2, 3, 5, 3, 2, 5, 3] if spec["arp"] == "eighths" else [0, 3, 5, 3]
            step = 0.5 if spec["arp"] == "eighths" else 1.0
            for k, deg_off in enumerate(pattern):
                m = degree(root, scale, r + deg_off)
                tr.add(at + k * step * beat_s, koto(hz(m), step * beat_s, 0.3 if spec.get("ambient") else 0.35, bright=0.7 if spec.get("ambient") else 0.8))
        if spec.get("shamisen"):  # (chin-ton-shan off the beat)
            for k in (0.5, 1.5, 2.5, 3.5):
                tr.add(at + k * beat_s, shamisen(hz(degree(root, scale, r + 3)), 0.4 * beat_s, 0.3))
        if spec.get("taiko"):
            tr.add(at, taiko(vel=0.7))
            tr.add(at + 2 * beat_s, taiko(vel=0.5))
            if spec.get("festival"):  # (D234: a livelier matsuri beat: don-don, ka-ka)
                tr.add(at + 1.5 * beat_s, taiko(0.4, 0.3, high=True))
                tr.add(at + 3.0 * beat_s, taiko(0.5, 0.45))
            if bar % 4 == 3:
                for k in (3.0, 3.5):
                    tr.add(at + k * beat_s, taiko(0.4, 0.35, high=True))
        if spec.get("festival"):  # (the chanchiki gong on the off-beats: chan-chiki, chan-chiki)
            for k in (0.5, 1.0, 1.5, 2.5, 3.0, 3.5):
                tr.add(at + k * beat_s, chanchiki(0.3, 0.9 if k in (1.0, 3.0) else 0.55))
        if spec.get("pad") and bar % 2 == 0:
            fs = [hz(degree(root, scale, r + x)) for x in (0, 2, 4)]
            if spec.get("ambient"):
                tr.add(at, warm_pad(fs, 8 * beat_s + 3.0, 1.0))
            else:
                tr.add(at, pad(fs, 8 * beat_s + 1.0, 1.0))
        if spec.get("sub") and bar % 2 == 0:
            tr.add(at, sub(hz(degree(root - 24, scale, r)), 8 * beat_s + 1.0, 1.0))
        if spec.get("bells") and bar % 8 == 0:
            tr.add(at, bell(hz(degree(root + 24, scale, r)), 5.0, 0.8))
    wet, room = (0.4, 3.4) if spec.get("ambient") else (0.28, 2.2)
    if spec.get("ambient"):  # (D542: warmer, darker, like the reference: the highs rolled off)
        tr.buf = _lowpass(tr.buf, 2600.0 / (RATE / 2))  # (its cut is a share of the top frequency)
    write_ogg(os.path.join(MUSIC_DIR, name + ".ogg"), finish(tr, total, wet, room))


# D542 (the owner's reference: shamisen over ambient melodies, relaxing): a shamisen lead with slides and a soft echo,
# sparse phrases, warm breathing pads and a sub-bass, a bigger room, about 72 bpm; the day in the warm min'yō scale,
# the nights still in the bright yo (D233: cute, not creepy); the market by day a little livelier (D234), soft taiko.
TRACKS = {
    "market_day": {"seed": 52, "bpm": 90, "root": 62, "scale": MINYO, "bars": 40, "roots": [0, 2, 3, 0],
                   "lead": ["shamisen", "shinobue", "shamisen", "koto"], "arp": "eighths", "taiko": True, "bells": True,
                   "pad": True, "sub": True, "echo": True, "ambient": True},
    "market_morning": {"seed": 53, "bpm": 72, "root": 62, "scale": MINYO, "bars": 32, "roots": [0, 3, 2, 0],
                       "lead": ["shamisen", "koto", "shamisen", "shamisen"], "arp": "eighths", "bells": True,
                       "pad": True, "sub": True, "echo": True, "sparse": True, "ambient": True},
    "market_night": {"seed": 54, "bpm": 70, "root": 65, "scale": YO, "bars": 32, "roots": [0, 2, 3, 0],
                     "lead": ["musicbox", "shamisen", "koto", "shamisen"], "arp": "quarters", "pad": True, "sub": True,
                     "bells": True, "echo": True, "sparse": True, "ambient": True},
    "farm_day": {"seed": 55, "bpm": 72, "root": 60, "scale": MINYO, "bars": 32, "roots": [0, 2, 0, 3],
                 "lead": ["shamisen", "koto", "shamisen", "shinobue"], "arp": "eighths", "pad": True, "sub": True,
                 "echo": True, "sparse": True, "ambient": True},
    "farm_night": {"seed": 56, "bpm": 64, "root": 60, "scale": YO, "bars": 24, "roots": [0, 3, 2, 0],
                   "lead": ["musicbox", "shamisen", "musicbox", "shamisen"], "arp": "quarters", "pad": True, "sub": True,
                   "echo": True, "sparse": True, "ambient": True},
}


# --- ambient loops -------------------------------------------------------------------------------------------------

def ambient_night_insects(seconds=30.0):
    rng = np.random.default_rng(41)
    tr = Track(seconds)
    t = 0.0
    while t < seconds:  # (suzumushi: bell crickets, little trills)
        f = rng.uniform(4200, 4800)
        dur = rng.uniform(0.25, 0.6)
        tt = t_axis(dur)
        trill = np.sin(2 * np.pi * f * tt) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 38 * tt))) * np.sin(np.pi * tt / dur)
        tr.add(t, trill * 0.05)
        t += rng.uniform(0.15, 0.9)
    tr.buf += breath(len(tr.buf), 42, 0.0, 0.03) * 0.03
    return finish_ambient(tr, seconds)


def ambient_rain(seconds=30.0):
    rng = np.random.default_rng(43)
    tr = Track(seconds)
    tr.buf += breath(len(tr.buf), 44, 0.02, 0.45) * 0.10
    for _ in range(int(seconds * 25)):  # (drops on leaves and roofs)
        f = rng.uniform(900, 2600)
        tt = t_axis(0.04)
        tr.add(rng.uniform(0, seconds), np.sin(2 * np.pi * f * tt) * np.exp(-tt * 120) * rng.uniform(0.01, 0.05))
    return finish_ambient(tr, seconds)


def ambient_wind_chimes(seconds=30.0):
    rng = np.random.default_rng(45)
    tr = Track(seconds)
    tr.buf += breath(len(tr.buf), 46, 0.0, 0.02) * 0.05  # (a soft breeze)
    t = 0.0
    while t < seconds:  # (fūrin: glass bells now and then)
        for k in range(int(rng.integers(1, 4))):
            tr.add(t + k * rng.uniform(0.08, 0.25), bell(rng.choice([2093, 2349, 2637, 3136]), 2.5, 0.25))
        t += rng.uniform(2.5, 7.0)
    return finish_ambient(tr, seconds)


def finish_ambient(tr, seconds):
    n = int(seconds * RATE)
    x = tr.buf
    loop = x[:n].copy()
    loop[: len(x) - n] += x[n:][:n]
    fade = int(1.0 * RATE)  # (a crossfade over the seam)
    loop[:fade] = loop[:fade] * np.linspace(0, 1, fade) + loop[-fade:] * np.linspace(1, 0, fade)
    loop = loop[:-fade]
    return loop / max(1e-9, np.max(np.abs(loop))) * 0.6


def _load_voice(path):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", path, "-f", "s16le", "-ac", "1", "-ar", str(RATE), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype="<i2").astype(float) / 32768.0


def _lowpass(x, cut):
    spec = np.fft.rfft(x)
    spec[int(len(spec) * cut):] = 0
    return np.fft.irfft(spec, len(x))


def ambient_market_crowd(seconds=40.0):
    """D234 (the owner: "happier, a crowded market"): a busy market by day. A murmur of many voices (our own voice
    lines, played backwards, pitched and blurred so no words come through), wooden geta on stone, a few clear calls
    of いらっしゃいませ and こんにちは from the stalls, wind chimes now and then."""
    rng = np.random.default_rng(47)
    tr = Track(seconds)
    voice_dir = "assets/audio/voice"
    clips = []
    for vset in sorted(os.listdir(voice_dir)):
        if vset.startswith("spirit"):
            continue
        for line in ("hello", "thanks", "yum", "buy", "yay", "bye", "order"):
            path = os.path.join(voice_dir, vset, line + ".ogg")
            if os.path.exists(path):
                clips.append(_load_voice(path))
    murmur = np.zeros(len(tr.buf))
    for _ in range(int(seconds * 7)):  # (the murmur: backwards, a little lower or higher, muffled)
        c = clips[rng.integers(len(clips))][::-1]
        rate = rng.uniform(0.85, 1.15)
        idx = np.arange(0, len(c) - 1, rate).astype(int)
        c = c[idx] * rng.uniform(0.25, 0.7)
        at = int(rng.uniform(0, seconds) * RATE)
        j = min(len(murmur), at + len(c))
        murmur[at:j] += c[: j - at]
    tr.buf += _lowpass(murmur, 0.12) * 0.55
    for _ in range(int(seconds * 3.5)):  # (geta: two-tone wooden clacks on stone)
        tt = t_axis(0.05)
        f = rng.uniform(900, 1500)
        clack = (np.sin(2 * np.pi * f * tt) + 0.5 * np.sin(2 * np.pi * f * 2.3 * tt)) * np.exp(-tt * 140)
        at = rng.uniform(0, seconds)
        tr.add(at, clack * rng.uniform(0.04, 0.09))
        tr.add(at + rng.uniform(0.25, 0.4), clack * rng.uniform(0.03, 0.07))
    calls = [p for p in (os.path.join(voice_dir, v, "welcome.ogg") for v in ("woman_a", "man_b", "woman_c", "man_a"))
             if os.path.exists(p)]
    for k in range(5):  # (clear calls from the stalls)
        if calls:
            tr.add(rng.uniform(1, seconds - 3), _lowpass(_load_voice(calls[k % len(calls)]), 0.35) * 0.35)
    t = 2.0
    while t < seconds:
        tr.add(t, bell(rng.choice([2093, 2349, 2637, 3136]), 2.5, 0.15))
        t += rng.uniform(5.0, 11.0)
    tr.buf = reverb(tr.buf, 1.4, 0.3, 48)
    return finish_ambient(tr, seconds)


AMBIENT = {"night_insects": ambient_night_insects, "rain": ambient_rain, "wind_chimes": ambient_wind_chimes,
           "market_crowd": ambient_market_crowd}


# --- sound effects (D235, the owner: "change the sound effects too") -------------------------------------------------
SFX_DIR = "assets/audio/sfx"


def _trim(x, seconds):
    n = int(seconds * RATE)
    x = x[:n] if len(x) >= n else np.pad(x, (0, n - len(x)))
    fade = int(0.02 * RATE)
    x[-fade:] *= np.linspace(1, 0, fade)
    return x


# D553 (the owner: "change the sound effects to fit the new background music"): Rural Morning is in C major (its
# pentatonic C D E G A, G and C strongest, ~92 bpm): every pitched effect on those notes.
C_PENT = [0, 2, 4, 7, 9]


def sfx_coin():  # (koban coins: two bright clinks and a little shimmer; D553: on E and G)
    out = np.zeros(int(0.6 * RATE))
    for at, f in ((0.0, 2637.0), (0.07, 3136.0)):
        t = t_axis(0.5)
        clink = sum(a * np.sin(2 * np.pi * f * r * t) for r, a in ((1, 1.0), (2.76, 0.5), (5.4, 0.25))) * np.exp(-t * 14)
        i = int(at * RATE)
        out[i:i + len(clink)] += clink[: len(out) - i] * 0.3
    return out


def sfx_pop():  # (a harvest: a wooden "pon" and a rustle of leaves)
    t = t_axis(0.35)
    pon = np.sin(2 * np.pi * (523.25 + 300 * np.exp(-t * 30)) * t) * np.exp(-t * 16) * 0.6  # (D553: lands on C)
    rustle = breath(len(t), 61, 0.15, 0.5) * np.exp(-t * 12) * 0.15
    return pon + rustle


def sfx_chime():  # (an upgrade: a rising koto run in the yo scale, then a bell)
    out = np.zeros(int(1.8 * RATE))
    for k, d in enumerate([0, 1, 2, 3, 4]):  # (D553: C D E G A)
        n = koto(hz(degree(72, C_PENT, d)), 0.4, 0.8)
        i = int(k * 0.08 * RATE)
        out[i:i + len(n)] += n[: len(out) - i]
    b = bell(hz(96), 1.6, 0.9)  # (D553: C)
    i = int(0.42 * RATE)
    out[i:i + len(b)] += b[: len(out) - i]
    return out


def sfx_knock():  # (placing: hyoshigi, two wooden clappers)
    out = np.zeros(int(0.35 * RATE))
    for at in (0.0, 0.11):
        t = t_axis(0.12)
        clap = (np.sin(2 * np.pi * 1318.5 * t) + 0.6 * np.sin(2 * np.pi * 2637.0 * t)) * np.exp(-t * 70)  # (D553: E)
        clap += breath(len(t), 62, 0.2, 0.6) * np.exp(-t * 120) * 0.4
        i = int(at * RATE)
        out[i:i + len(clap)] += clap * (0.5 if at else 0.4)
    return out


def sfx_fanfare():  # (a goal or an order done: taiko "don!", then a festival-flute flourish)
    out = np.zeros(int(1.6 * RATE))
    d = taiko(0.8, 0.9)
    out[: len(d)] += d
    for k, (m, ln) in enumerate([(79, 0.12), (81, 0.12), (84, 0.5)]):  # (D553: G A C)
        f = flute(hz(m), ln, 0.9, "shinobue")
        i = int((0.12 + k * 0.13) * RATE)
        out[i:i + len(f)] += f[: len(out) - i]
    c = chanchiki(0.3, 1.0)
    out[int(0.5 * RATE):int(0.5 * RATE) + len(c)] += c
    return out


def sfx_click():  # (a soft wooden tick)
    t = t_axis(0.06)
    return (np.sin(2 * np.pi * 1568.0 * t) * np.exp(-t * 160)) * 0.35  # (D553: G)


def sfx_bell():  # (a small furin bell)
    return bell(hz(91), 1.6, 0.9)  # (D553: G)


def sfx_wind_chime():  # (glass wind chimes, a few touching)
    out = np.zeros(int(2.2 * RATE))
    rng = np.random.default_rng(63)
    for k in range(4):
        b = bell(float(rng.choice([2093, 2349, 2637, 3136])), 1.8, 0.5)
        i = int(k * rng.uniform(0.07, 0.16) * RATE)
        out[i:i + len(b)] += b[: len(out) - i]
    return out


def sfx_rin():  # (a temple rin bowl: a long, soft ring)
    t = t_axis(3.0)
    out = sum(a * np.sin(2 * np.pi * 784.0 * r * t + 0.002 * np.sin(2 * np.pi * 4 * t)) * np.exp(-t * dcy)
              for r, a, dcy in ((1, 1.0, 0.9), (2.71, 0.4, 1.5), (5.0, 0.15, 2.6)))
    return out * np.minimum(1, t * 600) * 0.22


def sfx_legendary():  # (a legendary guest: a deep gong swelling, and a shimmer of bells)
    t = t_axis(3.5)
    gong = sum(a * np.sin(2 * np.pi * 130.81 * r * t) * np.exp(-t * dcy) for r, a, dcy in ((1, 1.0, 0.6), (1.48, 0.6, 0.8), (2.33, 0.4, 1.1), (3.1, 0.2, 1.6)))
    gong *= np.minimum(1, t * 30) * 0.35
    rng = np.random.default_rng(64)
    for k in range(6):
        b = bell(float(rng.choice([1568, 2093, 2637, 3136])), 2.0, 0.4)
        i = int((0.6 + k * 0.18) * RATE)
        gong[i:i + len(b)] += b[: len(gong) - i]
    return gong


def _soft_attack(x, ms=12.0):
    n = min(len(x), int(ms / 1000.0 * RATE))
    x[:n] *= np.linspace(0, 1, n)
    return x


def sfx_harvest():  # (D621, the owner: "the harvest sound: lighter, softer"): a leafy brush and a soft high G
    t = t_axis(0.42)
    note = (np.sin(2 * np.pi * 783.99 * t) + 0.18 * np.sin(2 * np.pi * 1567.98 * t)) * np.exp(-t * 9.0) * 0.22
    leaves = _lowpass(breath(len(t), 83, 0.2, 0.6), 0.35) * np.exp(-t * 10.0) * 0.07
    return _soft_attack(note + leaves, 14.0)


def sfx_make():  # (D621: a workshop's goods collected: a small soft bell on E, a breath of C under it)
    t = t_axis(0.55)
    ting = (np.sin(2 * np.pi * 1318.51 * t) + 0.3 * np.sin(2 * np.pi * 2637.02 * t) * np.exp(-t * 6)) * np.exp(-t * 6.5) * 0.16
    under = np.sin(2 * np.pi * 523.25 * t) * np.exp(-t * 8.0) * 0.08
    return _soft_attack(ting + under, 10.0)


SFX = {"harvest": (sfx_harvest, 0.42), "make": (sfx_make, 0.55), "coin": (sfx_coin, 0.6), "pop": (sfx_pop, 0.35), "chime": (sfx_chime, 1.8), "knock": (sfx_knock, 0.35),
       "fanfare": (sfx_fanfare, 1.6), "click": (sfx_click, 0.06), "bell": (sfx_bell, 1.6), "wind_chime": (sfx_wind_chime, 2.2),
       "rin": (sfx_rin, 3.0), "legendary": (sfx_legendary, 3.5)}


def write_wav(path, x):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    peak = max(1e-9, np.max(np.abs(x)))
    x = x / peak * 0.8
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32000).astype("<i2").tobytes())
    print("WROTE", path)


# --- D543: the market after the owner's reference, measured closely ----------------------------------------------------
# The owner (13 Dec: "not close to the one I sent at all; work together one by one, first the market"). Measured on the
# reference (art_source/ref/music/, local only): 72 bpm, no kick drum but a soft eighth-note pulse in the highs (144/min);
# D minor moving through Dm, C, F, G, Bb and A major; the lead a busy plucked shamisen (notes ~0.14 s, mostly whole
# steps and minor thirds, F4..D6 around D5); warm bass and low-mid chords (~44% of the energy), highs ~11%, little air.
# So: a shamisen with a plectrum attack and grace notes over a warm electric-piano chord bed, a plucked bass on the
# roots, a soft shaker on the eighths; 2-bar calls and answers over an 8-bar progression. Our own melodies.

D_MINOR = [0, 2, 3, 5, 7, 8, 10]          # D natural minor from the root
PENTA = [0, 3, 5, 7, 10]                  # its pentatonic (D F G A C): the shamisen's home notes


def shamisen2(f, dur, vel=1.0, grace=0.0):
    """A shamisen pluck: the bachi's hard attack (a click and a bright burst), strong upper harmonics fading fast,
    the sawari buzz, a skin-body thump; `grace`: a quick note that many semitones off before it (an ornament)."""
    t = t_axis(dur + 0.9)
    out = np.zeros_like(t)
    g = int(0.045 * RATE) if grace else 0
    pitch = np.full_like(t, f)
    if grace:
        pitch[:g] = f * 2 ** (grace / 12.0)
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    for n in range(1, 16):
        amp = 1.0 / n ** 1.1
        out += amp * np.sin(phase * n * (1 + 0.0004 * n)) * np.exp(-t * (4.0 + 3.2 * n))
    buzz = np.sin(phase * 2.0 + 0.9 * np.sin(phase * 0.5)) * np.exp(-t * 9.0) * 0.16  # (sawari)
    click = np.random.default_rng(int(f)).normal(0, 1, len(t)) * np.exp(-t * 900) * 0.22  # (the bachi on the skin)
    thump = np.sin(2 * np.pi * 160 * t) * np.exp(-t * 40) * 0.35  # (the skin body)
    return (out + buzz + click + thump) * np.minimum(1.0, t * 2000) * vel * 0.2


def epiano(fs, dur, vel=1.0):
    """A warm electric-piano chord (tines): each note a sine with a soft octave and a short bell partial, a gentle
    tremolo, a long fade."""
    t = t_axis(dur + 1.5)
    out = np.zeros_like(t)
    for f in fs:
        out += np.sin(2 * np.pi * f * t) + 0.25 * np.sin(4 * np.pi * f * t) * np.exp(-t * 1.5) \
            + 0.18 * np.sin(2 * np.pi * f * 7.1 * t) * np.exp(-t * 9.0)
    env = np.exp(-t * 0.55) * np.minimum(1.0, t * 80) * (0.9 + 0.1 * np.sin(2 * np.pi * 4.5 * t))
    return out * env * vel * 0.06 / max(1, len(fs))


def bass_pluck(f, dur, vel=1.0):
    """A round plucked bass (an upright's thumb): the fundamental, a little second harmonic, a soft attack."""
    t = t_axis(dur + 0.6)
    out = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(4 * np.pi * f * t) * np.exp(-t * 3) + 0.1 * np.sin(6 * np.pi * f * t) * np.exp(-t * 6)
    return out * np.exp(-t * 1.1) * np.minimum(1.0, t * 300) * vel * 0.22


def shaker(vel=1.0, seed=0):
    """A soft shaker on the eighths: a short bright noise, the off-beats a little lighter."""
    n = int(0.09 * RATE)
    t = np.arange(n) / RATE
    noise = breath(n, seed, 0.35, 0.7)
    return noise / max(1e-9, np.abs(noise).max()) * np.exp(-t * 45) * np.minimum(1.0, t * 400) * vel * 0.05


# the chords: (root semitones from D, the chord's notes from that root)
CHORDS = {"Dm": (0, [0, 3, 7]), "C": (-2, [0, 4, 7]), "F": (3, [0, 4, 7]), "G": (5, [0, 4, 7]),
          "Bb": (-4, [0, 4, 7]), "A": (7, [0, 4, 7]), "Am": (7, [0, 3, 7]), "Gm": (5, [0, 3, 7])}
PROGRESSIONS = [["Dm", "C", "Bb", "A"], ["Dm", "C", "F", "G"], ["Dm", "Am", "Bb", "C"], ["Gm", "Dm", "Bb", "A"]]
# D545 (the owner: "make it sound happy, use the flute too"): D major's bright chords under the yo scale
CHORDS.update({"D": (0, [0, 4, 7]), "Bm": (-3, [0, 3, 7]), "Em": (2, [0, 3, 7])})
HAPPY = [["D", "G", "A", "D"], ["D", "Bm", "G", "A"], ["G", "A", "D", "Bm"], ["D", "G", "Em", "A"]]
FLUTE_CELLS = [[1.0], [0.5, 0.5], [1.5, 0.5], [2.0], [1.0, 1.0], [0.5, 0.5, 1.0]]


def _motif(rng, bars, start, lo, hi, cells_spec=None):
    """A busy shamisen phrase over `bars` bars: sixteenths and eighths, mostly whole steps and thirds inside D minor's
    pentatonic, a held note (with a slide in) to end; [(beat, beats, scale index, grace)]."""
    notes = []
    beat = 0.0
    i = start
    # (D545, the owner: "too fast": eighths and quarters, a held note now and then, a quick pair only as an ornament)
    cells = cells_spec or [[0.5, 0.5], [1.0], [0.5, 0.5, 1.0], [1.5, 0.5], [1.0, 1.0], [0.25, 0.25, 0.5], [2.0]]
    while beat < bars * 4 - 1.0:
        cell = cells[rng.integers(len(cells))]
        direction = 1 if rng.random() < 0.5 else -1
        for d in cell:
            notes.append((beat, d, i, (1 if rng.random() < 0.5 else 2) if d >= 0.5 and rng.random() < 0.35 else 0))
            beat += d
            step = int(rng.choice([1, 1, 1, 2, 2, 3])) * direction
            if rng.random() < 0.25:
                direction = -direction
            i = int(np.clip(i + step, lo, hi))
        if rng.random() < 0.35 and beat < bars * 4 - 1.5:
            beat += 1.0  # (a breath)
    notes.append((float(bars * 4 - 1.0), 1.0, start, -2))  # (home, slid into from below)
    return notes


def compose_market(name, spec):
    rng = np.random.default_rng(spec["seed"])
    bpm, root = spec["bpm"], spec["root"]  # (root: D's midi number)
    beat_s = 60.0 / bpm
    bars = spec["bars"]
    total = bars * 4 * beat_s
    tr = Track(total)
    prog = [c for p in spec["progressions"] for c in p]  # (a chord each bar, round and round)

    scale = spec.get("scale", PENTA)

    def pent(i):  # (the i-th note of the pentatonic from D4: 5 is D5, the reference's middle)
        o, s = divmod(i, len(scale))
        return root + 12 * o + scale[s]

    for bar in range(bars):
        at = bar * 4 * beat_s
        cname = prog[bar % len(prog)]
        r, notes = CHORDS[cname]
        # the chord bed: a voicing round A3–D4, struck on beat 1 and softly again on the "and" of 2
        fs = [hz(root - 12 + r + n + (12 if r + n < -2 else 0)) for n in notes]
        tr.add(at, epiano(fs, 4 * beat_s, spec["keys"]))
        tr.add(at + 2.5 * beat_s, epiano(fs, 1.5 * beat_s, spec["keys"] * 0.45))
        if bar % 2 == 0:  # (the warm middle under it all: a soft pad on the chord, two bars)
            tr.add(at, warm_pad(fs, 8 * beat_s + 2.0, spec.get("pad", 1.0)))
        # the bass: the root on 1, the fifth on 3 (sometimes the root's octave)
        tr.add(at, bass_pluck(hz(root - 24 + r), 2 * beat_s, spec["bass"]))
        tr.add(at + 2 * beat_s, bass_pluck(hz(root - 24 + r + (7 if bar % 2 == 0 else 12)), 2 * beat_s, spec["bass"] * 0.8))
        # the shaker on every eighth (lighter off the beat)
        if bar >= spec.get("shaker_from", 0):
            for k in range(8):
                tr.add(at + k * 0.5 * beat_s, shaker(spec["shaker"] * (1.0 if k % 2 == 0 else 0.85), seed=bar * 8 + k))
    # the shamisen: a call (2 bars) and an answer (2 bars) each 4 bars, the answer a little lower; a rest now and then
    start_bar = spec.get("lead_from", 2)
    b = start_bar
    while b + 2 <= bars:
        high = (b // 8) % 2 == 1  # (the B part sits higher)
        for half, (lo, hi, home) in enumerate(((3, 11, 7 if high else 5), (2, 9, 5 if high else 3))):
            if b + 2 * half + 2 > bars:
                break
            if rng.random() < spec.get("rest", 0.0) and half == 1:
                continue
            voices = spec.get("voices", ["shamisen", "shamisen"])
            voice = voices[half % len(voices)]  # (D545: the flute calls, the shamisen answers)
            if spec.get("together"):
                voice = "shamisen"  # (D546: the shamisen carries the tune all through; the flute sings over it below)
            for beat, d, i, grace in _motif(rng, 2, home, lo, hi, FLUTE_CELLS if voice == "flute" else None):
                at = (b + 2 * half) * 4 * beat_s + beat * beat_s
                m = pent(i)
                if voice == "flute":
                    tr.add(at, flute(hz(m + 12), d * beat_s * 0.95, spec.get("flute", 1.0), "shinobue"))
                else:
                    tr.add(at, shamisen2(hz(m), d * beat_s, spec["lead"] * (1.0 if beat % 1 == 0 else 0.78), grace=grace))
            if spec.get("together") and ((b // 4) % 2 == 1 or half == 1):
                # (D546, the owner: "mix all": the flute over the shamisen, longer notes, a little above)
                for beat, d, i, _g in _motif(rng, 2, home + 2, lo + 2, hi + 2, [[2.0], [1.0, 1.0], [1.5, 0.5], [1.0, 0.5, 0.5]]):
                    at = (b + 2 * half) * 4 * beat_s + beat * beat_s
                    tr.add(at, flute(hz(pent(i) + 12), d * beat_s * 0.95, spec.get("flute", 1.0), "shinobue"))
        b += 4
    buf = _lowpass(tr.buf, 5200.0 / (RATE / 2))  # (the reference's soft top: highs ~11%, little air)
    tr.buf = buf
    write_ogg(os.path.join(MUSIC_DIR, name + ".ogg"), finish(tr, total, 0.3, 2.6))


MARKET_REF = {
    # D545 (the owner: "happy, with the flute"): the bright yo scale over D major, the festival flute calling and the
    # shamisen answering, 64 bpm
    # D546 (the owner: "regenerate, mix all, happy like the reference"): a new tune; the shamisen and the flute together
    "market_day": {"seed": 91, "bpm": 66, "root": 62, "bars": 32, "keys": 2.4, "pad": 1.8, "bass": 0.75, "shaker": 0.8, "lead": 1.25,
                   "flute": 0.55, "scale": YO, "voices": ["shamisen", "shamisen"], "together": True,
                   "progressions": [HAPPY[0], HAPPY[1], HAPPY[2], HAPPY[3]], "lead_from": 2, "rest": 0.2},
}


# --- D547: the market by day, the reference's style with natural-sounding instruments ------------------------------
# The owner: "the music sounds weird; regenerate again with the same style". What sounded weird was the synthesis
# (stacked sines, a machine grid, mono), so: a plucked string simulated (Karplus-Strong) for the shamisen and the koto,
# a breathing flute, small human timing and loudness changes, and stereo (each instrument in its place, a wide room).
# The reference's style (D543's measurements): D minor's pentatonic over Dm, C, F, G, Bb, A; a relaxed tempo; the
# shamisen leading over keys, bass and a soft shaker; the flute singing with it. Our own melodies.

def ks_string(f, dur, vel=1.0, bright=0.6, decay=0.996, buzz=0.0, seed=0):
    """A plucked string (Karplus-Strong): a burst of noise circulating in a delay line one period long, averaged a
    little each pass (the string losing its highs). `bright` shapes the pluck; `buzz` adds the shamisen's sawari (a
    soft clip on the string's motion)."""
    n = int((dur + 1.2) * RATE)
    period = max(2, int(round(RATE / f)))
    rng = np.random.default_rng(seed)
    burst = rng.uniform(-1, 1, period)
    # (a softer pluck: the burst smoothed, less so when bright)
    k = max(1, int((1.0 - bright) * 6))
    burst = np.convolve(burst, np.ones(k) / k, mode="same")
    out = np.zeros(n)
    buf = burst.copy()
    idx = 0
    for i in range(n):
        v = buf[idx]
        out[i] = v
        nxt = buf[(idx + 1) % period]
        new = decay * 0.5 * (v + nxt)
        if buzz:
            new = np.tanh(new * (1 + buzz * 3)) / (1 + buzz * 0.6)
        buf[idx] = new
        idx = (idx + 1) % period
    t = np.arange(n) / RATE
    env = np.minimum(1.0, t * 3000) * np.clip((dur + 1.2 - t) / 0.3, 0, 1)
    return out * env * vel * 0.32


_KS_CACHE = {}


def ks(f, dur, vel, bright, decay, buzz, seed):
    """ks_string, cached by its pitch and settings (a tune repeats its notes: the slow loop runs once per note)."""
    key = (round(f, 2), round(dur, 2), bright, decay, buzz, seed % 4)
    if key not in _KS_CACHE:
        _KS_CACHE[key] = ks_string(f, dur, 1.0, bright, decay, buzz, seed % 4)
    return _KS_CACHE[key] * vel


def soft_flute(f, dur, vel=1.0, seed=0):
    """A breathing bamboo flute: a slow swell in, a gentle vibrato arriving late, the pitch drifting a hair, breath
    noise strongest at the start, a soft release."""
    t = t_axis(dur + 0.4)
    rng = np.random.default_rng(seed)
    env = np.minimum(1.0, t / 0.09) ** 1.5 * np.clip((dur + 0.35 - t) / 0.35, 0, 1)
    drift = 1 + 0.003 * np.sin(2 * np.pi * rng.uniform(0.2, 0.5) * t + rng.uniform(0, 6))
    vib = 1 + 0.005 * np.sin(2 * np.pi * 5.4 * t) * np.clip((t - 0.25) / 0.4, 0, 1)
    phase = 2 * np.pi * np.cumsum(f * vib * drift) / RATE
    tone = np.sin(phase) + 0.22 * np.sin(2 * phase) + 0.06 * np.sin(3 * phase)
    air = breath(len(t), seed + 3, 0.06, 0.4) * (0.07 + 0.12 * np.exp(-t * 8))
    return (tone + air) * env * vel * 0.2


class StereoTrack:
    def __init__(self, seconds):
        self.n = int(seconds * RATE)
        self.L = np.zeros(self.n + RATE * 6)
        self.R = np.zeros(self.n + RATE * 6)

    def add(self, at, sound, pan=0.0):
        i = max(0, int(at * RATE))
        j = min(len(self.L), i + len(sound))
        a = np.cos((pan + 1) * np.pi / 4)
        b = np.sin((pan + 1) * np.pi / 4)
        self.L[i:j] += sound[: j - i] * a * 1.41
        self.R[i:j] += sound[: j - i] * b * 1.41


def write_ogg_stereo(path, L, R):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    wav = path[:-4] + ".tmp.wav"
    both = np.empty(len(L) * 2)
    both[0::2] = np.clip(L, -1, 1)
    both[1::2] = np.clip(R, -1, 1)
    with wave.open(wav, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((both * 32000).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "vorbis", "-strict", "-2", "-q:a", "6", path], check=True)
    os.remove(wav)
    print("WROTE", path, "%.1f s (stereo)" % (len(L) / RATE))


def compose_market2(name, spec):
    rng = np.random.default_rng(spec["seed"])
    bpm, root = spec["bpm"], spec["root"]
    beat_s = 60.0 / bpm
    bars = spec["bars"]
    total = bars * 4 * beat_s
    tr = StereoTrack(total)
    prog = [c for p in spec["progressions"] for c in p]
    scale = spec.get("scale", PENTA)

    def note(i):
        o, s = divmod(i, len(scale))
        return root + 12 * o + scale[s]

    def human(at):
        return at + rng.normal(0, 0.008)

    for bar in range(bars):
        at = bar * 4 * beat_s
        r, notes = CHORDS[prog[bar % len(prog)]]
        fs = [hz(root - 12 + r + n + (12 if r + n < -2 else 0)) for n in notes]
        tr.add(at, epiano(fs, 4 * beat_s, spec["keys"] * rng.uniform(0.9, 1.05)), -0.25)
        tr.add(human(at + 2.5 * beat_s), epiano(fs, 1.5 * beat_s, spec["keys"] * 0.4), -0.25)
        if bar % 2 == 0:
            tr.add(at, warm_pad(fs, 8 * beat_s + 2.0, spec["pad"]), 0.0)
        # the koto: a soft broken chord up through the bar, from the right
        for k, n in enumerate([0, 1, 2, 1, 2, 1]):
            m = root - 12 + r + notes[n] + 12
            tr.add(human(at + k * (4 / 6) * beat_s), ks(hz(m), 0.6 * beat_s, spec["koto"] * rng.uniform(0.75, 1.0), 0.3, 0.996, 0.0, bar + k), 0.45)
        tr.add(human(at), bass_pluck(hz(root - 24 + r), 2 * beat_s, spec["bass"]), 0.0)
        tr.add(human(at + 2 * beat_s), bass_pluck(hz(root - 24 + r + (7 if bar % 2 == 0 else 12)), 2 * beat_s, spec["bass"] * 0.8), 0.0)
        for k in range(8):
            tr.add(human(at + k * 0.5 * beat_s), shaker(spec["shaker"] * (1.0 if k % 2 == 0 else 0.8) * rng.uniform(0.8, 1.1), seed=bar * 8 + k), 0.3)
    b = spec.get("lead_from", 2)
    while b + 2 <= bars:
        high = (b // 8) % 2 == 1
        for half, (lo, hi, home) in enumerate(((3, 11, 7 if high else 5), (2, 9, 5 if high else 3))):
            if b + 2 * half + 2 > bars:
                break
            for beat, d, i, grace in _motif(rng, 2, home, lo, hi):
                at = human((b + 2 * half) * 4 * beat_s + beat * beat_s)
                vel = spec["lead"] * (1.0 if beat % 1 == 0 else 0.8) * rng.uniform(0.85, 1.05)
                if grace:  # (a quick note before: the shamisen's ornament)
                    tr.add(at - 0.05, ks(hz(note(i) + (2 if grace > 0 else -2)), 0.06, vel * 0.5, 0.5, 0.993, 0.06, int(beat * 7)), -0.1)
                tr.add(at, ks(hz(note(i)), d * beat_s, vel, 0.5, 0.9935, 0.06, int(beat * 13) + i), -0.1)
            if (b // 4) % 2 == 1 or half == 1:  # (the flute sings with it, above, longer notes)
                for beat, d, i, _g in _motif(rng, 2, home + 2, lo + 2, hi + 2, [[2.0], [1.0, 1.0], [1.5, 0.5], [1.0, 0.5, 0.5]]):
                    at = human((b + 2 * half) * 4 * beat_s + beat * beat_s)
                    tr.add(at, soft_flute(hz(note(i)), d * beat_s * 0.95, spec["flute"] * rng.uniform(0.85, 1.0), int(at * 10)), 0.2)
        b += 4
    n = int(total * RATE)
    out = []
    for ch, seed in ((tr.L, 11), (tr.R, 23)):  # (a different room on each side: width)
        x = _lowpass(ch, 3800.0 / (RATE / 2))  # (the reference's soft top)
        x = reverb(x, seconds=2.6, wet=0.3, seed=seed)
        loop = x[:n].copy()
        tail = x[n:]
        loop[: len(tail)] += tail[:n]
        out.append(loop)
    peak = max(np.max(np.abs(out[0])), np.max(np.abs(out[1])))
    L, R = (np.tanh(c / peak * 1.3) / np.tanh(1.3) * 0.7 for c in out)  # (as loud as the reference)
    write_ogg_stereo(os.path.join(MUSIC_DIR, name + ".ogg"), L, R)


MARKET2 = {
    "market_day": {"seed": 120, "bpm": 66, "root": 62, "bars": 32, "keys": 4.0, "pad": 3.0, "koto": 0.4, "bass": 1.6,
                   "shaker": 0.5, "lead": 0.75, "flute": 0.6, "scale": PENTA,
                   "progressions": [PROGRESSIONS[0], PROGRESSIONS[1], PROGRESSIONS[2], PROGRESSIONS[1]], "lead_from": 2},
}


# --- D552: the night's creatures, one at a time (the owner: "at night random crickets, frogs…, not continuous") --------
NIGHT_DIR = "assets/audio/sfx/night"


def night_cricket(seed):
    """A field cricket: two to four chirps, each a few quick pulses of a high tone, a pause between."""
    rng = np.random.default_rng(seed)
    f = rng.uniform(4100, 4900)
    out = np.zeros(int(2.2 * RATE))
    at = 0.05
    for _c in range(int(rng.integers(2, 5))):
        for _p in range(int(rng.integers(3, 5))):
            n = int(0.018 * RATE)
            tt = np.arange(n) / RATE
            pulse = np.sin(2 * np.pi * f * tt) * np.sin(np.pi * tt / 0.018)
            i = int(at * RATE)
            out[i:i + n] += pulse[: len(out) - i]
            at += 0.032
        at += rng.uniform(0.25, 0.4)
    return out[: int((at + 0.1) * RATE)] * 0.35


def night_frog(seed):
    """A small frog: one to three croaks, each a low buzzy tone in quick pulses, a little rise in pitch."""
    rng = np.random.default_rng(seed)
    f = rng.uniform(260, 420)
    out = np.zeros(int(2.0 * RATE))
    at = 0.02
    for _c in range(int(rng.integers(1, 4))):
        dur = rng.uniform(0.16, 0.3)
        tt = t_axis(dur)
        pitch = f * (1 + 0.12 * tt / dur)
        ph = 2 * np.pi * np.cumsum(pitch) / RATE
        tone = np.sin(ph) + 0.6 * np.sin(2 * ph) + 0.35 * np.sin(3 * ph) + 0.2 * np.sin(5 * ph)
        gate = 0.55 + 0.45 * np.sign(np.sin(2 * np.pi * rng.uniform(22, 32) * tt))
        env = np.sin(np.pi * tt / dur) ** 0.6
        i = int(at * RATE)
        out[i:i + len(tt)] += (tone * gate * env)[: len(out) - i]
        at += dur + rng.uniform(0.12, 0.3)
    return out[: int((at + 0.05) * RATE)] * 0.22


def write_night():
    os.makedirs(NIGHT_DIR, exist_ok=True)
    for k in range(3):
        write_wav(os.path.join(NIGHT_DIR, "cricket_%d.wav" % (k + 1)), reverb(night_cricket(300 + k), 1.2, 0.2))
        write_wav(os.path.join(NIGHT_DIR, "frog_%d.wav" % (k + 1)), reverb(night_frog(400 + k), 1.0, 0.18))


# --- D1137: the market events' sounds (docs/requests/market-event-01.md Phase 5) ----------------------------------------
# The request: "thief alert jingle, comic give-up sound, throw whoosh, happy munch, temple bell, plus each giant's own
# warning, movement, happy and leaving sounds (footsteps and rumble; robe swish; waves; croaks and splats; icy wind and
# crunching snow; whale song)". Instruments and noises only (no voices: the owner turned processed voices down), on
# Rural Morning's C pentatonic where pitched (D553). Written to assets/audio/sfx/events/<id>.wav.
EVENTS_DIR = "assets/audio/sfx/events"


def _noise(n, seed):
    return np.random.default_rng(seed).uniform(-1, 1, n)


def _sweep_noise(seconds, lo, hi, seed, up=True):
    """Noise whose brightness glides (a whoosh, a wave): a one-pole low-pass whose cut moves from lo to hi."""
    n = int(seconds * RATE)
    x = _noise(n, seed)
    cut = np.linspace(lo, hi, n) if up else np.linspace(hi, lo, n)
    out = np.zeros(n)
    y = 0.0
    for i in range(n):
        y += cut[i] * (x[i] - y)
        out[i] = y
    return out


def _glide(f0, f1, seconds, harm=((1, 1.0),)):
    t = t_axis(seconds)
    f = np.linspace(f0, f1, len(t))
    ph = 2 * np.pi * np.cumsum(f) / RATE
    return sum(a * np.sin(r * ph) for r, a in harm)


def _place(out, x, at, gain=1.0):
    i = int(at * RATE)
    out[i:i + len(x)] += x[: max(0, len(out) - i)] * gain
    return out


def ev_thief_alert():  # (hyoshigi twice and a quick little bell trill: "a thief!")
    out = np.zeros(int(1.2 * RATE))
    for k, at in enumerate((0.0, 0.12, 0.42, 0.54)):
        t = t_axis(0.1)
        clap = (np.sin(2 * np.pi * 1318.5 * t) + 0.6 * np.sin(2 * np.pi * 2637.0 * t)) * np.exp(-t * 70)
        _place(out, clap, at, 0.45)
    for k, m in enumerate((84, 88, 84, 88, 91)):
        _place(out, bell(hz(m), 0.35, 0.5), 0.2 + k * 0.05, 0.35)
    return out


def ev_thief_giveup():  # (comic: a shamisen slide falling, a little bump, a sigh of flute)
    out = np.zeros(int(1.4 * RATE))
    slide = _glide(hz(79), hz(67), 0.55, ((1, 1.0), (2, 0.5), (3, 0.25))) * np.exp(-t_axis(0.55) * 2.5)
    _place(out, slide, 0.0, 0.4)
    t = t_axis(0.2)
    _place(out, np.sin(2 * np.pi * (140 + 80 * np.exp(-t * 30)) * t) * np.exp(-t * 18), 0.58, 0.6)
    _place(out, flute(hz(67), 0.45, 0.6, "shakuhachi") * np.linspace(1, 0.2, len(flute(hz(67), 0.45, 0.6, "shakuhachi"))), 0.8, 0.35)
    return out


def ev_throw():  # (a short whoosh)
    x = _sweep_noise(0.35, 0.03, 0.4, 1201) * np.sin(np.pi * t_axis(0.35) / 0.35) ** 1.5
    return x * 0.6


def ev_munch():  # (happy munching: three soft crunches and a warm "mm" on G)
    out = np.zeros(int(0.9 * RATE))
    for k in range(3):
        c = _lowpass(_noise(int(0.08 * RATE), 1210 + k), 0.4) * np.exp(-t_axis(0.08) * 40)
        _place(out, c, k * 0.16, 0.6)
    mm = np.sin(2 * np.pi * 196.0 * t_axis(0.45)) * np.sin(np.pi * t_axis(0.45) / 0.45) * 0.25
    return _place(out, mm, 0.42)


def ev_temple_bell():  # (the temple's bonshō: a deep strike ringing long, a soft beat in it)
    t = t_axis(4.5)
    tone = sum(a * np.sin(2 * np.pi * 98.0 * r * t + 0.6 * np.sin(2 * np.pi * 1.6 * t)) * np.exp(-t * dcy)
               for r, a, dcy in ((1, 1.0, 0.5), (2.0, 0.5, 0.8), (2.76, 0.35, 1.0), (5.2, 0.15, 1.8)))
    strike = _lowpass(_noise(len(t), 1220), 0.2) * np.exp(-t * 30) * 0.5
    return (tone * np.minimum(1, t * 200) + strike) * 0.4


def _footstep(seed, f=55.0, dust=0.3):  # (a heavy foot: a deep thump and a rumble of earth)
    t = t_axis(0.7)
    thump = np.sin(2 * np.pi * (f + 40 * np.exp(-t * 20)) * t) * np.exp(-t * 7)
    rumble = _lowpass(_noise(len(t), seed), 0.05) * np.exp(-t * 4) * dust
    return thump + rumble


def _wave(seconds, seed, peak=0.4):  # (a wave: noise swelling bright, then falling back)
    up = _sweep_noise(seconds * 0.45, 0.01, 0.25, seed)
    down = _sweep_noise(seconds * 0.55, 0.01, 0.25, seed + 1, up=False)
    x = np.concatenate([up * np.linspace(0, 1, len(up)), down * np.linspace(1, 0, len(down))])
    return x * peak * 2


def _croak(f, seconds, seed, rise=0.15):  # (a big toad's croak: a low buzzy tone in pulses)
    t = t_axis(seconds)
    pitch = f * (1 + rise * t / seconds)
    ph = 2 * np.pi * np.cumsum(pitch) / RATE
    tone = np.sin(ph) + 0.7 * np.sin(2 * ph) + 0.4 * np.sin(3 * ph) + 0.25 * np.sin(5 * ph)
    gate = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 18 * t))
    return tone * gate * np.sin(np.pi * t / seconds) ** 0.5


def _icy_wind(seconds, seed):  # (a cold wind: a high whistle wavering over hiss)
    t = t_axis(seconds)
    hiss = _sweep_noise(seconds, 0.1, 0.35, seed) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.5 * t))
    whistle = np.sin(2 * np.pi * (1400 + 220 * np.sin(2 * np.pi * 0.7 * t)) * t) * 0.12
    return (hiss * 0.5 + whistle) * np.sin(np.pi * t / seconds) ** 0.8


def _crunch(seed):  # (feet in snow)
    t = t_axis(0.3)
    return _lowpass(_noise(len(t), seed), 0.5) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 60 * t))) * np.exp(-t * 12)


def _whale(f0, f1, seconds):  # (whale song: a slow glide with soft overtones)
    x = _glide(f0, f1, seconds, ((1, 1.0), (2, 0.35), (3, 0.15)))
    t = t_axis(seconds)
    return x * np.sin(np.pi * t / seconds) ** 1.2 * (1 + 0.15 * np.sin(2 * np.pi * 5 * t))


def ev_daidarabotchi_warn():
    out = np.zeros(int(3.0 * RATE))
    for k in range(3):
        _place(out, _footstep(1300 + k, 45, 0.5), k * 0.9, 0.5 + k * 0.15)
    return reverb(out, 2.0, 0.3)


def ev_daidarabotchi_move():
    return _footstep(1310, 50, 0.4) * 0.7


def ev_daidarabotchi_happy():  # (a warm low koto chord, then a high C bell)
    out = np.zeros(int(2.2 * RATE))
    for k, m in enumerate((48, 55, 60, 64)):
        _place(out, koto(hz(m), 1.4, 0.8), k * 0.06, 0.5)
    return _place(out, bell(hz(84), 1.2, 0.6), 0.5, 0.4)


def ev_daidarabotchi_leave():
    t = t_axis(3.0)
    gong = sum(a * np.sin(2 * np.pi * 65.4 * r * t) * np.exp(-t * d) for r, a, d in ((1, 1, 0.8), (1.5, 0.5, 1.0), (2.3, 0.3, 1.4)))
    return gong * np.minimum(1, t * 8) * 0.5


def ev_mikoshi_nyudo_warn():  # (a rin bowl over a long robe swish)
    out = np.zeros(int(3.0 * RATE))
    _place(out, _sweep_noise(1.2, 0.02, 0.12, 1320) * np.sin(np.pi * t_axis(1.2) / 1.2), 0.0, 0.5)
    t = t_axis(2.4)
    rin = sum(a * np.sin(2 * np.pi * 784.0 * r * t) * np.exp(-t * d) for r, a, d in ((1, 1.0, 1.0), (2.71, 0.4, 1.6)))
    return _place(out, rin * 0.3, 0.5)


def ev_mikoshi_nyudo_move():
    return _sweep_noise(0.6, 0.02, 0.1, 1321) * np.sin(np.pi * t_axis(0.6) / 0.6) * 0.5


def ev_mikoshi_nyudo_happy():
    out = np.zeros(int(2.0 * RATE))
    for k, m in enumerate((72, 74, 76, 79)):
        _place(out, flute(hz(m), 0.3, 0.7, "shakuhachi"), k * 0.25, 0.4)
    return out


def ev_mikoshi_nyudo_leave():
    f = flute(hz(67), 1.6, 0.7, "shakuhachi")
    return f * np.linspace(1, 0, len(f)) * 0.5


def ev_umibozu_warn():
    out = np.zeros(int(3.2 * RATE))
    _place(out, _wave(2.4, 1330, 0.5), 0.0)
    return _place(out, _footstep(1331, 40, 0.2) * 0.4, 1.0)


def ev_umibozu_move():
    return _wave(0.9, 1332, 0.25)


def ev_umibozu_happy():  # (bubbles rising and a bell)
    out = np.zeros(int(1.8 * RATE))
    rng = np.random.default_rng(1333)
    for k in range(7):
        b = _glide(rng.uniform(500, 700), rng.uniform(900, 1300), 0.08) * np.sin(np.pi * t_axis(0.08) / 0.08)
        _place(out, b, k * 0.09, 0.25)
    return _place(out, bell(hz(79), 1.0, 0.6), 0.7, 0.35)


def ev_umibozu_leave():
    return _wave(2.6, 1334, 0.5)


def ev_ogama_warn():
    out = np.zeros(int(2.4 * RATE))
    _place(out, _croak(85, 0.6, 1340), 0.0, 0.5)
    return _place(out, _croak(80, 0.8, 1341), 0.9, 0.55)


def ev_ogama_move():  # (a splat landing)
    t = t_axis(0.4)
    thud = np.sin(2 * np.pi * (70 + 60 * np.exp(-t * 25)) * t) * np.exp(-t * 10)
    splash = _lowpass(_noise(len(t), 1342), 0.6) * np.exp(-t * 14) * 0.5
    return (thud + splash) * 0.6


def ev_ogama_happy():
    out = np.zeros(int(1.8 * RATE))
    for k, f in enumerate((110, 130, 165)):
        _place(out, _croak(f, 0.3, 1343 + k, 0.3), k * 0.4, 0.4)
    return out


def ev_ogama_leave():
    out = np.zeros(int(2.0 * RATE))
    for k in range(3):
        _place(out, ev_ogama_move(), k * 0.6, 0.7 - k * 0.2)
    return out


def ev_yuki_nyudo_warn():
    return _icy_wind(3.0, 1350) * 0.7


def ev_yuki_nyudo_move():
    out = np.zeros(int(0.7 * RATE))
    _place(out, _crunch(1351), 0.0, 0.5)
    return _place(out, _crunch(1352), 0.25, 0.4)


def ev_yuki_nyudo_happy():  # (ice chimes)
    out = np.zeros(int(2.0 * RATE))
    rng = np.random.default_rng(1353)
    for k in range(5):
        _place(out, bell(float(rng.choice([2093, 2349, 2637, 3136, 3520])), 1.2, 0.5), k * 0.12, 0.3)
    return out


def ev_yuki_nyudo_leave():
    out = _icy_wind(2.6, 1354) * 0.6
    return _place(out, _crunch(1355), 0.4, 0.5)


def ev_bakekujira_warn():
    return reverb(_whale(hz(43), hz(50), 2.6) * 0.5, 2.4, 0.35)


def ev_bakekujira_move():
    return _whale(hz(38), hz(36), 1.6) * 0.3


def ev_bakekujira_happy():
    out = reverb(_whale(hz(48), hz(60), 1.8) * 0.45, 2.0, 0.3)
    out = np.concatenate([out, np.zeros(int(0.6 * RATE))])
    rng = np.random.default_rng(1360)
    for k in range(4):
        _place(out, bell(float(rng.choice([1568, 2093, 2637])), 1.0, 0.4), 0.8 + k * 0.15, 0.25)
    return out


def ev_bakekujira_leave():
    return reverb(_whale(hz(55), hz(67), 3.0) * 0.45, 2.4, 0.35)


EVENTS = {"thief_alert": (ev_thief_alert, 1.2), "thief_giveup": (ev_thief_giveup, 1.4), "throw": (ev_throw, 0.35),
          "munch": (ev_munch, 0.9), "temple_bell": (ev_temple_bell, 4.5)}
for _g in ("daidarabotchi", "mikoshi_nyudo", "umibozu", "ogama", "yuki_nyudo", "bakekujira"):
    for _k, _ln in (("warn", 3.2), ("move", 1.6), ("happy", 2.6), ("leave", 3.4)):
        EVENTS["%s_%s" % (_g, _k)] = (globals()["ev_%s_%s" % (_g, _k)], _ln)


def write_events(names=None):
    for name, (make, length) in EVENTS.items():
        if not names or name in names:
            x = make()
            write_wav(os.path.join(EVENTS_DIR, name + ".wav"), _trim(x, min(length, len(x) / RATE)))


def main(names):
    if names[:1] == ["events"]:  # (D1137: only the events' sounds)
        write_events(names[1:])
        return
    for name, (make, length) in SFX.items():
        if not names or name in names or "sfx" in names:
            write_wav(os.path.join(SFX_DIR, name + ".wav"), _trim(make(), length))
    if names == ["night"]:  # (D552)
        write_night()
        return
    if names == ["sfx"]:
        return
    for name, spec in TRACKS.items():
        if (not names or name in names) and name not in MARKET_REF:
            compose(name, spec)
    for name, spec in MARKET_REF.items():  # (D543)
        if (not names or name in names) and name not in MARKET2:
            compose_market(name, spec)
    for name, spec in MARKET2.items():  # (D547)
        if not names or name in names:
            compose_market2(name, spec)
    for name, make in AMBIENT.items():
        if not names or name in names:
            write_ogg(os.path.join(AMBIENT_DIR, name + ".ogg"), make())


if __name__ == "__main__":
    main(sys.argv[1:])
