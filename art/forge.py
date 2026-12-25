"""Modeling kit for armor: curved plates with raised trims, engraved lines, horns, cloth and mail.
A Surface maps (u, v) to a point, so trims and engravings follow the plate they decorate.
Loaded by hero_model.py, from make_models.py or from an open Blender."""
import math
import os
import random
import bpy
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else r"A:\Jogos\rpg-acao\art"
TEXTURES = os.path.join(HERE, "textures")

# name: (color, metallic, roughness, texture, tile size in meters, normal strength)
MATERIALS = {
    "plate": ((0.085, 0.09, 0.115), 1.0, 0.36, "metal", 0.30, 0.8),
    "steel": ((0.46, 0.45, 0.47), 1.0, 0.30, "metal", 0.22, 0.7),
    "gold": ((0.80, 0.52, 0.22), 1.0, 0.30, "metal", 0.20, 0.7),
    "mail": ((0.10, 0.10, 0.12), 0.9, 0.48, "scales", 0.085, 1.0),
    "cape": ((0.15, 0.006, 0.014), 0.0, 0.80, "cloth", 0.22, 1.0),
    "leather": ((0.09, 0.05, 0.03), 0.0, 0.65, "cloth", 0.12, 0.8),
    "bone": ((0.50, 0.44, 0.32), 0.0, 0.62, "metal", 0.16, 1.0),
    "rust": ((0.20, 0.105, 0.06), 0.8, 0.62, "metal", 0.14, 1.6),
    "rag": ((0.055, 0.06, 0.07), 0.0, 0.9, "cloth", 0.14, 1.2),
    "sack": ((0.20, 0.13, 0.07), 0.0, 0.9, "cloth", 0.16, 1.2),
    "soul": ((0.45, 0.95, 1.0), 0.0, 0.4, None, 1.0, 0.0),
    "stone": ((0.21, 0.205, 0.215), 0.0, 0.82, "stone", 1.1, 1.0),
    "stone_dark": ((0.115, 0.11, 0.12), 0.0, 0.85, "stone", 1.1, 1.0),
    "bark": ((0.075, 0.062, 0.055), 0.0, 0.9, "stone", 0.5, 1.5),
    "iron": ((0.10, 0.10, 0.11), 1.0, 0.45, "metal", 0.35, 1.0),
    "flame": ((1.0, 0.68, 0.30), 0.0, 0.4, None, 1.0, 0.0),
    "life": ((0.15, 0.85, 0.30), 0.0, 0.4, None, 1.0, 0.0),
    "void": ((0.004, 0.004, 0.006), 0.0, 0.9, None, 1.0, 0.0),
    "glow": ((0.55, 0.75, 1.0), 0.0, 0.4, None, 1.0, 0.0),
}


# --- tileable textures ------------------------------------------------------

def _noise(n, slope, seed, low=1.0):
    rng = np.random.default_rng(seed)
    fy, fx = np.meshgrid(np.fft.fftfreq(n) * n, np.fft.fftfreq(n) * n, indexing="ij")
    f = np.maximum(np.hypot(fx, fy), 1.0)
    out = np.fft.ifft2(np.fft.fft2(rng.standard_normal((n, n))) * f ** -slope * (f >= low)).real
    return (out - out.mean()) / out.std()


def _save(name, rgb, color=False):
    n = rgb.shape[0]
    image = bpy.data.images.get(name) or bpy.data.images.new(name, n, n)
    image.colorspace_settings.name = "sRGB" if color else "Non-Color"
    data = np.ones((n, n, 4), dtype=np.float32)
    data[..., :3] = np.clip(rgb, 0, 1)
    image.pixels.foreach_set(data.ravel())
    os.makedirs(TEXTURES, exist_ok=True)
    image.filepath_raw = os.path.join(TEXTURES, name + ".png")
    image.file_format = "PNG"
    image.save()
    return image


