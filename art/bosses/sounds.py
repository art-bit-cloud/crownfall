"""The bell, the glass and the wax of the bosses, made from nothing. blender -b --factory-startup --python art/bosses/sounds.py"""
import os
import wave
import numpy as np

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio", "sfx"); R = 44100
rng = np.random.default_rng(2)


def save(name, x, top=.85):
    x = x / np.abs(x).max() * top; x[-800:] *= np.linspace(1, 0, 800)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(R); f.writeframes((x * 32767).astype("<i2").tobytes())


def low(x, k):
    y = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / R); return np.fft.irfft(y / (1 + (f / k) ** 4), len(x))


def room(x, seconds=1.6, share=.25):
    n = int(seconds * R); ir = low(rng.normal(size=n), 3500) * np.exp(-np.arange(n) / R * 4.2); ir[0] = 0; m = len(x) + n
    wet = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(ir, m), m); dry = np.pad(x, (0, n)); return dry + wet / np.abs(wet).max() * share * np.abs(dry).max()


t = np.arange(int(4.2 * R)) / R
bell = sum(a * np.sin(2 * np.pi * 164 * k * t + p) * np.exp(-t * d) for k, a, d, p in ((.5, .55, .7, 0), (1, .8, 1.1, 1), (1.19, .7, 1.4, 2), (1.5, .4, 1.8, 0), (2, .75, 1.7, 1), (2.52, .3, 2.6, 0), (2.98, .28, 3.2, 2), (4.1, .2, 4.5, 1), (5.4, .14, 7, 0), (6.8, .10, 9, 2)))
bell = bell * (1 + .10 * np.sin(2 * np.pi * 1.7 * t)); hit = low(rng.normal(size=len(t)), 5000) * np.exp(-t * 90); bell[: len(t)] += hit * .5
save("boss_bell", room(bell * np.minimum(t / .002, 1), 1.8, .22))
t = np.arange(int(1.5 * R)) / R; g = rng.normal(size=len(t)) * np.exp(-t * 28) * .7; g -= low(g, 1800)
for _ in range(70):
    a = rng.exponential(.20); f = rng.uniform(2200, 9500); d = rng.uniform(18, 60); s = t - a
    g += np.where(s > 0, np.sin(2 * np.pi * f * s) * np.exp(-np.maximum(s, 0) * d), 0) * rng.uniform(.05, .32) * np.exp(-a * 1.8)
save("boss_glass", room(g, .8, .12))
t = np.arange(int(1.3 * R)) / R
save("boss_ting", room(sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t * d) for f, a, d in ((2350, .6, 5), (3890, .5, 7), (5620, .35, 9), (7440, .2, 14))) * np.minimum(t / .004, 1), .9, .2), .6)
t = np.arange(int(1.1 * R)) / R; w = low(rng.normal(size=len(t)), 420) * np.exp(-t * 5) * np.minimum(t / .03, 1) * 3
for _ in range(16):
    a = rng.uniform(.0, .7); s = np.maximum(t - a, 0); f = rng.uniform(90, 260); w += np.sin(2 * np.pi * (f * s + f * 2.4 * s * s)) * np.exp(-s * 26) * (t > a) * rng.uniform(.1, .5)
save("boss_wax", low(w, 1800))
print("SOUNDS")
