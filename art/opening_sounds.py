"""The sounds of the opening, all made here with numbers: no recording is used, except the guide voice that is only made lower and darker.
Usage: blender -b --factory-startup --python art/opening_sounds.py      (the Python of Blender has numpy)
Writes assets/audio/opening/*.wav, score.ogg and voice/*.wav (from build/voice/*.raw.wav of tools/guide_voice.ps1)."""
import glob
import os
import wave

import numpy as np

R = 48000
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "audio", "opening")
dice = np.random.default_rng(7)


def seconds(n):
    return np.arange(int(n * R)) / R


def band(x, low, high, soft=0.35):
    """Keeps what is between two pitches, with soft sides."""
    f = np.fft.rfftfreq(len(x), 1 / R) + 1e-6
    gain = 1 / (1 + (low / f) ** (2 / soft)) / (1 + (f / high) ** (2 / soft))
    return np.fft.irfft(np.fft.rfft(x) * gain, len(x))


def shape(x, points):
    """points: (pitch, decibels), joined in the scale of the ear."""
    f = np.fft.rfftfreq(len(x), 1 / R) + 1
    gain = 10 ** (np.interp(np.log(f), np.log([p[0] for p in points]), [p[1] for p in points]) / 20)
    return np.fft.irfft(np.fft.rfft(x) * gain, len(x))


def room(x, long, dark=4200, wet=0.4, early=0.012, wide=True):
    """The place around a sound: noise that fades, darker as it gets old. Gives left and right."""
    n = int(long * 1.4 * R)
    t = np.arange(n) / R
    sides = []
    for side in range(2):
        noise = dice.standard_normal(n)
        tail = band(noise, 90, dark) * np.exp(-6.9 * t / long) + band(noise, 90, dark * 0.35) * np.exp(-6.9 * t / (long * 1.35)) * 0.8
        tail[: int(early * R)] *= np.linspace(0, 1, int(early * R))
        tail /= np.sqrt((tail**2).sum())
        whole = len(x) + n
        out = np.fft.irfft(np.fft.rfft(x, whole) * np.fft.rfft(tail, whole), whole)
        dry = np.concatenate([x, np.zeros(n)])
        sides.append(dry * (1 - wet * 0.5) + out * wet)
    return np.stack(sides if wide else [sides[0], sides[0]], 1)


def modes(length, pitches, start=0.002):
    """Metal: tones that do not agree, each one with its own force and its own life."""
    t = seconds(length)
    out = np.zeros(len(t))
    for pitch, force, life in pitches:
        beat = 1 + 0.0009 * dice.standard_normal()
        phase = dice.random() * 6.28
        out += force * np.exp(-t * 6.9 / life) * (np.sin(6.2832 * pitch * t + phase) + 0.6 * np.sin(6.2832 * pitch * beat * t))
    return out * np.minimum(t / start, 1)


def put(whole, what, at, gain=1.0):
    i = int(at * R)
    if what.ndim == 1 and whole.ndim == 2:
        what = np.stack([what, what], 1)
    n = min(len(what), len(whole) - i)
    if n > 0:
        whole[i:i + n] += what[:n] * gain


def warm(x, drive=1.5):
    return np.tanh(x * drive) / np.tanh(drive)


def save(name, x, peak=0.89, fade=0.05):
    x = np.array(x)
    x = x / np.abs(x).max() * peak
    n = int(fade * R)
    ramp = np.linspace(1, 0, n)
    x[-n:] *= ramp if x.ndim == 1 else ramp[:, None]
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1 if x.ndim == 1 else 2)
        f.setsampwidth(2)
        f.setframerate(R)
        f.writeframes((x * 32767).astype("<i2").tobytes())
    print("SOUND", name, round(len(x) / R, 2))


def thud(length, pitch, drop, life):
    """A weight that hits the ground."""
    t = seconds(length)
    sweep = pitch * (1 + drop * np.exp(-t * 38))
    return np.sin(6.2832 * np.cumsum(sweep) / R) * np.exp(-t * 6.9 / life) * np.minimum(t / 0.0015, 1)