def _normal(height, strength):
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    length = np.sqrt(dx * dx + dy * dy + 1)
    return np.stack([-dx / length, -dy / length, 1 / length], -1) * 0.5 + 0.5


def make_textures(n=512):
    y, x = np.meshgrid(np.arange(n) / n, np.arange(n) / n, indexing="ij")
    # battered steel: soft dents, fine grain and scratches
    rng = random.Random(5)
    scratches = np.zeros((n, n))
    for _ in range(150):
        px, py, a = rng.random() * n, rng.random() * n, rng.random() * math.pi
        deep, length = rng.uniform(0.2, 1.0), rng.uniform(0.03, 0.25) * n
        for t in np.arange(0, length, 0.5):
            scratches[int(py + math.sin(a) * t) % n, int(px + math.cos(a) * t) % n] = -deep
    dents = _noise(n, 1.9, 1, 3)
    metal = dents * 0.45 + _noise(n, 0.7, 2, 20) * 0.10 + scratches * 0.7
    smudge = _noise(n, 1.4, 3, 2)
    dirt = np.clip(_noise(n, 1.5, 4, 2) * 0.5 + 0.2, 0, 1)
    scale_height, scale_id = _scales(x, y)
    weave = np.sin(x * math.tau * 64) * np.sin(y * math.tau * 64)
    cloth = weave * 0.35 + _noise(n, 2.2, 6, 2) * 1.6
    pits = np.minimum(_noise(n, 1.2, 8, 6), 0.4)
    ways = _noise(n, 2.0, 9, 2)
    cracks = np.exp(-(ways / 0.035) ** 2) * (_noise(n, 1.8, 10, 2) > 0.1)
    stone = _noise(n, 1.8, 11, 2) * 1.2 + pits * 0.9 - cracks * 2.2
    moss = np.clip(_noise(n, 1.7, 12, 2) - 0.6, 0, 1)
    for name, height, strength, rough, shade in (
            ("stone", stone, 0.45, 1.0 + pits * 0.06, np.clip(0.80 + pits * 0.16 + _noise(n, 1.6, 13, 2) * 0.07 - cracks * 0.45 - moss * 0.25, 0, 1)),
            ("metal", metal, 0.55, 1.0 + smudge * 0.16 - scratches * 0.3, 1.0 - dirt * 0.18 - scratches * 0.30),
            ("scales", scale_height * 14, 0.55, 1.0 + smudge * 0.08, 0.35 + 0.65 * np.clip(scale_height * 1.6, 0, 1) * scale_id),
            ("cloth", cloth, 0.30, 1.0 + weave * 0.05, 0.85 + weave * 0.08 + _noise(n, 1.6, 7, 2) * 0.10)):
        _save(name + "_normal", _normal(height, strength))
        r = np.clip(rough * 0.7, 0, 1)
        _save(name + "_rough", np.stack([np.ones_like(r), r, np.ones_like(r)], -1))
        _save(name + "_color", np.stack([np.clip(shade, 0, 1)] * 3, -1), True)


def _scales(x, y):
    """Four by four overlapping pointed scales per tile."""
    height, tone = np.zeros_like(x), np.ones_like(x)
    for row in range(-1, 6):
        for col in range(-1, 6):
            cx, cy = (col + (row % 2) * 0.5) / 4, row / 4
            dx, dy = np.abs(x - cx) * 4, (cy - y) * 4 + 0.5
            inside = (dy > -0.75 + dx * 1.1) & (dx < 0.52) & (dy < 1.0)
            h = 0.45 + 0.35 * (1 - dx * 1.6) - dy * 0.32
            better = inside & (h > height)
            height[better] = h[better]
            tone[better] = 0.8 + 0.2 * math.sin((row % 4) * 12.9 + (col % 4) * 7.3)
    return np.clip(height, 0, 1), tone


