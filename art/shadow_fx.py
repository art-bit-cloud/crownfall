"""The sheets of the Algoz: living smoke and ash, drawn here from noise. 4 x 4 pictures of 256 px.
Red: how much of the picture is shadow. Green: the pale ash that burns on the edge of it.
blender -b --factory-startup --python art/shadow_fx.py [-- name name]"""
import os
import sys

import bpy
import numpy as np

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "fx", "algoz")
CELL = 256
Y, X = np.mgrid[0:CELL, 0:CELL].astype(np.float32)
X, Y = (X + 0.5) / CELL * 2 - 1, 1 - (Y + 0.5) / CELL * 2
R, A = np.hypot(X, Y), np.arctan2(Y, X)


def step(low, high, v):
    s = np.clip((v - low) / (high - low), 0, 1)
    return s * s * (3 - 2 * s)


class Noise:
    def __init__(self, seed):
        self.grid = np.random.default_rng(seed).random((64, 64)).astype(np.float32)

    def at(self, x, y):
        i, j = np.floor(x).astype(int), np.floor(y).astype(int)
        u, v = x - i, y - j
        u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
        g = lambda a, b: self.grid[a % 64, b % 64]
        return (g(i, j) * (1 - u) + g(i + 1, j) * u) * (1 - v) + (g(i, j + 1) * (1 - u) + g(i + 1, j + 1) * u) * v

    def cloud(self, x, y, octaves=5):
        total, size, weight = 0, 0, 1
        for k in range(octaves):
            total = total + self.at(x * 2 ** k + 7.3 * k, y * 2 ** k + 3.1 * k) * weight
            size += weight
            weight *= 0.55
        return np.clip((total / size - 0.27) / 0.46, 0, 1)


def turned(angle):
    c, s = np.cos(angle), np.sin(angle)
    return X * c - Y * s, X * s + Y * c


def inked(body, t, rim=1.0):
    """The body of smoke, and the ash where it is thin."""
    dark = step(0.02, 0.85, body) ** 0.8
    ash = step(0.03, 0.22, body) * (1 - step(0.22, 0.60, body)) * rim * 0.75
    return dark, ash


def burst(noise, t, reach=0.86, spikes=5.0, flat=1.0):
    """Torn smoke that leaves the place of the blow."""
    grown = 1 - (1 - t) ** 3
    front = 0.20 + (reach - 0.20) * grown
    teeth = noise.at(np.cos(A) * spikes + 20, np.sin(A) * spikes + 20)
    edge = front * (0.38 + 0.85 * teeth ** 1.4)
    grain = noise.cloud(X / (0.25 + front) * 3.4 + 11, Y / (0.25 + front) * 3.4 + 5 - t)
    body = step(1.1, 0.15, R / edge) * step(0.62 * t - 0.22, 0.62 * t + 0.34, grain)
    # the middle opens as it goes
    body *= step(-0.20, 0.40, R - 0.45 * t * edge / reach)
    dark, ash = inked(np.clip(body * 2.4, 0, 1) * (1 - step(0.72, 1.0, t)), t, (1 - t) ** 0.8)
    core = np.exp(-(R / (0.13 + 0.10 * t)) ** 2) * step(0.16, 0.0, t)
    flakes = step(0.80, 0.90, noise.at(X * 24 / (0.3 + front), Y * 24 / (0.3 + front))) * step(edge * 1.35, edge * 0.8, R) * (1 - t)
    return dark, np.clip(ash + core * 1.2 + flakes * 0.8, 0, 1)


def arc(noise, t, start, sweep):
    """The way of the arm, left behind as a torn ribbon."""
    done = 1 - (1 - min(t / 0.35, 1.0)) ** 2
    along = ((A - start) * np.sign(sweep)) % (2 * np.pi) / abs(sweep)
    here = step(0.0, 0.30, along) * step(0.0, 0.16, done - along)
    middle = 0.64 + 0.10 * t
    thick = 0.24 * np.sin(np.clip(along, 0, 1) * np.pi) ** 0.6 + 0.02
    grain = noise.cloud(along * 4 + 9 - t * 0.8, (R - middle) * 16 + 9)
    ribbon = step(1.0, 0.1, np.abs(R - middle - 0.16 * (grain - 0.5)) / thick) * here
    body = ribbon * step(0.95 * t - 0.05, 0.95 * t + 0.55, grain)
    dark, ash = inked(body, t, 1 - t)
    lip = step(0.035, 0.0, np.abs(R - middle - thick * 0.6 - 0.10 * (grain - 0.5))) * here * grain * (1 - t) ** 1.5
    return dark, np.clip(ash + lip * 0.9, 0, 1)


