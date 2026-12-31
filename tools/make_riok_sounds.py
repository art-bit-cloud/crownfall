"""Makes the sounds of the Riok, without any recording, with the sound engine of claude-motion (MIT, github.com/us3ruseruseruser200/claude-motion),
which stays out of this project, and writes scripts/riok_sounds.gd.
Usage: python tools/make_riok_sounds.py <folder of claude-motion>      Then import the project again."""
import math
import os
import random
import struct
import sys
import wave

sys.path.insert(0, sys.argv[1])
from sfx.synth import SR, bandnoise, chime, impact, riser, whoosh  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio", "riok")
# The key of his ring: a low fifth, and the note over it that does not rest.
LOW, FIFTH, SHARP = 73.4, 110.0, 155.6


def thump(low, dur, drop=3.0):
    """A heavy body: a tone that falls fast to the low note."""
    out, phase = [], 0.0
    for k in range(int(dur * SR)):
        t = k / SR
        phase += 2 * math.pi * low * (1 + drop * math.exp(-t / 0.03)) / SR
        out.append(math.tanh(1.8 * math.sin(phase)) * math.exp(-t / (dur * 0.28)))
    return out


def crack(dur, bright):
    """Bone, wood and plates: many small breaks, thick at first."""
    out = [0.0] * int(dur * SR)
    for _ in range(int(60 * dur) + 6):
        at = int(dur * SR * 0.8 * random.random() ** 2.2)
        hz, long, loud = random.uniform(0.4, 1.4) * bright, random.uniform(0.004, 0.02), random.uniform(0.2, 0.8) * (1 - at / len(out))
        for k in range(min(int(long * 5 * SR), len(out) - at)):
            out[at + k] += loud * math.sin(2 * math.pi * hz * k / SR) * math.exp(-k / (long * SR)) + loud * 0.4 * random.uniform(-1, 1) * math.exp(-k / (0.002 * SR))
    return out


def choir(notes, dur, rise):
    """Voices far away, closed: each note is three that do not agree."""
    n = int(dur * SR)
    out = [0.0] * n
    for hz in notes:
        for off in (-0.7, 0.0, 0.9):
            start = random.random() * math.tau
            for k in range(n):
                t = k / SR
                a = start + 2 * math.pi * (hz + off) * t + 0.25 * math.sin(2 * math.pi * 4.6 * t + start)
                out[k] += (math.sin(a) + 0.45 * math.sin(2 * a) + 0.18 * math.sin(3 * a)) / (3 * len(notes))
    return [v * min(k / (rise * n), 1) * min((n - k) / (0.45 * n), 1) for k, v in enumerate(out)]


def coin(hz):
    return [sum(math.sin(2 * math.pi * hz * m * k / SR) * math.exp(-k / (tau * SR)) * g for m, tau, g in ((1, 0.16, 0.6), (2.76, 0.07, 0.35), (5.4, 0.03, 0.25))) for k in range(int(0.4 * SR))]


def mix(*parts):
    out = []
    for samples, gain, at in parts:
        first = int(at * SR)
        out.extend([0.0] * max(first + len(samples) - len(out), 0))
        for k, v in enumerate(samples):
            out[first + k] += v * gain
    return out


def save(name, samples, drive=1.4):
    top = max(abs(v) for v in samples) or 1
    y = [math.tanh(drive * v / top) / math.tanh(drive) * 0.89 for v in samples]
    tail = int(0.03 * SR)
    for k in range(tail):
        y[-1 - k] *= k / tail
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes(b"".join(struct.pack("<h", int(v * 32767)) for v in y))