def material(name):
    found = bpy.data.materials.get(name)
    if found:
        return found
    color, metallic, rough, texture, _tile, strength = MATERIALS[name]
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.use_backface_culling = False
    tree = mat.node_tree
    node = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")  # names follow the interface language
    node.inputs["Base Color"].default_value = (*color, 1)
    node.inputs["Metallic"].default_value = metallic
    node.inputs["Roughness"].default_value = rough
    mat.diffuse_color = (*color, 1)
    if name in ("glow", "soul", "flame", "life"):
        node.inputs["Emission Color"].default_value = {"glow": (0.1, 0.35, 1.0, 1), "soul": (0.05, 0.60, 1.0, 1), "flame": (1.0, 0.55, 0.16, 1), "life": (0.05, 0.9, 0.2, 1)}[name]
        node.inputs["Emission Strength"].default_value = 3.0
    if texture is None:
        return mat

    def image(suffix):
        tex = tree.nodes.new("ShaderNodeTexImage")
        path = os.path.join(TEXTURES, texture + suffix + ".png")
        tex.image = bpy.data.images.load(path, check_existing=True)
        tex.image.colorspace_settings.name = "sRGB" if suffix == "_color" else "Non-Color"
        return tex
    # base color = vertex color x texture. The plate color itself lives in the vertex color.
    vertex = tree.nodes.new("ShaderNodeVertexColor")
    vertex.layer_name = "Color"
    mix = tree.nodes.new("ShaderNodeMix")
    mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
    mix.inputs[0].default_value = 1.0
    tree.links.new(image("_color").outputs[0], mix.inputs[6])
    tree.links.new(vertex.outputs[0], mix.inputs[7])
    tree.links.new(mix.outputs[2], node.inputs["Base Color"])
    split = tree.nodes.new("ShaderNodeSeparateColor")
    tree.links.new(image("_rough").outputs[0], split.inputs[0])
    scale = tree.nodes.new("ShaderNodeMath")
    scale.operation = "MULTIPLY"
    scale.inputs[1].default_value = rough / 0.7
    tree.links.new(split.outputs[1], scale.inputs[0])
    tree.links.new(scale.outputs[0], node.inputs["Roughness"])
    bump = tree.nodes.new("ShaderNodeNormalMap")
    bump.inputs[0].default_value = strength
    tree.links.new(image("_normal").outputs[0], bump.inputs[1])
    tree.links.new(bump.outputs[0], node.inputs["Normal"])
    return mat


# --- curves -----------------------------------------------------------------

def lerp(a, b, t):
    return a + (b - a) * t


def smooth(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


def spline(points, count):
    """Catmull-Rom through points of any size, returned as tuples."""
    p = [np.array(q, dtype=float) for q in points]
    if len(p) == 2:
        return [tuple(lerp(p[0], p[1], i / (count - 1))) for i in range(count)]
    p = [2 * p[0] - p[1]] + p + [2 * p[-1] - p[-2]]
    spans, out = len(p) - 3, []
    for i in range(count):
        x = min(i / (count - 1) * spans, spans - 1e-6)
        k, t = int(x), x - int(x)
        a, b, c, d = p[k:k + 4]
        out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)))
    return out


def profile(keys):
    """Smooth function through (x, value) pairs."""
    xs = np.array([k[0] for k in keys], dtype=float)
    ys = np.array([k[1] for k in keys], dtype=float)
    m = np.gradient(ys, xs) if len(xs) > 2 else np.full(len(xs), (ys[-1] - ys[0]) / (xs[-1] - xs[0]))

    def f(x):
        x = min(max(x, xs[0]), xs[-1])
        i = min(int(np.searchsorted(xs, x, "right")) - 1, len(xs) - 2)
        h = xs[i + 1] - xs[i]
        t = (x - xs[i]) / h
        return float((2 * t ** 3 - 3 * t * t + 1) * ys[i] + (t ** 3 - 2 * t * t + t) * h * m[i]
                     + (-2 * t ** 3 + 3 * t * t) * ys[i + 1] + (t ** 3 - t * t) * h * m[i + 1])
    return f