def roots(noise, t, arms=9.0, ring=True):
    """On the ground: a pool that throws roots of shadow to every side."""
    grown = 1 - (1 - t) ** 3
    front = 0.12 + 0.80 * grown
    bend = A + 0.55 * (noise.cloud(X * 1.7 + 30, Y * 1.7 + 30, 2) - 0.5) * R * 1.6
    vein = np.abs(noise.at(np.cos(bend) * arms + 32, np.sin(bend) * arms + 32) - 0.5) * 2
    width = 0.30 * (1 - R / (front + 0.02)).clip(0, 1) ** 0.6
    body = step(width + 0.05, width * 0.35, vein) * step(front, front * 0.8, R)
    grain = noise.cloud(X * 5 + 3, Y * 5 + 8 + t)
    pool = step(1.0, 0.45, R / (0.20 + 0.34 * grown) + (grain - 0.5) * 1.3)
    body = np.maximum(body * step(0.0, 0.7, grain + 0.15), pool)
    if ring:
        wave = np.exp(-((R - front + 0.12 * (grain - 0.5)) / (0.05 + 0.03 * t)) ** 2) * step(0.25, 0.85, grain)
        body = np.maximum(body, wave * (1 - t))
    fade = 1 - step(0.55, 1.0, t)
    dark, ash = inked(body * fade, t, (1 - t) ** 1.2)
    return dark, np.clip(ash * 0.9, 0, 1)


def plume(noise, t, wide=0.42, rise=0.5, down=False):
    """A body that turns into smoke and goes up in rags."""
    y = Y + 0.35 - rise * t
    if down:
        y = -Y + 0.25 - rise * t
    lean = X + 0.16 * (noise.cloud(np.full_like(X, 4.0), Y * 2.2 + 12 - 2.4 * t, 3) - 0.5) * 2 * (1 + 2 * t)
    shape = step(1.15, 0.05, np.hypot(lean / (wide * (0.75 + 0.6 * t)), y / 0.62))
    grain = noise.cloud(lean * 3.4 + 17, Y * 2.2 + 17 - 2.2 * t)
    body = shape * step(0.80 * t - 0.12, 0.80 * t + 0.50, grain)
    dark, ash = inked(body * step(0.0, 0.10, t + 0.06) * (1 - step(0.75, 1.0, t)), t, 0.9 * (1 - 0.6 * t))
    flakes = step(0.82, 0.92, noise.at(X * 20 + 5, Y * 20 - 9 * t + 40)) * step(1.25, 0.6, np.hypot(lean / wide, y / 0.75)) * (1 - t)
    return dark, np.clip(ash + flakes * 0.7, 0, 1)


def pool(noise, t):
    """Turns for ever around his feet: the end meets the beginning."""
    def one(s):
        x, y = turned(0.9 * s + 1.6 * R)
        return noise.cloud(x * 2.6 + 21, y * 2.6 + 21)
    grain = one(t) * (1 - t) + one(t - 1) * t
    body = step(0.95, 0.10, R) * step(0.15, 0.85, grain + 0.25 * (1 - R))
    dark, ash = inked(body, 0, 0.55)
    return dark * 0.9, ash


SHEETS = {
    "attack_1": lambda n, t: burst(n, t, 0.62, 3.0), "attack_2": lambda n, t: burst(n, t, 0.70, 4.0),
    "attack_3": lambda n, t: arc(n, t, -2.2, 4.4), "attack_4": lambda n, t: burst(n, t, 0.88, 6.0),
    "spin": lambda n, t: roots(n, t, 7.0), "skill_2": lambda n, t: burst(n, t, 0.92, 7.5),
    "skill_3": lambda n, t: arc(n, t, 2.6, -5.2), "skill_4": lambda n, t: burst(n, t, 0.90, 5.0),
    "ultimate": lambda n, t: roots(n, t, 10.0), "aura": pool,
    "dodge": lambda n, t: plume(n, t, 0.46, 0.42), "buff": lambda n, t: plume(n, t, 0.55, 0.30),
    "debuff": lambda n, t: roots(n, t, 5.0, False), "death": lambda n, t: plume(n, t, 0.50, 0.70),
}

asked = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(SHEETS)
os.makedirs(OUT, exist_ok=True)
for place, name in enumerate(SHEETS):
    if name not in asked:
        continue
    noise = Noise(40 + place)
    sheet = np.zeros((CELL * 4, CELL * 4, 4), np.float32)
    sheet[..., 3] = 1
    inside = step(1.0, 0.86, np.maximum(np.abs(X), np.abs(Y)))
    for i in range(16):
        dark, ash = SHEETS[name](noise, i / 16 if name == "aura" else (i + 0.5) / 16)
        row, column = divmod(i, 4)
        sheet[row * CELL:(row + 1) * CELL, column * CELL:(column + 1) * CELL, 0] = dark * inside
        sheet[row * CELL:(row + 1) * CELL, column * CELL:(column + 1) * CELL, 1] = ash * inside
    image = bpy.data.images.new(name, CELL * 4, CELL * 4)
    image.colorspace_settings.name = "Non-Color"
    image.pixels.foreach_set(sheet[::-1].ravel())
    image.filepath_raw = os.path.join(OUT, name + ".png")
    image.file_format = "PNG"
    image.save()
    print("SHEET", name)