def grit(length, low, high, life):
    t = seconds(length)
    return band(dice.standard_normal(len(t)), low, high) * np.exp(-t * 6.9 / life)


# --- anvil: a heavy hammer on hot iron. The body of the anvil speaks low, the ring is short because the piece holds it --------------------
for i, tune in enumerate((1.0, 0.985, 1.02), 1):
    ring = modes(2.2, [(p * tune, f, l) for p, f, l in ((412, 0.50, 0.75), (688, 0.62, 1.1), (1093, 0.70, 1.5), (1571, 0.48, 1.3), (2217, 0.40, 1.05), (2960, 0.26, 0.8), (3895, 0.17, 0.5), (5230, 0.10, 0.32), (6870, 0.06, 0.2))], 0.0006)
    blow = thud(2.2, 74 * tune, 1.8, 0.34) * 2.5 + thud(2.2, 148 * tune, 1.1, 0.20) * 1.6
    click = grit(2.2, 900, 9000, 0.035) * 1.3 + grit(2.2, 180, 1600, 0.10) * 1.2
    dry = warm((ring * 0.42 + blow + click) * 0.42, 1.8)
    save("anvil_%d" % i, room(dry, 1.1, 3800, 0.20).mean(1))

# --- the same hammer from far: only the ring and the low part arrive ----------------------------------------------------------------
ring = modes(2.0, ((412, 0.6, 0.9), (688, 0.8, 1.2), (1093, 0.6, 1.2), (1571, 0.25, 0.9)), 0.004)
far = shape(ring * 0.5 + thud(2.0, 82, 1.2, 0.4) * 0.8, [(20, 0), (900, 0), (2500, -14), (8000, -40)])
save("anvil_far", room(far, 3.4, 1900, 0.75))

# --- bell: a big old one, cracked a little, from the other side of the valley -------------------------------------------------------
strike = 98.0
bell = modes(9.0, ((strike * 0.5, 1.0, 9.0), (strike, 0.95, 7.0), (strike * 1.19, 0.85, 6.0), (strike * 1.5, 0.5, 4.6), (strike * 2.0, 0.8, 4.0), (strike * 2.51, 0.32, 2.6), (strike * 2.66, 0.28, 2.4), (strike * 3.01, 0.3, 2.0),
                   (strike * 4.17, 0.22, 1.4), (strike * 5.43, 0.14, 1.0), (strike * 6.8, 0.08, 0.7)), 0.004)
bell += grit(9.0, 200, 1500, 0.12) * 0.7
save("bell", room(shape(bell, [(20, 0), (600, 0), (2000, -10), (6000, -32)]), 5.5, 1700, 0.6), fade=1.5)

# --- the crown: heavy gold on stone, two bounces, and it turns on its rim until it lies ---------------------------------------------
crown = np.zeros(int(4.6 * R))
at, force, wait = 0.05, 1.0, 0.44
hits = []
for i in range(4):
    hits.append((at, force))
    at += wait
    wait *= 0.58
    force *= 0.52
turn = at
step = 0.16
while step > 0.022:
    hits.append((turn, 0.16 + 0.10 * dice.random()))
    turn += step
    step *= 0.90
for i, (when, power) in enumerate(hits):
    k = 1 + 0.012 * dice.standard_normal()
    tone = modes(1.9, [(p * k, f * (0.6 + 0.6 * dice.random()), l) for p, f, l in ((523, 0.5, 0.7), (871, 0.8, 1.1), (1342, 0.7, 0.9), (1987, 0.5, 0.7), (2874, 0.34, 0.45), (4120, 0.2, 0.3), (5890, 0.1, 0.18))], 0.0005)
    stone = thud(1.9, 92, 1.5, 0.22) * 2.4 * power + grit(1.9, 300, 5000, 0.05) * 1.1
    put(crown, tone * 0.38 + stone, when, power)