# --- surfaces ---------------------------------------------------------------

class Surface:
    """top(u) and bottom(u) trim the plate between v 0 and 1; push(u, v) adds relief along the normal."""

    def __init__(self, f, top=None, bottom=None, push=None, out=None):
        self.f, self.top, self.bottom, self.push = f, top or (lambda u: 0.0), bottom or (lambda u: 1.0), push
        self.out = out
        self.sign = 1.0
        if out is not None:
            p, n = self._raw(0.0, 0.5)
            self.sign = 1.0 if n.dot(p - Vector(out)) >= 0 else -1.0

    def _raw(self, u, v):
        e = 0.004
        p = Vector(self.f(u, v))
        du = Vector(self.f(u + e, v)) - Vector(self.f(u - e, v))
        dv = Vector(self.f(u, v + e)) - Vector(self.f(u, v - e))
        n = du.cross(dv)
        return p, n.normalized() if n.length > 1e-12 else Vector((0, 0, 1))

    def base(self, u, v):
        w = min(max(u, -1.0), 1.0)
        v = lerp(self.top(w), self.bottom(w), v)
        p, n = self._raw(u, v)
        n = n * self.sign
        return (p + n * self.push(w, v) if self.push else p), n

    def at(self, u, v, lift=0.0):
        p, n = self.base(u, v)
        if self.push:
            e = 0.012
            du = self.base(u + e, v)[0] - self.base(u - e, v)[0]
            dv = self.base(u, v + e)[0] - self.base(u, v - e)[0]
            m = du.cross(dv)
            if m.length > 1e-12:
                m.normalize()
                n = m if m.dot(n) >= 0 else -m
        return p + n * lift, n


def around(a, b, radius, half, face=0.0, ell=(1.0, 1.0), front=(0, 1, 0), **kw):
    """Plate wrapped around the axis a to b. Angle 0 looks to the front, 90 to +X."""
    a, b = Vector(a), Vector(b)
    axis = (b - a).normalized()
    f_dir = (Vector(front) - axis * Vector(front).dot(axis)).normalized()
    r_dir = f_dir.cross(axis)
    if r_dir.x < 0:
        r_dir = -r_dir
    r = profile(radius) if isinstance(radius, (list, tuple)) else (lambda v: radius)

    def f(u, v):
        t = math.radians(face + u * half)
        c = a + (b - a) * v
        return c + f_dir * (math.cos(t) * r(v) * ell[1]) + r_dir * (math.sin(t) * r(v) * ell[0])
    mid = a + (b - a) * 0.5
    return Surface(f, out=mid, **kw)


def dome(center, size, front_half, tilt, **kw):
    """Shoulder shape: v goes from the neck side (tilt[0] degrees from up) to the outside; u from back to front."""
    c = Vector(center)

    def f(u, v):
        a, b = math.radians(u * front_half), math.radians(lerp(tilt[0], tilt[1], v))
        return c + Vector((math.sin(b) * math.cos(a) * size[0], math.sin(a) * size[1], math.cos(b) * math.cos(a) * size[2]))
    return Surface(f, out=c, **kw)


# --- building ---------------------------------------------------------------