# name: [volume in dB, how many, how each one is made]
SOUNDS = {
    "riok_lend": [-5, 1, lambda v: mix((crack(0.5, 420), 0.8, 0), (whoosh(0.55, 180, 900, peak=0.4), 0.9, 0.04), (thump(62, 0.4), 0.6, 0), (choir([LOW * 2, FIFTH * 2], 0.9, 0.3), 0.35, 0.05))],
    "riok_land": [-7, 1, lambda v: mix((thump(80, 0.35), 0.9, 0), (crack(0.25, 600), 0.5, 0), (chime([SHARP * 2, FIFTH * 4], 0.9, 0.3), 0.25, 0.02))],
    "riok_echo": [-6, 3, lambda v: mix((thump(92 + 9 * v, 0.24, 4), 1.0, 0), (crack(0.16, 900 + 120 * v), 0.6, 0), (whoosh(0.18, 700, 240, peak=0.2), 0.5, 0))],
    "riok_reach": [-4, 1, lambda v: mix((whoosh(0.42, 240, 1300, peak=0.6), 1.0, 0), (crack(0.3, 380), 0.55, 0), (thump(58, 0.3), 0.5, 0))],
    "riok_miss": [-9, 1, lambda v: whoosh(0.4, 900, 200, peak=0.2)],
    "riok_grab": [-3, 1, lambda v: mix((thump(70, 0.45, 5), 1.0, 0), (crack(0.28, 520), 0.8, 0), (whoosh(0.5, 300, 120, peak=0.15), 0.5, 0.04))],
    "riok_tear": [-1, 1, lambda v: mix((crack(0.8, 1500), 1.0, 0), (crack(0.6, 500), 0.9, 0.02), (thump(55, 0.7, 5), 1.0, 0), (whoosh(0.6, 1600, 260, peak=0.12), 0.8, 0), (chime([SHARP * 4, FIFTH * 6], 1.1, 0.3), 0.18, 0.05))],
    "riok_tithe": [-4, 1, lambda v: mix((chime([LOW * 2, FIFTH * 2, SHARP * 2], 1.6, 0.6), 0.9, 0), (choir([LOW, FIFTH, SHARP], 1.3, 0.12), 0.5, 0), (thump(50, 0.5), 0.6, 0))],
    "riok_coin": [-12, 3, lambda v: mix((coin(1480 + 160 * v), 0.9, 0), (coin(1960 + 210 * v), 0.6, 0.05))],
    "riok_rise": [-3, 1, lambda v: mix((choir([LOW, FIFTH, LOW * 2, SHARP], 1.1, 0.75), 1.0, 0), (riser(0.8, 90, 900), 0.45, 0), (crack(0.7, 300), 0.4, 0.05))],
    "riok_crush": [1, 1, lambda v: mix(*[(thump(44 + 3 * i, 0.9, 5), 0.8 if i else 1.0, 0.022 * i) for i in range(4)], (impact(1.6), 0.8, 0), (crack(1.0, 420), 0.8, 0.01), (bandnoise(int(0.9 * SR), lambda k: 900 * math.exp(-k / (0.25 * SR)) + 90), 0.35, 0), (choir([LOW, FIFTH, LOW * 2], 1.8, 0.04), 0.35, 0.05))],
    "riok_catch": [-2, 1, lambda v: mix((thump(64, 0.6, 4), 1.0, 0), (chime([FIFTH * 2, SHARP * 2, FIFTH * 4], 1.5, 0.5), 0.55, 0.02), (choir([FIFTH, FIFTH * 2], 1.2, 0.08), 0.5, 0))],
}
os.makedirs(OUT, exist_ok=True)
lines = ["class_name RiokSounds", "## Written by tools/make_riok_sounds.py. Do not edit by hand.", "",
         "## The same shape as SoundBank.EFFECTS: the variations of each sound, with the volume in dB.", "const EFFECTS: Dictionary[StringName, Array] = {"]
for name, (volume, count, make) in SOUNDS.items():
    lines.append(f'\t&"{name}": [')
    for v in range(count):
        file = name if count == 1 else f"{name}_{v + 1}"
        random.seed(f"{name}{v}")
        save(file, make(v))
        lines.append(f'\t\t[preload("res://assets/audio/riok/{file}.wav"), {float(volume)}],')
    lines.append("\t],")
with open(os.path.join(ROOT, "scripts", "riok_sounds.gd"), "w", encoding="utf-8", newline="\n") as f:
    f.write("\n".join(lines + ["}", ""]))
print(len(os.listdir(OUT)), "files")