save("crown_fall", room(warm(crown * 0.4, 1.6), 4.2, 2900, 0.5), fade=1.0)

# --- the mark: iron that burns itself in the hand, with a low breath under it ----------------------------------------------------------
t = seconds(3.2)
hiss = band(dice.standard_normal(len(t)), 1800, 8000) * np.minimum(t / 0.05, 1) * np.exp(-t * 2.6) * (0.6 + 0.4 * band(dice.standard_normal(len(t)), 3, 30) * 6)
swell = sum(np.sin(6.2832 * p * t + dice.random() * 6) * g for p, g in ((55, 1.0), (82.4, 0.7), (110.3, 0.5), (164.6, 0.25), (233.0, 0.18))) * np.sin(np.pi * np.minimum(t / 3.2, 1)) ** 1.5
save("mark", room(warm(hiss * 1.1 + swell * 0.55 + thud(3.2, 58, 1.2, 0.8) * 1.2, 1.4), 2.4, 3600, 0.4))

# --- the force that goes through the arm: a low flutter that rises ---------------------------------------------------------------------
t = seconds(3.4)
rise = np.clip(t / 2.6, 0, 1)
pitch = 46 + 62 * rise**2
hum = np.sin(6.2832 * np.cumsum(pitch) / R) + 0.5 * np.sin(6.2832 * np.cumsum(pitch * 2.02) / R) + 0.25 * np.sin(6.2832 * np.cumsum(pitch * 3.01) / R)
flutter = 0.65 + 0.35 * np.sin(6.2832 * np.cumsum(5 + 9 * rise) / R)
crackle = np.zeros(len(t))
for _ in range(70):
    when = 0.3 + 2.8 * dice.random() ** 0.7
    put(crackle, grit(0.06, 1200, 7000, 0.02) * (0.3 + dice.random()), when)
air = band(dice.standard_normal(len(t)), 250, 1400) * rise * 1.2
envelope = np.minimum(t / 0.5, 1) * np.clip((3.4 - t) / 0.6, 0, 1)
save("force", room((hum * flutter * 0.8 + air + crackle * 0.5) * envelope, 1.8, 3000, 0.35))

# --- his first breath: air through a dry throat, in and out ---------------------------------------------------------------------------------
t = seconds(3.2)
noise = dice.standard_normal(len(t))
inn = np.clip(np.sin(np.pi * np.clip((t - 0.05) / 1.05, 0, 1)), 0, 1) ** 1.2
out = np.clip(np.sin(np.pi * np.clip((t - 1.35) / 1.6, 0, 1)), 0, 1) ** 0.9 * np.exp(-np.clip(t - 1.5, 0, 9) * 0.9)
breath = (band(noise, 500, 1300) * 1.5 + band(noise, 1900, 3400) * 0.8) * inn + (band(noise, 260, 900) * 1.7 + band(noise, 1300, 2300) * 0.6) * out
throat = np.sign(np.sin(6.2832 * 58 * t)) * band(noise, 5, 60)
breath += band(throat, 300, 1500) * inn * 1.8
save("breath", room(breath, 0.7, 3500, 0.16).mean(1))

# --- earth and iron under a weight: the blade turns in the ground, the knee, the boots ----------------------------------------------------
for i in range(1, 4):
    drag = np.zeros(int(1.3 * R))
    for _ in range(90):
        put(drag, grit(0.07, 200, 2600, 0.025) * dice.random(), 0.02 + 0.8 * dice.random() ** 1.3)
    put(drag, thud(0.5, 64 + 9 * i, 0.9, 0.25) * 2.2, 0.02)
    for k in range(5):
        put(drag, modes(0.35, [(p * (0.8 + 0.5 * dice.random()), 0.22, 0.10) for p in (640, 1180, 1930, 3010)], 0.001), 0.05 + 0.6 * dice.random(), 0.6)
    save("rise_%d" % i, room(warm(drag * 0.5, 1.5), 0.6, 4000, 0.14).mean(1))