class Part:
    """Collects geometry, then becomes one mesh."""

    def __init__(self, name):
        self.name = name
        self.verts, self.colors, self.weights = [], [], []
        self.faces, self.uvs, self.mats = [], [], []
        self.flip = False

    def add(self, verts, faces, uvs, mat, bone, shade=None):
        """uvs: one per vertex, in meters. bone: a name or a function of the point returning {bone: weight}."""
        start = len(self.verts)
        color = np.array(MATERIALS[mat][0])
        tile = MATERIALS[mat][4]
        for i, p in enumerate(verts):
            w = bone(p) if callable(bone) else {bone: 1.0}
            k = shade[i] if shade else 1.0
            if self.flip:
                p = Vector((-p[0], p[1], p[2]))
                w = {(n[:-2] + "_l" if n.endswith("_r") else n): x for n, x in w.items()}
            self.verts.append(tuple(p))
            self.weights.append(w)
            self.colors.append(tuple(np.clip(color * k, 0, 1)))
        for face in faces:
            face = list(face)
            if self.flip:
                face.reverse()
            self.faces.append([start + i for i in face])
            self.uvs.append([(uvs[i][0] / tile, uvs[i][1] / tile) for i in face])
            self.mats.append(mat)

    def both(self, build):
        """Builds the right side and its mirror."""
        for self.flip in (False, True):
            build()
        self.flip = False

    def plate(self, surface, mat, bone, nu=20, nv=12, thick=0.010, trim="gold", r=0.006, sides=(1, 1, 1, 1), wear=0.5, close=False):
        """sides: which borders get a trim (top, bottom, left, right)."""
        verts, uvs, shade = [], [], []
        us = [-1 + 2 * i / nu for i in range(nu + 1)]
        vs = [j / nv for j in range(nv + 1)]
        grid = [[surface.at(u, v) for u in us] for v in vs]
        width = sum((grid[nv // 2][i + 1][0] - grid[nv // 2][i][0]).length for i in range(nu))
        height = sum((grid[j + 1][nu // 2][0] - grid[j][nu // 2][0]).length for j in range(nv))
        for layer in (0, 1):
            for j, v in enumerate(vs):
                for i, u in enumerate(us):
                    p, n = grid[j][i]
                    verts.append(p - n * thick * layer)
                    uvs.append((u * width / 2, -v * height))
                    border = min((1 - abs(u)) * width / 2, min(v, 1 - v) * height)
                    shade.append((1.0 + wear * math.exp(-border / 0.012)) if layer == 0 else 0.5)
        row, count = nu + 1, (nu + 1) * (nv + 1)
        a, b, c = grid[nv // 2][nu // 2][0], grid[nv // 2][nu // 2 + 1][0], grid[nv // 2 + 1][nu // 2][0]
        up = (b - a).cross(c - a).dot(grid[nv // 2][nu // 2][1]) > 0
        faces = []
        for j in range(nv):
            for i in range(nu):
                q = (j * row + i, j * row + i + 1, (j + 1) * row + i + 1, (j + 1) * row + i)
                faces.append(q if up else q[::-1])
                faces.append(tuple(k + count for k in (q[::-1] if up else q)))
        ring = [i for i in range(row)] + [j * row + nu for j in range(1, nv + 1)] \
            + [nv * row + i for i in range(nu - 1, -1, -1)] + [j * row for j in range(nv - 1, 0, -1)]
        for k in range(len(ring)):
            p, q = ring[k], ring[(k + 1) % len(ring)]
            faces.append((q, p, p + count, q + count) if up else (p, q, q + count, p + count))
        self.add(verts, faces, uvs, mat, bone, shade)
        if trim:
            m = max(nu, nv)
            lines = ([(-1 + 2 * k / m, 0) for k in range(m + 1)], [(-1 + 2 * k / m, 1) for k in range(m + 1)],
                     [(-1, k / m) for k in range(m + 1)], [(1, k / m) for k in range(m + 1)])
            for on, line in zip(sides, lines):
                if on:
                    self.tube([surface.at(u, v, 0.001)[0] - surface.at(u, v)[1] * thick * 0.4 for u, v in line], r, trim, bone, 6)
        return surface

    def tube(self, points, radius, mat, bone, sides=8, flat=1.0, face=None, rings=0, closed=False):
        """radius: number, or list spread along the tube. flat squeezes it along the face direction.
        rings adds ridges, as on a horn."""
        pts = [Vector(p) for p in points]
        n = len(pts)
        r = radius if isinstance(radius, (list, tuple)) else [radius, radius]
        rf = profile([(i / (len(r) - 1), x) for i, x in enumerate(r)])
        tangents = [((pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()) for i in range(n)]
        side = Vector(face) if face else (Vector((0, 0, 1)) if abs(tangents[0].z) < 0.9 else Vector((0, 1, 0)))
        verts, uvs, shade, along = [], [], [], 0.0
        for i, p in enumerate(pts):
            if i:
                along += (p - pts[i - 1]).length
            t = tangents[i]
            side = Vector(face) if face and not callable(face) else side
            side = (side - t * side.dot(t))
            side = side.normalized() if side.length > 1e-6 else t.orthogonal().normalized()
            other = t.cross(side)
            x = i / (n - 1)
            rad = max(rf(x), 0.0004)
            dark = 1.0
            if rings:
                step = (x * rings) % 1.0
                rad *= 1.06 - 0.17 * step
                dark = 1.1 - 0.6 * step ** 3
            for k in range(sides):
                a = math.tau * k / sides
                verts.append(p + side * math.cos(a) * rad * flat + other * math.sin(a) * rad)
                uvs.append((a / math.tau * rf(0.3) * 6, along))
                shade.append(dark)
        faces = []
        for i in range(n - 1):
            for k in range(sides):
                m = (k + 1) % sides
                faces.append((i * sides + k, i * sides + m, (i + 1) * sides + m, (i + 1) * sides + k))
        faces.append(tuple(range(sides))[::-1])
        faces.append(tuple((n - 1) * sides + k for k in range(sides)))
        self.add(verts, faces, uvs, mat, bone, shade)

    def horn(self, points, radii, mat, bone, sides=10, flat=1.0, face=None, rings=0, count=26):
        self.tube(spline(points, count), radii, mat, bone, sides, flat, face, rings)

    def line(self, surface, uvs, radius, mat, bone, lift=0.001, count=22, sides=6, flat=0.6, straight=False):
        """Raised line drawn on a plate. Tapers when radius is a list."""
        path = uvs if straight else spline(uvs, count)
        spots = [surface.at(u, v, lift) for u, v in path]
        pts = [s[0] for s in spots]
        n = sum((s[1] for s in spots), Vector())
        self.tube(pts, radius, mat, bone, sides, flat, tuple(n.normalized()))

    def gem(self, at, normal, size, mat, bone, setting="gold"):
        """Faceted stone in a metal setting."""
        n = Vector(normal).normalized()
        turn = Vector((0, 0, 1)).rotation_difference(n).to_matrix()
        if abs(n.z) < 0.99:
            up = Vector((0, 0, 1)) - n * n.z
            turn = Matrix((n.cross(up.normalized()) * -1, up.normalized(), n)).transposed()
        at = Vector(at)

        def ring(scale, h, count=12):
            return [at + turn @ Vector((math.cos(math.tau * k / count) * size[0] * scale, math.sin(math.tau * k / count) * size[1] * scale, h)) for k in range(count)]
        low, high = ring(1.0, 0.0), ring(0.6, size[0] * 0.55)
        verts = low + high
        faces = [(k, (k + 1) % 12, 12 + (k + 1) % 12, 12 + k) for k in range(12)] + [tuple(range(12, 24))]
        self.add(verts, faces, [(0, 0)] * 24, mat, bone)
        if setting:
            loop = ring(1.12, 0.002, 24)
            self.tube(loop + loop[:2], size[0] * 0.22, setting, bone, 8)

    def loft(self, rings, mat, bone, sides=20, power=2.0, steps=6):
        """rings: (x, y, z, rx, ry). Smooth body under the plates."""
        path = spline(rings, (len(rings) - 1) * steps + 1)
        verts, uvs, along = [], [], 0.0
        for i, (x, y, z, rx, ry) in enumerate(path):
            if i:
                along += (Vector((x, y, z)) - Vector(path[i - 1][:3])).length
            for k in range(sides + 1):
                a = math.tau * k / sides
                c, s = math.cos(a), math.sin(a)
                e = 2.0 / power
                verts.append(Vector((x + math.copysign(abs(c) ** e, c) * rx, y + math.copysign(abs(s) ** e, s) * ry, z)))
                uvs.append((k / sides * 0.085 * max(round(math.tau * (rx + ry) / 2 / 0.085), 1), along))
        row = sides + 1
        faces = []
        down = path[-1][2] < path[0][2]
        for i in range(len(path) - 1):
            for k in range(sides):
                q = (i * row + k, i * row + k + 1, (i + 1) * row + k + 1, (i + 1) * row + k)
                faces.append(q[::-1] if down else q)
        for i, turn in ((0, down), (len(path) - 1, not down)):
            # own vertices, mapped flat
            cap = list(range(len(verts), len(verts) + sides))
            flat = [verts[i * row + k] for k in range(sides)]
            verts += flat
            uvs += [(q[0], q[1]) for q in flat]
            faces.append(tuple(cap if turn else cap[::-1]))
        self.add(verts, faces, uvs, mat, bone)

    def move(self, offset, scale=1.0):
        self.verts = [tuple((Vector(v) + Vector(offset)) * scale) for v in self.verts]

    def build(self, occluders=(), keep=1.0):
        """Creates the object, darkens the hidden corners in the vertex color and adds the bone groups."""
        old = bpy.data.objects.get(self.name)
        if old:
            bpy.data.objects.remove(old, do_unlink=True)
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.verts, [], self.faces)
        names = sorted(set(self.mats))
        for name in names:
            mesh.materials.append(material(name))
        index = {n: i for i, n in enumerate(names)}
        mesh.polygons.foreach_set("material_index", [index[m] for m in self.mats])
        uv = mesh.uv_layers.new(name="UVMap")
        uv.data.foreach_set("uv", [c for face in self.uvs for pair in face for c in pair])
        mesh.update()
        mesh.shade_smooth()
        mesh.set_sharp_from_angle(angle=math.radians(38))
        light = self._occlusion(mesh, occluders)
        layer = mesh.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
        data = np.ones((len(self.verts), 4), dtype=np.float32)
        data[:, :3] = np.array(self.colors) * light[:, None]
        layer.data.foreach_set("color", data.ravel())
        mesh.color_attributes.active_color = layer
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        if keep < 1.0:
            obj.modifiers.new("Fewer", "DECIMATE").ratio = keep
            bpy.context.view_layer.objects.active = obj
            bpy.ops.object.modifier_apply(modifier="Fewer")
            return obj
        groups = {}
        for i, w in enumerate(self.weights):
            for bone, x in w.items():
                if x > 0.001:
                    groups.setdefault(bone, {}).setdefault(round(x, 3), []).append(i)
        for bone, table in groups.items():
            group = obj.vertex_groups.new(name=bone)
            for x, ids in table.items():
                group.add(ids, x, "REPLACE")
        return obj

    def _occlusion(self, mesh, occluders, rays=14, reach=0.16):
        verts, polys = list(self.verts), [tuple(f) for f in self.faces]
        for part in occluders:
            start = len(verts)
            verts += part.verts
            polys += [tuple(start + i for i in f) for f in part.faces]
        tree = BVHTree.FromPolygons(verts, polys)
        rng = random.Random(1)
        dirs = []
        while len(dirs) < rays:
            d = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))
            if 0.1 < d.length < 1:
                dirs.append(d.normalized())
        light = np.ones(len(self.verts))
        for i, v in enumerate(mesh.vertices):
            n = v.normal
            start = v.co + n * 0.003
            hidden = 0.0
            for d in dirs:
                ray = d if d.dot(n) > 0 else -d
                hit = tree.ray_cast(start, ray, reach)
                if hit[0] is not None:
                    hidden += 1.0 - 0.6 * hit[3] / reach
            light[i] = max(1.0 - hidden / rays * 0.85, 0.16)
        return light
