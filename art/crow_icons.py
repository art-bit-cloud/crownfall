"""Icons of the abilities of the Mago dos Corvos, with the brush of art/hud_icons.py.
blender -b --factory-startup --python art/crow_icons.py"""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
exec(compile(open(os.path.join(HERE, "hud_icons.py"), encoding="utf-8").read().split("# a runner to the right")[0], os.path.join(HERE, "hud_icons.py"), "exec"))
V, U = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32) / SIZE
RNG = np.random.default_rng(5)


def soft(d):
    """1 where the distance is negative, with a smooth edge."""
    return np.clip(0.5 - d * SIZE / 2.0, 0, 1)


def picture(light, cover):
    return np.stack((light, light, light * 1.03, cover), 2).astype(np.float32)


def saw(cx, cy, r, teeth, turn=0.0, hole=0.16):
    """A disc with curved teeth, dark inside and bright at the edge."""
    x, y = U - cx, V - cy
    far, ang = np.hypot(x, y) / r, np.arctan2(y, x) / (2 * math.pi) + turn
    edge = 0.72 + 0.28 * ((ang * teeth - far * 0.9) % 1.0) ** 2.0
    body = soft((far - edge) * r) * (1 - soft((far - hole) * r))
    ring = np.exp(-((far - 0.46) / 0.035) ** 2) * (((ang * 3 + 0.1) % 1.0) > 0.22)
    light = 0.20 + 0.75 * np.clip(1 - (edge - far) / 0.22, 0, 1) ** 1.6 + 0.6 * ring + 0.10 * np.sin(ang * 80 + far * 9)
    return picture(np.clip(light, 0, 1), body)


def world(cx, cy, r, bands=0.0, holes=7):
    x, y = (U - cx) / r, (V - cy) / r
    far = np.hypot(x, y)
    z = np.sqrt(np.clip(1 - far ** 2, 0, 1))
    day = np.clip(x * -0.50 + y * -0.62 + z * 0.60, 0, 1)
    tone_of = 0.75 + bands * 0.25 * np.sin(y * 13 + np.sin(x * 4) * 0.7)
    for _ in range(holes):
        a, d, s = RNG.random() * 6.28, RNG.random() * 0.75, 0.10 + RNG.random() * 0.14
        q = np.hypot(x - math.cos(a) * d, y - math.sin(a) * d) / s
        tone_of = tone_of * np.where(q < 1, 0.62, 1) + 0.18 * np.exp(-((q - 1.05) / 0.12) ** 2)
    return picture(np.clip(0.08 + day * tone_of * 1.15, 0, 1), soft((far - 1) * r))


def many(*layers):
    out = layers[0]
    for layer in layers[1:]:
        out = over(out, layer)
    return out


# Disco Partido: the great disc and the pieces that leave it
save("disc", many(strokes([([(0.40, 0.60), (0.60, 0.34), (0.84, 0.16)], 0.05, 0.6, 7), ([(0.42, 0.62), (0.66, 0.60), (0.90, 0.56)], 0.05, 0.6, 7), ([(0.38, 0.62), (0.52, 0.78), (0.72, 0.92)], 0.05, 0.6, 7)], 51),
                  saw(0.36, 0.60, 0.34, 9), saw(0.82, 0.17, 0.13, 6, 0.1), saw(0.87, 0.55, 0.11, 6, 0.3), saw(0.72, 0.88, 0.10, 6, 0.6)))

# Eclipse: the black sun, its fire and the circle below
x, y = U - 0.5, V - 0.40
far, ang = np.hypot(x, y), np.arctan2(y, x)
rays = 0.25 + 0.055 * np.sin(ang * 9 + 1) + 0.045 * np.sin(ang * 17) + 0.02 * np.sin(ang * 31)
fire = picture(np.clip(1.05 - (far - 0.20) / 0.16, 0.3, 1), soft(far - rays) * np.clip(1.1 - (far - 0.20) / 0.16, 0, 1))
sun = picture(0.05 + 0.85 * np.exp(-((far - 0.195) / 0.012) ** 2), soft(far - 0.20))
save("eclipse", many(strokes([(arc(0.5, 0.80, 0.46, 0, 360, 0.30), 0.045, 0.85, 12), (arc(0.5, 0.80, 0.30, 0, 360, 0.30), 0.03, 0.55, 8)], 52), fire, sun))

# Estrela Arrancada: the star that falls with its fire behind
trail = strokes([([(0.98, 0.02), (0.70, 0.30), (0.40, 0.62)], 0.20, 0.8, 26), ([(0.72, 0.0), (0.54, 0.26), (0.36, 0.56)], 0.06, 0.6, 7), ([(1.0, 0.30), (0.74, 0.46), (0.46, 0.68)], 0.06, 0.6, 7)], 53)
x, y = U - 0.36, V - 0.66
far, ang = np.hypot(x, y), np.arctan2(y, x)
turned = np.hypot(x, y)
p, q = (x + y) / math.sqrt(2), (x - y) / math.sqrt(2)
long, short = (np.sqrt(np.abs(x)) + np.sqrt(np.abs(y))) ** 2 - 0.33, (np.sqrt(np.abs(p)) + np.sqrt(np.abs(q))) ** 2 - 0.21
star = picture(np.clip(1.1 - far / 0.45, 0.35, 1), soft(np.minimum(np.minimum(long, short) * 0.6, turned - 0.095)))
save("star", many(trail, star, strokes([([(0.06, 0.96), (0.36, 0.91), (0.72, 0.96)], 0.05, 0.75, 8)], 54)))

# Orbita Final: the great world with its ring, and the others on their ways
back = strokes([(arc(0.50, 0.50, 0.47, 180, 360, 0.36, -18), 0.03, 0.6, 6), (arc(0.50, 0.46, 0.30, 180, 360, 0.26, -18), 0.07, 0.8, 12)], 55)
front = strokes([(arc(0.50, 0.50, 0.47, 0, 180, 0.36, -18), 0.03, 0.75, 6), (arc(0.50, 0.46, 0.30, 0, 180, 0.26, -18), 0.07, 1.0, 12)], 56)
save("orbit", many(back, world(0.50, 0.46, 0.20, 1.0, 0), front, world(0.13, 0.72, 0.10), world(0.86, 0.26, 0.085), world(0.66, 0.80, 0.075), world(0.20, 0.17, 0.06)))