# --- the sword leaves the ground ------------------------------------------------------------------------------------------------------------
t = seconds(1.9)
scrape = band(dice.standard_normal(len(t)), 700, 5200) * np.clip(np.sin(np.pi * np.clip(t / 0.62, 0, 1)), 0, 1) * (0.7 + 0.3 * np.sin(6.2832 * 47 * t))
pull = np.zeros(len(t))
put(pull, thud(0.8, 70, 1.1, 0.35) * 1.8 + grit(0.8, 150, 1800, 0.2) * 1.4, 0.0)
put(pull, modes(1.3, ((590, 0.4, 1.2), (1177, 0.5, 1.4), (1864, 0.45, 1.2), (2790, 0.3, 0.9), (4210, 0.15, 0.6))) * 0.5, 0.50)
save("sword_out", room(warm(scrape * 0.7 + pull * 0.7, 1.4), 1.4, 5000, 0.25).mean(1))

# --- wings, for the crows that leave --------------------------------------------------------------------------------------------------------
wings = np.zeros((int(4.0 * R), 2))
for _ in range(6):
    start, rate, side = 0.9 * dice.random(), 8 + 3 * dice.random(), dice.random()
    for k in range(22):
        when = start + k / rate
        flap = band(dice.standard_normal(int(0.09 * R)), 180, 1500) * np.sin(np.pi * np.linspace(0, 1, int(0.09 * R))) ** 1.5 * np.exp(-k * 0.13)
        put(wings, np.stack([flap * (1 - side * 0.8), flap * (0.2 + side * 0.8)], 1), when)


def caw(tune):
    t = seconds(0.42)
    f = tune * (1 + 0.12 * np.sin(np.pi * t / 0.42))
    saw = 2 * ((np.cumsum(f) / R) % 1) - 1
    rough = saw * (0.6 + 0.4 * np.sign(np.sin(6.2832 * 72 * t))) + dice.standard_normal(len(t)) * 0.25
    return (band(rough, 900, 1700) * 1.4 + band(rough, 2300, 3300)) * np.sin(np.pi * np.linspace(0, 1, len(t)) ** 0.7) ** 0.8


for when, tune, side in ((0.25, 420, 0.2), (0.78, 402, 0.25), (1.15, 455, 0.8), (2.1, 415, 0.9)):
    c = caw(tune) * 0.8
    put(wings, np.stack([c * (1 - side), c * side], 1), when)
mono = wings.mean(1)
save("crows", room(mono, 2.0, 3500, 0.35))

# --- wind of the empty field ---------------------------------------------------------------------------------------------------------------
n = int(24 * R)
wind = np.zeros((n, 2))
for side in range(2):
    noise = dice.standard_normal(n)
    slow = lambda speed: 0.5 + 0.5 * np.interp(np.arange(n) / R, np.linspace(0, 24, int(24 * speed) + 1), np.r_[(p := dice.random(int(24 * speed))), p[0]] * 2 - 1)
    wind[:, side] = band(noise, 60, 240) * (0.5 + 0.7 * slow(0.4)) * 1.6 + band(noise, 330, 620, 0.2) * slow(0.6) ** 2 * 0.9 + band(noise, 900, 1500, 0.15) * slow(0.5) ** 3 * 0.35
# the end goes into the start, so that it can turn for ever
k = int(2 * R)
ramp = np.linspace(0, 1, k)[:, None]
wind[:k] = wind[:k] * np.sqrt(ramp) + wind[-k:] * np.sqrt(1 - ramp)
save("wind", wind[:-k], 0.6, 0.001)

# --- music: a low breath at the start, a lament on low strings; the choir that carries him to the forge ------------------------------------
LONG = 74.0
VOWELS = {"uh": ((320, 1.0, 90), (720, 0.35, 110), (2400, 0.05, 220)), "oh": ((430, 1.0, 100), (820, 0.6, 120), (2600, 0.10, 240)), "ah": ((620, 1.0, 120), (1080, 0.7, 140), (2650, 0.22, 260), (3200, 0.12, 300))}
NOTE = {n: i for i, n in enumerate(("C", "C#", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"))}


def hertz(name):
    return 440 * 2 ** ((NOTE[name[:-1]] + 12 * (int(name[-1]) + 1) - 69) / 12)


def voice(name, long, vowel, singers=7, bow=False):
    """A group on one note: each singer a little out of tune and of time, through the same open mouth."""
    t = seconds(long)
    base = hertz(name)
    out = np.zeros((len(t), 2))
    f = np.fft.rfftfreq(len(t), 1 / R) + 1
    if bow:
        gain = np.interp(np.log(f), np.log([1, 180, 400, 900, 2500, 6000, 20000]), [0.7, 1, 0.9, 0.55, 0.22, 0.05, 0])
    else:
        gain = sum(g / (1 + ((f - c) / w) ** 2) for c, g, w in VOWELS[vowel]) + 0.02
    for s in range(singers):
        shake = np.interp(t, np.linspace(0, long, max(int(long * 5.1), 2)), dice.standard_normal(max(int(long * 5.1), 2)))
        rate = 4.6 + dice.random()
        cents = 7 * dice.standard_normal() + 9 * np.sin(6.2832 * rate * t + dice.random() * 6) * np.clip(t - 0.4, 0, 1) + 4 * shake
        phase = np.cumsum(base * 2 ** (cents / 1200)) / R + dice.random()
        saw = 2 * (phase % 1) - 1
        side = (s + 0.5) / singers
        saw = np.fft.irfft(np.fft.rfft(saw) * gain, len(t))
        out[:, 0] += saw * np.sqrt(1 - side)
        out[:, 1] += saw * np.sqrt(side)
    if not bow:
        air = np.fft.irfft(np.fft.rfft(dice.standard_normal(len(t))) * gain, len(t)) * 0.05 * singers**0.5
        out += air[:, None]
    return out / singers**0.5


def swell(long, rise, fall, top=1.0, start=0.0):
    t = seconds(long)
    return ((start + (top - start) * np.clip(t / rise, 0, 1) ** 1.3) * np.clip((long - t) / fall, 0, 1) ** 1.2)[:, None]


score = np.zeros((int(LONG * R), 2))
# the ground note, that is felt more than heard
t = seconds(LONG)
drone = sum(np.sin(6.2832 * p * t + a) * g for p, g, a in ((36.71, 1.0, 0), (36.95, 0.7, 1), (55.0, 0.45, 2), (73.42, 0.40, 3), (73.9, 0.3, 4), (110.2, 0.12, 5)))
drone *= np.interp(t, [0, 3, 10, 20, 34, 46, 54, 60, 66, 74], [0, 0.35, 0.5, 0.42, 0.45, 0.6, 1.0, 0.7, 0.3, 0])
score += drone[:, None] * 0.24
# strings: D minor, slow, always falling
for at, long, notes, force in ((7.5, 7.0, ("D3", "A3", "F4"), 0.30), (13.0, 5.6, ("Bb2", "F3", "D4"), 0.33), (17.2, 5.4, ("G2", "D3", "Bb3"), 0.30), (21.2, 6.6, ("A2", "E3", "C#4"), 0.17),
                               (26.4, 6.6, ("D3", "A3", "D4"), 0.26), (31.4, 5.6, ("F2", "C3", "A3"), 0.30), (35.6, 6.0, ("G2", "D3", "Bb3"), 0.24), (40.4, 7.2, ("A2", "E3", "A3"), 0.16)):
    for name in notes:
        put(score, voice(name, long, "", 6, True) * swell(long, long * 0.38, long * 0.42), at, force)
# one low voice alone, over the field
for at, long, name in ((11.0, 2.6, "A3"), (13.2, 2.4, "F3"), (15.2, 3.4, "G3"), (18.2, 3.6, "D3"), (27.4, 3.0, "D3"), (30.0, 2.6, "F3"), (32.2, 4.2, "E3")):
    put(score, voice(name, long, "uh", 2) * swell(long, 0.7, 1.3), at, 0.34)
# choir of men: from almost nothing to all of them, and it stays on the title
for at, long, notes, vowel, force in ((46.2, 4.8, ("D2", "A2", "D3"), "uh", 0.30), (49.8, 3.6, ("Bb1", "F2", "D3", "F3"), "oh", 0.50), (52.2, 3.2, ("C2", "G2", "E3", "G3"), "oh", 0.72),
                                       (54.3, 6.6, ("D2", "A2", "D3", "F3", "A3", "D4"), "ah", 1.0), (59.4, 5.4, ("Bb1", "F2", "D3", "F3"), "oh", 0.48), (63.2, 7.0, ("D2", "A2", "D3"), "uh", 0.30)):
    for name in notes:
        put(score, voice(name, long, vowel, 9) * swell(long, long * 0.32, long * 0.40), at, force * 0.62)
        if force > 0.6:
            put(score, voice(name, long, "", 6, True) * swell(long, long * 0.30, long * 0.40), at, force * 0.20)
# drums far below: two before the title, one with it
for at, force in ((47.9, 0.35), (49.7, 0.45), (51.5, 0.6), (53.0, 0.7), (53.7, 0.8), (54.4, 1.5), (56.4, 0.5), (58.4, 0.4)):
    drum = thud(3.0, 44, 1.6, 1.3) * 1.5 + thud(3.0, 88, 1.0, 0.5) * 0.7 + grit(3.0, 60, 700, 0.18) * 0.9
    put(score, drum, at, force * 0.9)
wet = np.stack([room(score[:, i], 4.2, 3000, 0.62)[:, i] for i in range(2)], 1)[: len(score)]
save("score", warm(wet / np.abs(wet).max() * 1.15, 1.2), 0.80, 3.0)

import aud

for name, rate in (("score", 192000), ("wind", 128000)):
    path = os.path.join(OUT, name)
    aud.Sound(path + ".wav").write(path + ".ogg", R, aud.CHANNELS_STEREO, aud.FORMAT_FLOAT32, aud.CONTAINER_OGG, aud.CODEC_VORBIS, rate)
    os.remove(path + ".wav")

# --- the guide voice: slower and lower than it came, with the room of a crypt. That of Dornak stays near ------------------------------------------
for path in sorted(glob.glob(os.path.join(OUT, "..", "..", "..", "build", "voice", "*.raw.wav"))):
    with wave.open(path, "rb") as f:
        rate, wide = f.getframerate(), f.getnchannels()
        x = np.frombuffer(f.readframes(f.getnframes()), "<i2").astype(float)[::wide] / 32768
    name = os.path.basename(path)[:-8]
    loud = np.flatnonzero(np.abs(x) > 0.012)
    x = x[max(loud[0] - 400, 0): loud[-1] + int(rate * 0.12)]
    slow = 0.87 if name.startswith("narr") else 0.84
    n = int(len(x) / slow * R / rate)
    x = np.interp(np.linspace(0, len(x) - 1, n), np.arange(len(x)), x)
    x = shape(x, [(30, -30), (70, 0), (120, 5), (260, 3), (700, 0), (2500, 1), (5000, -2), (9000, -10), (20000, -30)])
    # an old throat: a rough edge that follows the voice
    edge = band(warm(x / np.abs(x).max() * 3, 2.5), 90, 2600) * 0.16
    x = warm((x / np.abs(x).max() + edge) * 0.9, 1.6)
    x = np.concatenate([x, np.zeros(int(0.3 * R))])
    x = room(x, 2.6, 2600, 0.24, 0.03) if name.startswith("narr") else room(x, 0.6, 3000, 0.10)
    print("SPEECH", name, round(n / R, 2))
    save("voice/" + name, x[: int((n / R + 2.0) * R)], 0.86, 0.4)
