"""The playable characters of Crownfall that came as finished bodies: Lutador, Ninja and Ceifador.
They were made with the arms open. The skin stays as it came: motion.STRAIGHT brings the arms down inside each clip,
so the angles are the ones of the first hero. Joints were read with every body at 2 m, right side."""
import math

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

import casting
import library
import monsters
import motion

STILL = (0, 0, 0)
# length of the leg of the first hero, for whom the steps were made
LEG = 0.887
# where the arms of the first hero hang
ARM_DOWN, FORE_DOWN = (0.14, 0.0, -1.0), (0.14, 0.05, -1.0)

# fingers: where they begin and end. Everything else as in monsters.BODIES
BODIES = {
    "fighter": {
        "pale": 0.62, "height": 1.94, "faces": 47000, "bright": 1.15, "sole": (-0.11, 0.20),
        "joints": {"shoulder": (0.265, -0.03, 1.55), "elbow": (0.385, -0.03, 1.325), "wrist": (0.535, 0.045, 1.09), "knuckle": (0.575, 0.08, 0.972), "tip": (0.58, 0.085, 0.868),
                   "hips": (0, 0.0, 1.10), "spine": (0, -0.01, 1.22), "head": (0, 0.01, 1.66), "crown": (0, 0.05, 1.94),
                   "hip": (0.13, 0.0, 1.03), "knee": (0.19, 0.02, 0.57), "ankle": (0.21, -0.03, 0.14), "toe": (0.22, 0.20, 0.04)},
        "skirt": ((0, 45, 90, 135, 180, 225, 270, 315), 1.08, 0.84, 0.58, (0.23, 0.18, -0.16), (0.32, 0.23, -0.23)),
    },
    "ninja": {
        "height": 1.84, "faces": 47000, "bright": 1.2, "sole": (-0.08, 0.17),
        "joints": {"shoulder": (0.175, -0.03, 1.555), "elbow": (0.305, -0.03, 1.34), "wrist": (0.455, 0.015, 1.10), "knuckle": (0.487, 0.03, 1.034), "tip": (0.505, 0.035, 0.943),
                   "hips": (0, -0.01, 1.12), "spine": (0, -0.01, 1.24), "head": (0, -0.02, 1.68), "crown": (0, 0.0, 1.94),
                   "hip": (0.105, -0.01, 1.05), "knee": (0.185, 0.015, 0.62), "ankle": (0.20, -0.03, 0.15), "toe": (0.21, 0.17, 0.04)},
        "skirt": ((55, 125, 235, 305), 1.14, 1.00, 0.87, (0.18, 0.10, -0.12), (0.25, 0.13, -0.14)),
        "hair": ((0, -0.13, 1.90), (0, -0.165, 1.66), (0, -0.18, 1.42), (0, -0.19, 1.18), (0, -0.19, 0.96)),
    },
    # came with the arms half open and the palms to the front: "palms" turns the forearms in the skin before the fists close.
    # Bare on one side, taken by the scythe on the other. The cloth hangs at the sides and behind
    "reaper": {
        "source": "reaper_v2", "turn": 90, "spread": 26, "palms": 84, "curl": 0.8, "height": 1.94, "faces": 56000, "bright": 1.8, "sole": (-0.095, 0.17),
        "joints": {"shoulder": (0.215, -0.025, 1.585), "elbow": (0.440, -0.030, 1.447), "wrist": (0.685, 0.035, 1.368), "knuckle": (0.775, 0.080, 1.318), "tip": (0.845, 0.110, 1.285),
                   "hips": (0, 0.02, 1.08), "spine": (0, 0.02, 1.22), "head": (0, 0.0, 1.67), "crown": (0, 0.02, 1.98),
                   "hip": (0.11, 0.01, 1.02), "knee": (0.150, -0.01, 0.55), "ankle": (0.158, -0.045, 0.14), "toe": (0.195, 0.16, 0.04)},
        "skirt": ((62, 92, 122, 152, 208, 238, 268, 298), 1.12, 0.82, 0.54, (0.19, 0.15, -0.10), (0.28, 0.15, -0.14)),
        "hair": ((0, -0.12, 1.80), (0, -0.155, 1.64), (0, -0.165, 1.49), (0, -0.165, 1.35)),
    },
    "necromancer": {
        "height": 1.96, "faces": 47000, "bright": 1.45, "sole": (-0.05, 0.19), "open": True, "apart": ((1.13, 0.285), (0.905, 1.0)),
        "joints": {"shoulder": (0.215, 0.02, 1.60), "elbow": (0.285, 0.02, 1.35), "wrist": (0.352, 0.11, 1.125), "knuckle": (0.372, 0.14, 1.035), "tip": (0.338, 0.16, 0.925),
                   "hips": (0, 0.06, 1.10), "spine": (0, 0.055, 1.22), "head": (0, 0.06, 1.70), "crown": (0, 0.08, 1.96),
                   "hip": (0.12, 0.07, 1.03), "knee": (0.15, 0.075, 0.62), "ankle": (0.195, 0.03, 0.16), "toe": (0.235, 0.22, 0.04)},
        "skirt": ((35, 70, 110, 145, 180, 215, 250, 290, 325), 1.08, 0.68, 0.18, (0.21, 0.20, -0.07), (0.38, 0.25, -0.24)),
    },
    # came in a relaxed A with the fists already closed. The coat is open in front and cut behind up to the hips
    "algoz": {
        "source": "algoz_v2", "fists": False, "height": 1.98, "faces": 52000, "bright": 1.25, "sole": (-0.03, 0.20), "apart": ((1.20, 0.30),),
        "joints": {"shoulder": (0.225, 0.02, 1.57), "elbow": (0.305, 0.02, 1.385), "wrist": (0.395, 0.07, 1.145), "knuckle": (0.400, 0.095, 1.055), "tip": (0.395, 0.10, 0.980),
                   "hips": (0, 0.05, 1.12), "spine": (0, 0.05, 1.24), "head": (0, 0.05, 1.71), "crown": (0, 0.06, 2.0),
                   "hip": (0.10, 0.05, 1.05), "knee": (0.115, 0.055, 0.63), "ankle": (0.170, 0.02, 0.17), "toe": (0.20, 0.23, 0.04)},
        "skirt": ((28, 62, 95, 130, 160, 200, 230, 265, 298, 332), 1.18, 0.78, 0.34, (0.17, 0.21, -0.06), (0.38, 0.22, -0.24)),
    },
    # came in an A with the hands open and the palms to the front. The skirt is open in front below the middle of the thighs
    "bellringer": {
        "source": "bellringer_v1", "turn": 90, "grasp": True, "palms": 82, "curl": 1.2, "height": 1.80, "faces": 50000, "bright": 0.62, "sole": (-0.07, 0.16), "apart": ((1.20, 0.255), (0.80, 0.42)),
        "joints": {"shoulder": (0.175, -0.02, 1.56), "elbow": (0.285, -0.02, 1.355), "wrist": (0.38, 0.0, 1.177), "knuckle": (0.433, 0.015, 1.06), "tip": (0.433, 0.02, 0.96),
                   "hips": (0, 0.04, 1.10), "spine": (0, 0.04, 1.24), "head": (0, 0.05, 1.72), "crown": (0, 0.03, 2.0),
                   "hip": (0.11, 0.03, 1.03), "knee": (0.12, -0.02, 0.56), "ankle": (0.165, -0.05, 0.13), "toe": (0.18, 0.13, 0.04)},
        "skirt": ((28, 62, 95, 130, 160, 200, 230, 265, 298, 332), 1.18, 0.78, 0.33, (0.15, 0.18, -0.09), (0.31, 0.21, -0.23)),
        "hair": ((0, -0.115, 1.76), (0, -0.148, 1.67), (0, -0.172, 1.59)),
    },
}


def soften(ob, keep):
    """The skin loses part of its orange, which the fires of the game make stronger. Reds and greys stay."""
    source = next(n for n in ob.material_slots[0].material.node_tree.nodes if n.type == "TEX_IMAGE" and "olor" in n.image.name)
    image = source.image
    p = np.empty(len(image.pixels), np.float32)
    image.pixels.foreach_get(p)
    p = p.reshape(-1, 4)
    r, g, b = p[:, 0], p[:, 1], p[:, 2]
    share = motion_smooth(0.18, 0.30, r) * motion_smooth(0.30, 0.42, g / np.maximum(r, 1e-4)) * motion_smooth(0.02, 0.10, r - b)
    grey = (0.35 * r + 0.55 * g + 0.10 * b)[:, None]
    p[:, :3] += (grey + (p[:, :3] - grey) * keep - p[:, :3]) * share[:, None]
    image.pixels.foreach_set(p.ravel())
    image.pack()


def fists(ob, knuckle, tip, sides):
    """Closes the fingers in the skin, before the bones: three bends, one at each joint of the fingers."""
    count = len(ob.data.vertices)
    p = np.empty(count * 3)
    ob.data.vertices.foreach_get("co", p)
    p = p.reshape(-1, 3)
    long = knuckle.z - tip.z
    for sign in sides:
        near = np.abs(p[:, 0] * sign - (knuckle.x + tip.x) / 2) < 0.05
        near &= (np.abs(p[:, 1] - knuckle.y) < 0.12) & (p[:, 2] < knuckle.z + 0.03) & (p[:, 2] > tip.z - 0.03)
        depth = knuckle.z - p[:, 2]
        q = p.copy()
        for at, degrees in ((0.72, 62), (0.38, 95), (0.0, 78)):
            hinge = np.array(((knuckle.x + (tip.x - knuckle.x) * at - 0.008) * sign, 0, knuckle.z - long * at))
            bend = motion_smooth(at * long - 0.008, at * long + 0.012, depth) * near
            r = np.array(Matrix.Rotation(math.radians(degrees * sign), 3, "Y"))
            q = q * (1 - bend[:, None]) + ((q - hinge) @ r.T + hinge) * bend[:, None]
        p = q
    ob.data.vertices.foreach_set("co", p.ravel())
    ob.data.update()


def points_of(ob):
    p = np.empty(len(ob.data.vertices) * 3)
    ob.data.vertices.foreach_get("co", p)
    return p.reshape(-1, 3)


def clench(ob, wrist, knuckle, long, curl=1.0):
    """fists() for a hand that is level with the ground, with the palm down: the fingers close and the thumb goes over them."""
    p = points_of(ob)
    for sign in (1, -1):
        flip = np.array((sign, 1, 1))
        way = np.array(knuckle - wrist)
        way /= np.linalg.norm(way)
        side = np.cross((0, 0, 1), way)
        side /= np.linalg.norm(side)
        # x: back of the hand, y: to the thumb, z: against the fingers
        frame = np.array((np.cross(way, side), side, -way))
        q = (p * flip - np.array(knuckle)) @ frame.T
        hand = np.linalg.norm(q, axis=1) < long * 1.9
        thumb = hand & (q[:, 1] > 0.045) & (q[:, 2] > -long * 0.45)
        fingers = hand & ~thumb
        depth = -q[:, 2]
        for at, degrees in ((0.70, 40), (0.36, 78), (0.0, 74)):
            hinge = np.array((-0.012, 0, -long * at))
            bend = motion_smooth(at * long - 0.008, at * long + 0.012, depth) * fingers
            turn = np.array(Matrix.Rotation(math.radians(degrees * curl), 3, "Y"))
            q = q * (1 - bend[:, None]) + ((q - hinge) @ turn.T + hinge) * bend[:, None]
        root = np.array((-0.01, 0.045, 0.055))
        share = motion_smooth(0.040, 0.075, q[:, 1]) * thumb
        turn = np.array(Matrix.Rotation(math.radians(38), 3, "Z") @ Matrix.Rotation(math.radians(24), 3, "Y"))
        q = q * (1 - share[:, None]) + ((q - root) @ turn.T + root) * share[:, None]
        p = np.where(hand[:, None], (q @ frame + np.array(knuckle)) * flip, p)
    ob.data.vertices.foreach_set("co", p.ravel())
    ob.data.update()


def pronate(ob, j, k, degrees, hanging=False):
    """Turns the palms from the front to the ground, as a forearm does it: nothing at the elbow and everything at the wrist."""
    p = points_of(ob)
    q = p * 1.0
    a, b = np.array(j["elbow"]), np.array(j["wrist"])
    way = (b - a) / np.linalg.norm(b - a)
    for sign in (1, -1):
        own = p * np.array((sign, 1, 1)) - a
        along = own @ way / np.linalg.norm(b - a)
        arm = (own[:, 0] + a[0] > 0.30 * k) & (p[:, 2] > 1.18 * k)
        if hanging:
            # the cloth of the hips is close: only what is around the line of the forearm
            arm = (np.linalg.norm(own - way * (own @ way)[:, None], axis=1) < 0.13 * k) & (along > -0.35) & (own[:, 0] + a[0] > 0.24 * k)
        angle = -np.radians(degrees) * motion_smooth(-0.35, 0.95, along) * arm
        c, s = np.cos(angle)[:, None], np.sin(angle)[:, None]
        turned = own * c + np.cross(way, own) * s + way * (own @ way)[:, None] * (1 - c)
        q = np.where(arm[:, None], (turned + a) * np.array((sign, 1, 1)), q)
    ob.data.vertices.foreach_set("co", q.ravel())
    ob.data.update()
    turn = Matrix.Rotation(-math.radians(degrees), 3, Vector(way))
    for name in ("knuckle", "tip"):
        j[name] = j["wrist"] + turn @ (j[name] - j["wrist"])


def lower(ob, j, k, degrees):
    """Brings level arms down as a hose that bends, not as two sticks, so the plates of the shoulder keep their volume. Changes the joints too."""
    pivot = np.array(j["shoulder"])
    p = points_of(ob)
    away = np.abs(p[:, 0]) / k
    high = p[:, 2] / k
    share = motion_smooth(0.16, 0.37, away) * np.maximum(motion_smooth(0.25, 0.31, away), motion_smooth(1.38, 1.48, high)) * ((high > 1.25) | (away > 0.55))
    a = np.radians(degrees) * share
    x, z = np.abs(p[:, 0]) - pivot[0], p[:, 2] - pivot[2]
    p[:, 0] = np.where(share > 0, (x * np.cos(a) + z * np.sin(a) + pivot[0]) * np.sign(p[:, 0]), p[:, 0])
    p[:, 2] = np.where(share > 0, z * np.cos(a) - x * np.sin(a) + pivot[2], p[:, 2])
    ob.data.vertices.foreach_set("co", p.ravel())
    ob.data.update()
    turn = Matrix.Rotation(math.radians(degrees), 3, "Y")
    for name in ("elbow", "wrist", "knuckle", "tip"):
        j[name] = j["shoulder"] + turn @ (j[name] - j["shoulder"])


def stiff(ob, k):
    """The skull on the right shoulder is one bone: every point of it follows the chest and the arm in the same share."""
    image = next(n for n in ob.material_slots[0].material.node_tree.nodes if n.type == "TEX_IMAGE" and "olor" in n.image.name).image
    size = image.size[0]
    p = np.empty(len(image.pixels), np.float32)
    image.pixels.foreach_get(p)
    p = p.reshape(size, size, 4)
    uv = ob.data.uv_layers.active.data
    near = set()
    for face in ob.data.polygons:
        c = face.center / k
        if c.x < 0.13 or c.z < 1.40:
            continue
        # the bone is pale; its dark holes are inside this box
        u, v = np.mean([uv[i].uv for i in face.loop_indices], axis=0)
        pale = p[int(v * size) % size, int(u * size) % size, :3].min() > 0.30
        if pale or (c.x > 0.20 and c.z > 1.56) or c.z > 1.72 and c.x > 0.2:
            near.update(face.vertices)
    for index in near:
        for g in list(ob.data.vertices[index].groups):
            ob.vertex_groups[g.group].remove([index])
        ob.vertex_groups["spine"].add([index], 0.62, "REPLACE")
        ob.vertex_groups["arm_r"].add([index], 0.38, "REPLACE")
    print("INFO skull: %d points" % len(near))


def ghostly(ob, k):
    """Eyes, cracks of the face and the crystal of the chest have a green light of their own. The bottles do not."""
    plain = ob.material_slots[0].material
    lit = plain.copy()
    lit.name = "Spirit"
    ob.data.materials.append(lit)
    for face in ob.data.polygons:
        if face.center.z > 1.30 * k and abs(face.center.x) < 0.16 * k:
            face.material_index = 1
    tree = lit.node_tree
    source = next(n for n in tree.nodes if n.type == "TEX_IMAGE" and "olor" in n.image.name)
    import generated_model
    p = generated_model.read(source.image)
    while p.shape[0] > 1024:
        p = (p[::2, ::2] + p[1::2, ::2] + p[::2, 1::2] + p[1::2, 1::2]) / 4
    r, g, b = p[:, :, 0], p[:, :, 1], p[:, :, 2]
    hot = motion_smooth(0.20, 0.50, g) * motion_smooth(0.12, 0.30, g - np.maximum(r, b))
    light = np.ones_like(p)
    light[:, :, 0], light[:, :, 1], light[:, :, 2] = 0.10 * hot * g, hot * g, 0.42 * hot * g
    image = bpy.data.images.new("necromancer_emission", p.shape[1], p.shape[0])
    image.pixels.foreach_set(light.astype(np.float32).ravel())
    image.pack()
    node = tree.nodes.new("ShaderNodeTexImage")
    node.image = image
    shader = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")
    tree.links.new(node.outputs["Color"], shader.inputs["Emission Color"])
    shader.inputs["Emission Strength"].default_value = 2.2


def possessed(ob, k):
    """The cracks between the plates of the taken arm burn in the violet of the scythe. The tips of the hair do not."""
    plain = ob.material_slots[0].material
    lit = plain.copy()
    lit.name = "Taken"
    ob.data.materials.append(lit)
    for face in ob.data.polygons:
        x, y, z = face.center / k
        if x > 0.10 and z > 1.18 and (x > 0.17 or z < 1.50) and y > -0.12 or (z > 1.62 and y > 0.05 and abs(x) < 0.09):
            face.material_index = 1
    tree = lit.node_tree
    source = next(n for n in tree.nodes if n.type == "TEX_IMAGE" and "olor" in n.image.name)
    import generated_model
    p = generated_model.read(source.image)
    while p.shape[0] > 1024:
        p = (p[::2, ::2] + p[1::2, ::2] + p[::2, 1::2] + p[1::2, 1::2]) / 4
    r, g, b = p[:, :, 0], p[:, :, 1], p[:, :, 2]
    violet = motion_smooth(0.05, 0.16, np.minimum(r, b) - g)
    crimson = motion_smooth(0.22, 0.40, r - g) * motion_smooth(0.45, 0.25, g / np.maximum(r, 1e-4))
    hot = np.maximum(violet, crimson)
    print("INFO taken: %.3f lit" % (hot > 0.5).mean())
    light = np.ones_like(p)
    light[:, :, 0], light[:, :, 1], light[:, :, 2] = 0.75 * hot, 0.10 * hot, (0.35 + 0.65 * violet) * hot
    image = bpy.data.images.new("reaper_emission", p.shape[1], p.shape[0])
    image.pixels.foreach_set(light.astype(np.float32).ravel())
    image.pack()
    node = tree.nodes.new("ShaderNodeTexImage")
    node.image = image
    shader = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")
    tree.links.new(node.outputs["Color"], shader.inputs["Emission Color"])
    shader.inputs["Emission Strength"].default_value = 3.0


# The mane of the Ceifador seen from behind: height, and from where to where it goes from the left to the right of the picture.
MANE = ((1.330, 0.005, 0.030), (1.350, -0.070, 0.065), (1.400, -0.112, 0.090), (1.450, -0.122, 0.108), (1.530, -0.120, 0.130), (1.630, -0.116, 0.128), (1.720, -0.104, 0.108), (1.800, -0.092, 0.092))


def loosen(ob, hair):
    """The generated body has the hair and the back in one skin, so the back stretched when the hair flew. Here the mane becomes a sheet apart, with
    two sides, that only follows the head and the bones of the hair; the skin under it is closed with a new back; nothing else feels the hair."""
    source = next(n for n in ob.material_slots[0].material.node_tree.nodes if n.type == "TEX_IMAGE" and "olor" in n.image.name).image
    size = source.size[0]
    pixels = np.empty(len(source.pixels), np.float32)
    source.pixels.foreach_get(pixels)
    pixels = pixels.reshape(size, size, 4)[:, :, :3]
    highs, lefts, rights = (np.array(line) for line in zip(*MANE))
    me = bmesh.new()
    me.from_mesh(ob.data)
    uv = me.loops.layers.uv.active
    weight = me.verts.layers.deform.active
    groups = {g.name: g.index for g in ob.vertex_groups}
    strands = [groups[n] for n in sorted(groups) if n.startswith("hair_")]

    def texel(face):
        u, v = sum((loop[uv].uv for loop in face.loops), Vector((0, 0))) / len(face.loops)
        return (u, v), pixels[int(v * size) % size, int(u * size) % size]
    mane = set()
    skin, steel = [], []
    for face in me.faces:
        x, y, z = face.calc_center_median()
        if y > -0.02:
            continue
        spot, tone = texel(face)
        pale = tone.max() > 0.30 and tone[0] > tone[2] * 1.12
        if highs[0] < z < highs[-1] and np.interp(z, highs, lefts) < x < np.interp(z, highs, rights) and not pale:
            mane.add(face)
        elif pale and 1.20 < z < 1.45 and -0.16 < x < -0.06:
            skin.append((spot, tone))
        elif not pale and 1.15 < z < 1.32 and 0.04 < x < 0.15:
            steel.append((spot, tone))
    # one body of hair: the holes inside it are filled and the crumbs around it are left on the back
    for turn in range(3):
        for face in [f for f in me.faces if f not in mane]:
            near = [n for e in face.edges for n in e.link_faces if n is not face]
            if near and sum(n in mane for n in near) * 2 > len(near):
                mane.add(face)
        mane = {f for f in mane if sum(n in mane for e in f.edges for n in e.link_faces if n is not f) >= 2}
    left, best = set(mane), set()
    while left:
        stack, part = [left.pop()], set()
        part.add(stack[0])
        while stack:
            for near in (n for e in stack.pop().edges for n in e.link_faces if n in left):
                left.discard(near)
                part.add(near)
                stack.append(near)
        best = part if len(part) > len(best) else best
    mane = best
    middle = lambda found: sorted(found, key=lambda one: float(one[1].sum()))[len(found) // 2][0]
    colors = {"skin": middle(skin), "steel": middle(steel), "hair": texel(max(mane, key=lambda f: f.calc_center_median().z))[0]}
    # the sheet: a copy of these faces, and one more turned inside
    joints = [h.z for h in hair]

    def follow(vert):
        """Only by the height: from the head to the first bone, and then from bone to bone."""
        z = vert.co.z
        vert[weight].clear()
        root = float(motion_smooth(joints[0] - 0.02, joints[0] - 0.13, z))
        shares = np.zeros(len(strands))
        for i in range(len(strands)):
            enters = 1.0 if i == 0 else float(motion_smooth(joints[i] + 0.05, joints[i] - 0.05, z))
            leaves = 0.0 if i == len(strands) - 1 else float(motion_smooth(joints[i + 1] + 0.05, joints[i + 1] - 0.05, z))
            shares[i] = max(enters - leaves, 0.0)
        shares /= shares.sum()
        vert[weight][groups["head"]] = 1.0 - root
        for index, share in zip(strands, shares):
            if share * root > 0.001:
                vert[weight][index] = share * root
    # the skin around the tips has their shadow and their roots, so it is made again too
    bare = set(mane)
    for face in me.faces:
        x, y, z = face.calc_center_median()
        if y < -0.02 and 1.30 < z < 1.50 and -0.135 < x < 0.035:
            bare.add(face)
    ring = {v for f in bare for v in f.verts if any(n not in bare for n in v.link_faces)}
    core = {v for f in bare for v in f.verts} - ring
    sheets = []
    for inside in (False, True):
        made = bmesh.ops.duplicate(me, geom=list(mane))["geom"]
        faces = [g for g in made if isinstance(g, bmesh.types.BMFace)]
        verts = [g for g in made if isinstance(g, bmesh.types.BMVert)]
        sheets.append((faces, verts, inside))
    for faces, verts, inside in sheets:
        for v in verts:
            follow(v)
        if inside:
            normals = {v: v.normal.copy() for v in verts}
            for v in verts:
                v.co -= normals[v] * 0.010
            bmesh.ops.reverse_faces(me, faces=faces)
    # the new back: a skin stretched from edge to edge, a little hollow at the neck
    order = list(core)
    near = {v: [e.other_vert(v) for e in v.link_edges] for v in order}
    ends = np.array([v.co[:] for v in ring])
    for v in order:
        far = np.linalg.norm(ends[:, [0, 2]] - np.array((v.co.x, v.co.z)), axis=1)
        pull = 1.0 / (far + 0.004) ** 2
        v.co.y = float((ends[:, 1] * pull).sum() / pull.sum())
    places = {v: i for i, v in enumerate(order + list(ring))}
    count = len(order)
    points = np.array([v.co[:] for v in places])
    pulls = np.zeros((len(places), len(groups)))
    for v, i in places.items():
        for index, share in v[weight].items():
            if index not in strands:
                pulls[i, index] = share
        if pulls[i].sum() < 0.05:
            pulls[i, groups["head" if v.co.z > 1.66 else "spine"]] = 1.0
        pulls[i] /= pulls[i].sum()
    links = np.array([(places[v], places[n]) for v in order for n in near[v] if n in places])
    share = 1.0 / np.bincount(links[:, 0], minlength=count)[:, None]
    state = np.concatenate((points, pulls), axis=1)
    for turn in range(500):
        total = np.zeros((count, state.shape[1]))
        np.add.at(total, links[:, 0], state[links[:, 1]])
        state[:count] = total * share
    for v, i in places.items():
        if i < count:
            v.co = state[i, :3]
    for v in order:
        v.co.y += 0.035 * float(motion_smooth(1.52, 1.62, v.co.z) * motion_smooth(1.80, 1.70, v.co.z)) * max(0.0, 1.0 - (v.co.x / 0.10) ** 2)
    # nothing but the sheet feels the bones of the hair, and the new back takes the weights of its edge
    loose = {v for faces, verts, inside in sheets for v in verts}
    for v in me.verts:
        if v in loose:
            continue
        own = v[weight]
        for index in strands:
            if index in own:
                del own[index]
        total = sum(own.values())
        if total < 0.05:
            own.clear()
            own[groups["head" if v.co.z > 1.66 else "spine"]] = 1.0
        else:
            for index in list(own.keys()):
                own[index] /= total
    for v, i in places.items():
        if i < count:
            v[weight].clear()
            best_four = np.argsort(state[i, 3:])[-4:]
            for index in best_four:
                if state[i, 3 + index] > 0.005:
                    v[weight][int(index)] = float(state[i, 3 + index] / state[i, 3:][best_four].sum())
    # each new face takes the paint of the nearest good skin or steel, so that no border is seen
    samples = {"skin": [], "steel": []}
    for face in me.faces:
        x, y, z = face.calc_center_median()
        if y > -0.02 or face in bare or not 1.15 < z < 1.62 or abs(x) > 0.24 or any(v in loose for v in face.verts):
            continue
        spot, tone = texel(face)
        kind = "skin" if tone.max() > 0.30 and tone[0] > tone[2] * 1.12 else "steel" if x > 0.03 and tone.max() < 0.25 else ""
        if kind:
            samples[kind].append(((x, z), spot, float(tone.sum())))
    for kind, found in samples.items():
        usual = np.median([one[2] for one in found])
        samples[kind] = [one for one in found if kind == "steel" or usual * 0.9 < one[2] < usual * 1.15]
    spots = {kind: np.array([one[0] for one in found]) for kind, found in samples.items()}
    for face in bare:
        x, y, z = face.calc_center_median()
        if z > 1.67:
            spot = colors["hair"]
        else:
            kind = "skin" if x < np.interp(z, (1.30, 1.42, 1.55, 1.66), (0.0, 0.02, 0.05, 0.07)) else "steel"
            spot = samples[kind][int(np.argmin(np.linalg.norm(spots[kind] - (x, z), axis=1)))][1]
        for loop in face.loops:
            loop[uv].uv = spot
        face.smooth = True
    print("INFO mane: %d faces, %d on the edge" % (len(mane), len(ring)))
    me.normal_update()
    me.to_mesh(ob.data)
    me.free()


def veiled(ob, k):
    """The veil is one solid piece with the neck and falls over the cape. Its back follows the head and then the bones of the hair, and the skin
    that joins it to the cape stays hidden under the hem. Nothing else feels these bones."""
    names = [g.name for g in ob.vertex_groups]
    p = points_of(ob) / k
    w = np.zeros((len(p), len(names)))
    for v in ob.data.vertices:
        for g in v.groups:
            w[v.index, g.group] = g.weight
    x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    head, first, second, spine = (names.index(n) for n in ("head", "hair_0", "hair_1", "spine"))
    w[:, [first, second]] = 0
    total = w.sum(1)
    w[total < 0.05, spine] = 1.0
    w /= w.sum(1, keepdims=True)
    # the skull and what is tied to it are stiff
    top = motion_smooth(1.70, 1.76, z)[:, None]
    skull = np.zeros_like(w)
    skull[:, head] = 1.0
    w = w * (1 - top) + skull * top
    # how far behind a point has to be to belong to the veil: near the hem the cape is right under it
    edge = np.interp(z, (1.60, 1.63, 1.66, 1.70, 1.76), (-0.112, -0.108, -0.085, -0.050, -0.040))
    mine = motion_smooth(edge, edge - 0.016, y) * motion_smooth(0.150, 0.105, x) * (z > 1.570) * (z < 1.80)
    root = motion_smooth(1.76, 1.68, z)
    low = motion_smooth(1.69, 1.62, z)
    cloth = np.zeros_like(w)
    cloth[:, head], cloth[:, first], cloth[:, second] = 1 - root, root * (1 - low), root * low
    w = w * (1 - mine[:, None]) + cloth * mine[:, None]
    keep = np.sort(w, axis=1)[:, -4][:, None]
    w = np.where((w >= keep) & (w > 0.004), w, 0)
    w /= w.sum(1, keepdims=True)
    for group in ob.vertex_groups:
        group.remove(range(len(p)))
        for i in np.nonzero(w[:, group.index])[0]:
            group.add([int(i)], float(w[i, group.index]), "REPLACE")
    print("INFO veil: %d points" % (mine > 0.5).sum())


def motion_smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def build(mm, name):
    data = BODIES[name]
    k = data["height"] / 2.0
    mm.reset()
    kit = mm.forge()
    body = kit["load"](data.get("source", name + "_v1"), data.get("turn", 180), data["height"], data["faces"], 2048, data["bright"], "spread" in data or "grasp" in data)
    body.name = body.data.name = "Body"
    if "pale" in data:
        soften(body, data["pale"])
    j = {key: Vector(at) * k for key, at in data["joints"].items()}
    if "palms" in data:
        pronate(body, j, k, data["palms"], "grasp" in data)
    if "spread" in data or "grasp" in data:
        clench(body, j["wrist"], j["knuckle"], (j["tip"] - j["knuckle"]).length, data.get("curl", 1.0))
        j["tip"] = j["knuckle"].lerp(j["tip"], 0.45)
    if "spread" in data:
        lower(body, j, k, data["spread"])
    bones = {"hips": (j["hips"], j["spine"]), "spine": (j["spine"], j["head"]), "head": (j["head"], j["crown"])}
    joints = {"hips": j["hips"], "spine": j["spine"], "head": j["head"]}
    motion.STRAIGHT.clear()
    for s, sign in (("r", 1), ("l", -1)):
        m = {key: Vector((v.x * sign, v.y, v.z)) for key, v in j.items()}
        for bone, start, end in (("arm", "shoulder", "elbow"), ("fore", "elbow", "wrist"), ("hand", "wrist", "tip"), ("leg", "hip", "knee"), ("shin", "knee", "ankle"), ("foot", "ankle", "toe")):
            bones[bone + "_" + s] = (m[start], m[end])
            joints[bone + "_" + s] = m[start]
        down = Vector((ARM_DOWN[0] * sign, *ARM_DOWN[1:]))
        ahead = Vector((FORE_DOWN[0] * sign, *FORE_DOWN[1:]))
        turn = (m["elbow"] - m["shoulder"]).rotation_difference(down)
        motion.STRAIGHT["arm_" + s] = turn.to_matrix()
        turn = (turn @ (m["wrist"] - m["elbow"])).rotation_difference(ahead) @ turn
        motion.STRAIGHT["fore_" + s] = turn.to_matrix()
        turn = (turn @ (m["knuckle"] - m["wrist"])).rotation_difference(ahead) @ turn
        motion.STRAIGHT["hand_" + s] = turn.to_matrix()
    # the weapon keeps the way of the world while the hand comes down
    motion.STRAIGHT["grip_r"] = motion.STRAIGHT["grip_l"] = motion.IDENTITY
    grip = j["knuckle"] + Vector((-0.032, 0, -0.012))
    extra = [("grip_l", "hand_l", Vector((-grip.x, grip.y, grip.z)))]
    joints["grip_r"] = grip
    chains, (cloth, more) = monsters.skirt(data["skirt"], Vector((0, 0, 0)), k)
    bones.update(cloth)
    extra += more
    hair = [Vector(at) * k for at in data.get("hair", ())]
    for i in range(len(hair) - 1):
        bones["hair_%d" % i] = (hair[i], hair[i + 1])
        extra.append(("hair_%d" % i, "hair_%d" % (i - 1) if i else "head", hair[i]))
    monsters.heat(body, bones, [(z * k, x * k) for z, x in data.get("apart", ())])
    if name == "necromancer":
        stiff(body, k)
        ghostly(body, k)
    if name == "bellringer":
        veiled(body, k)
    if name == "reaper":
        loosen(body, hair)
        possessed(body, k)
    if "spread" not in data and "grasp" not in data and data.get("fists", True):
        fists(body, j["knuckle"], j["tip"], (1,) if data.get("open") else (1, -1))
    arm = mm.rig(body, joints=joints, cape={}, extra=extra)
    leg = (j["hip"] - j["knee"]).length + (j["knee"] - j["ankle"]).length
    motion.HEEL, motion.BALL = data["sole"][0] * k, data["sole"][1] * k
    mover = monsters.Beast(arm)
    mover.chains, mover.size = chains, leg / LEG
    mover.natural = True
    print("INFO %s: %.3f of the leg of the hero" % (name, mover.size))
    return mover, arm, body


def aimed(yaw, lift, roll):
    """Arm lifted and turned to the left by yaw, after rolling around itself: positive turns the fold of the elbow to the left."""
    turn = motion.rot(0, 0, yaw) @ motion.rot(lift) @ motion.rot(0, 0, roll)
    return tuple(math.degrees(a) for a in turn.to_euler())


def steps(mover, guard, loose, ready, relaxed, armed, armed_run):
    """Standing, walking, running and stopping, in the two stances. armed and armed_run: the arms of the combat stance along the step."""
    monsters.stand(mover, "relax", 360, 2, relaxed, loose, 1.3, 0.8)
    monsters.stand(mover, "idle", 120, 2, ready, guard, 2.0, 0.3)
    swing = lambda t: {**motion.walk_arms(t, "r"), **motion.walk_arms(t, "l")}
    pump = lambda t: {**motion.run_arms(t, "r"), **motion.run_arms(t, "l")}
    monsters.travel(mover, motion.WALK_FRAMES, motion.WALK_SPEED, motion.WALK, armed or swing, "walk")
    monsters.travel(mover, motion.WALK_FRAMES, motion.WALK_SPEED, motion.WALK, swing, "walk_relax")
    monsters.travel(mover, motion.RUN_FRAMES, motion.RUN_SPEED, motion.RUN, armed_run or pump, "run", 0.6)
    monsters.travel(mover, motion.RUN_FRAMES, motion.RUN_SPEED, motion.RUN, pump, "run_relax", 0.6)


# movements of the library: the frame where the stride starts and between which lengths it repeats; the first and the last frame of a stand
STRIDES = {"walk": (20, (60, 78)), "swagger": (76, (64, 80)), "run": (12, (34, 42)), "flee_01": (56, (36, 48))}
# The blade on the shoulder while he stands, with the handle in front of the breast (Mover.carried).
LAID = (0.300, -0.07, 1.785, 0.42, 206, 40, 112)
STANDS = {"standing_relax": (40, 1040), "idle": (30, 240), "wait": (10, 350), "look_around": (20, 920)}


def lively(mover, ready, relaxed, guard, walking=None, running=None, calm="standing_relax", alert="idle", walk="walk", stroll="walk", run="run", dash="run",
           breath=1.0, steady=0.0, base=-0.016, room=0.0):
    """Standing, walking and running from the library of Tripo, in the place of the ones made by hand. The arms that hold a weapon stay ours.
    walk and run: with the weapon in the hand; stroll and dash: with it on the back or at the belt. steady: how much of the turning of the trunk
    the weight of the weapon takes away. alert None: the guard stays as it was."""
    # an action with the name of one that exists would come with another name
    for name in ("relax", "walk", "walk_relax", "run", "run_relax") + (("idle",) if alert else ()):
        bpy.data.actions.remove(bpy.data.actions[name])
    takes = {name: library.fit(take, mover, room) for file in ("algoz", "classes") for name, take in library.read(file, BODIES["algoz"]["height"]).items()}
    k = mover.size

    def ground(stance):
        return {s: (x * k, y * k, turn, out) for s, (x, y, turn, out) in stance[4].items()}

    def around(stance):
        hips, sway, trunk, look, feet = stance
        turn = lambda *angles: motion.rot(*angles).to_quaternion()
        return library.Stance(turn(trunk[0] * 0.2, trunk[1], trunk[2]), turn(*trunk[3:]), turn(*look[:3]), {}, Vector((hips[0], hips[1], -hips[2])) * k, {})

    def held(share):
        """The guard breathes."""
        late, slow = motion.wave(share, 0.33, 2) * breath, motion.wave(share, 0.10) * breath
        found = {}
        for bone, value in guard.items():
            if bone.startswith("blade"):
                around_, far, high, yaw, pitch, roll = value
                found[bone] = (around_, far, high + 0.007 * late, yaw + 0.8 * slow, pitch + 1.2 * late, roll)
            else:
                found[bone] = (value[0] + (1.6 * late if bone.startswith("fore") else 0.0), *value[1:])
        return found
    stood = library.still(mover, "relax", takes[calm], *STANDS[calm], ground(relaxed), base=(0, 0, base))
    if alert:
        fight = library.still(mover, "idle", takes[alert], *STANDS[alert], ground(ready), 30, around=around(ready), led=held)
    for name, take, arms, still in (("walk", walk, walking, steady), ("walk_relax", stroll, None, 0.0)):
        library.stride(mover, (name,), takes[take], *STRIDES[take], 55, motion.WALK_SPEED, 0.38, sink=0.022, led=arms, steady=still if arms else 0.0)
    for name, take, arms, still in (("run", run, running, steady), ("run_relax", dash, None, 0.0)):
        library.stride(mover, (name,), takes[take], *STRIDES[take], 31, motion.RUN_SPEED, 0.6, sink=0.02, led=arms, steady=still if arms else 0.0)
    library.settle(mover, "draw", stood, 0, 9)
    library.settle(mover, "sheathe", stood, 15)
    library.settle(mover, "stop_relax", stood, 8)
    if alert:
        library.settle(mover, "draw", fight, 15)
        library.settle(mover, "sheathe", fight, 0, 8)
        library.settle(mover, "stop", fight, 13)
        return fight
    # the guard stays as it was made, and only the way to stand is told to the blows
    fight = library.still(mover, "fight", takes["wait"], *STANDS["wait"], ground(ready), 30, around=around(ready), led=held)
    bpy.data.actions.remove(bpy.data.actions["fight"])
    return fight


def change(mover, name, frames, before, after, keys, feet):
    k = mover.size

    def scaled(stance):
        hips, sway, trunk, look, ground = stance
        return tuple(v * k for v in hips), tuple(v * k for v in sway), trunk, look, {s: (x * k, y * k, turn, out) for s, (x, y, turn, out) in ground.items()}
    motion.change(mover, name, frames, scaled(before), scaled(after), keys, feet)


def dodge(mm, mover, arm, body, guard):
    """The roll of the first hero. The cloth is placed after it, frame by frame."""
    mm.LEG[:] = [mover.at["leg_r"].z, (mover.at["leg_r"] - mover.at["shin_r"]).length, (mover.at["shin_r"] - mover.at["foot_r"]).length, mover.at["foot_r"].z]
    mm.roll(arm, body, guard)
    scene = bpy.context.scene
    for frame in range(29):
        scene.frame_set(frame)
        turn = lambda name: arm.pose.bones[name].matrix.to_3x3() @ arm.data.bones[name].matrix_local.to_3x3().inverted()
        world = {name: turn(name) for name in ("leg_r", "leg_l", "shin_r", "shin_l")}
        for name, local in mover.dress({}, world, turn("hips")).items():
            rest = arm.data.bones[name].matrix_local.to_3x3()
            bone = arm.pose.bones[name]
            bone.rotation_quaternion = (rest.inverted() @ local @ rest).to_quaternion()
            bone.keyframe_insert("rotation_quaternion", frame=frame)
    for bone in arm.pose.bones:
        bone.rotation_quaternion = (1, 0, 0, 0)
        bone.location = (0, 0, 0)


FLAT = {"spine": STILL, "head": STILL}


def apart_hands(body, wrist, back):
    """The hands become a mesh of their own, that the game hides under the gloves. back: metres of the forearm that go with them."""
    import bmesh
    axis = Vector((abs(wrist[0].x), wrist[0].y, wrist[0].z)), Vector((abs(wrist[1].x), wrist[1].y, wrist[1].z))
    way = (axis[1] - axis[0]).normalized()
    before = set(bpy.data.objects)
    groups = {g.index for g in body.vertex_groups if g.name[:5] in ("hand_", "grip_", "fore_")}
    mesh = bmesh.new()
    mesh.from_mesh(body.data)
    held = mesh.verts.layers.deform.verify()
    beyond = {v.index for v in mesh.verts if sum(w for g, w in v[held].items() if g in groups) > 0.6
              and (Vector((abs(v.co.x), v.co.y, v.co.z)) - axis[0]).dot(way) > -back}
    for face in mesh.faces:
        face.select = all(v.index in beyond for v in face.verts)
    mesh.select_flush(True)
    mesh.to_mesh(body.data)
    mesh.free()
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.separate(type="SELECTED")
    bpy.ops.object.mode_set(mode="OBJECT")
    hands = next(o for o in bpy.data.objects if o not in before)
    hands.name = hands.data.name = "Hands"
    print("INFO hands: %d faces" % len(hands.data.polygons))


def fighter(mm):
    """Fights with the left side ahead: jab, straight, hook, thrust kick and the punch on the ground."""
    mover, arm, body = build(mm, "fighter")
    joints = {key: Vector(at) * BODIES["fighter"]["height"] / 2.0 for key, at in BODIES["fighter"]["joints"].items()}
    apart_hands(body, (joints["wrist"], joints["knuckle"]), 0.05)
    ready = ((0.0, 0.02, 0.130), (0.012, 0.012), (-14, 0, -14, -24, 0, -12), (2, 0, 2, 4), {"r": (0.285, -0.200, -34, 20), "l": (-0.270, 0.210, 10, 16)})
    relaxed = ((0.0, 0.0, 0.040), (0.008, 0.004), (0, 0, 0, -5, 0, 0), (-1, 0, 2, 9), {"r": (0.215, -0.050, -20, 12), "l": (-0.215, 0.040, 18, 12)})
    takes = {name: library.fit(take, mover) for name, take in library.read("boxing", BODIES["algoz"]["height"]).items()}
    # the guard of the library, opened and lowered: the fists in front of the chest, the elbows away from the ribs, the shoulders wide
    guard = library.arms_of(library.moment(takes["box_03"], 140))
    lower = lambda v, x, y, z: (v[0] + x, v[1] + y, v[2] + z)
    guard = {**guard, "arm_r": lower(guard["arm_r"], -4, -14, 0), "arm_l": lower(guard["arm_l"], -14, 14, 0), "fore_r": lower(guard["fore_r"], 20, 0, 0), "fore_l": lower(guard["fore_l"], 12, 0, 0)}
    loose = {"arm_r": (-4, -14, 8), "fore_r": (22, 0, 0), "hand_r": STILL, "arm_l": (-4, 14, -8), "fore_l": (22, 0, 0), "hand_l": STILL}

    def bob(t):
        late = motion.wave(t, 0.1, 2)
        return {n: (v[0] + (4 * late if n.startswith("arm") else 0.0), *v[1:]) for n, v in guard.items()}
    steps(mover, guard, loose, ready, relaxed, bob, None)
    raised = {"arm_r": (20, -34, 10), "fore_r": (90, 0, 0), "hand_r": STILL, "arm_l": (24, 34, -10), "fore_l": (90, 0, 0), "hand_l": STILL}
    change(mover, "draw", 22, relaxed, ready, {0: {**loose, **FLAT}, 10: {**raised, "spine": (6, 0, 0), "head": (2, 0, 0)}, 22: {**guard, **FLAT}}, {"r": (1, 11), "l": (9, 20)})
    change(mover, "sheathe", 26, ready, relaxed, {0: {**guard, **FLAT}, 26: {**loose, **FLAT}}, {"l": (2, 13), "r": (12, 24)})
    rest = motion.first(ready, guard, 2.0, 0.3)
    right, left = (0.285, -0.200, -34, 0, 20), (-0.270, 0.210, 10, 0, 16)
    motion.brake(mover, "stop", *braked(mover, ready, rest))
    motion.brake(mover, "stop_relax", *braked(mover, relaxed, motion.first(relaxed, loose, 1.3, 0.8)))
    act = monsters.act
    stand, ground, knees, arms = lively(mover, ready, relaxed, guard, bob, None, calm="standing_relax", steady=0.5)
    fight = library.with_arms(stand, arms), ground, knees, arms
    strike = lambda name, take, beats, spot, **more: library.strike(mover, name, takes[take], beats, None, fight, spot, bare=True, **more)
    # Jab: the left foot goes ahead and the shoulder follows the fist.
    first = strike("attack_1", "box_01", [(0, 13), (5, 20), (9, 27), (12, 34), (16, 37), (22, 44), (28, 56), (38, 66)], (35, 0.0, 0.12), advance=(0.4, 12), enter=4, leave=24, until=20)
    # Straight: the right side winds up and the hips throw it.
    second = strike("attack_2", "box_02", [(0, 114), (7, 121), (10, 126), (14, 134), (18, 138), (24, 141), (40, 150)], (135, 0.0, 0.10), advance=(0.4, 13), enter=4, leave=26, until=24, begin=first,
                    steps={"l": (2, 11), "r": (12, 21)}, coil=[(0, 0, 0), (7, -6, -10), (14, 6, 8), (22, 6, 8), (40, 0, 0)], weight=[(0, 0, 0), (7, 0.05, 2), (14, 0.09, 10), (22, 0.08, 8), (40, 0, 0)])
    # Hook: the elbow goes up beside the shoulder and the hips throw it across.
    third = strike("attack_3", "box_03", [(0, 22), (8, 30), (12, 35), (16, 41), (20, 46), (27, 52), (34, 64), (46, 76)], (41, 0.0, 0.12), advance=(0.4, 15), enter=5, leave=30, until=26, begin=second)
    # Side kick: he turns over the left foot and the right sole goes through.
    strike("attack_4", "front_kick_01", [(0, 18), (8, 28), (14, 38), (18, 46), (21, 54), (27, 56), (34, 47), (41, 36), (52, 26), (60, 22)], (55, 0.0, 0.05), turn=-90.0, advance=(0.4, 20), enter=6, leave=40, begin=third, gaze=0.2)
    # Abalo: he jumps with the two fists over the head and the whole body falls with them on the ground.
    sledge = library.fit(next(iter(library.read("sledge", BODIES["algoz"]["height"]).values())), mover)
    library.strike(mover, "spin", sledge, [(0, 252), (6, 262), (11, 271), (15, 280), (18, 290), (20, 298), (22, 306), (30, 311), (40, 319), (56, 326)], None, fight, (300, 0.0, 0.10),
                   bare=True, advance=(0.0, 1), enter=5, leave=38, rise=leap(6, 13, 21, 0.45), tuck=(0.18, 0.12),
                   weight=[(0, 0.03, 2), (6, 0.12, 6), (13, 0.0, -10), (18, 0.05, 6), (22, 0.30, 28), (30, 0.29, 26), (40, 0.18, 16), (56, 0, 0)], gaze=0.9)
    motion.struck(mover, rest, right, left, act)
    # The dodge: one long step under the blow, with the trunk low and the shoulders rolling.
    under = next(take for name, take in library.read("quake", BODIES["algoz"]["height"]).items() if "bobbing" in name or "long quick step" in name)
    under = library.in_place(library.fit(under, mover), 4, 66)
    bpy.data.actions.remove(bpy.data.actions["dodge"]) if "dodge" in bpy.data.actions else None
    library.strike(mover, "dodge", under, [(0, 6), (3, 13), (7, 21), (12, 29), (17, 37), (22, 46), (28, 54)], None, fight, (24, 0.0, 0.06), bare=True, advance=(0.0, 1), enter=3, leave=19,
                   weight=[(0, 0, 0), (4, 0.12, 14), (9, 0.24, 30), (15, 0.22, 26), (21, 0.10, 10), (28, 0, 0)])
    more = {name.split()[1]: library.fit(take, mover) for name, take in library.read("support", BODIES["algoz"]["height"]).items()}
    lift, throw = more["big"], more["person"]
    # Pedrada: the hands go under the floor, the stone comes to the chest, over the head, and the whole trunk throws it.
    stone = library.join(library.join(lift, 135, throw, 32), 165, sledge, 287, 8)
    library.strike(mover, "skill_2", stone, [(0, 24), (8, 58), (14, 74), (20, 98), (28, 130), (34, 147), (41, 163), (46, 172), (50, 177), (58, 180), (70, 184)], None, fight, (135, 0.0, 0.06),
                   bare=True, advance=(0.0, 1), enter=6, leave=54, gaze=0.5,
                   weight=[(0, 0, 0), (14, 0.10, 6), (22, 0.06, 2), (34, 0, 0), (42, 0.02, -8), (47, 0.06, 4), (56, 0.04, 0), (70, 0, 0)])
    # Investida: a sprint behind the left shoulder. The code of the game carries him.
    rush = library.in_place(lift, 318, 508)
    library.strike(mover, "skill_3", rush, [(0, 322), (5, 334), (34, 396), (37, 401), (45, 440), (57, 500)], None, fight, (400, 0.0, 0.06), bare=True, turn=180.0, advance=(0.0, 1), enter=5, leave=41, gaze=0.8,
                   coil=[(0, 0, 0), (6, -14, -26), (30, -14, -30), (35, 4, 14), (43, 0, 6), (57, 0, 0)],
                   weight=[(0, 0, 0), (5, 0.16, 22), (30, 0.14, 24), (35, 0.12, 12), (43, 0.10, 8), (57, 0, 0)])
    # Grito de Guerra: he gathers himself, rises with the two fists and brings them down to the sides of the hips, with the chest ahead.
    roar = library.join(throw, 63, lift, 92, 8)
    library.strike(mover, "skill_4", roar, [(0, 20), (8, 34), (16, 48), (24, 58), (28, 63), (34, 73), (42, 77), (54, 82), (62, 90), (71, 96)], None, fight, (76, 0.0, 0.06), bare=True, advance=(0.0, 1), enter=6, leave=56, gaze=1.0,
                   weight=[(0, 0, 0), (12, 0.12, 8), (26, 0, -8), (34, 0.04, -8), (42, 0.06, -14), (54, 0.05, -12), (71, 0, 0)])
    return arm


def braked(mover, stance, rest):
    """What motion.brake() needs, in the size of this body."""
    k = mover.size
    hips, sway, trunk, look, feet = stance
    return (hips, sway, trunk, look, {s: (x * k, y * k, turn, out) for s, (x, y, turn, out) in feet.items()}), {**rest, "base": tuple(v * k for v in rest["base"])}, False


def gauntlet(mm):
    """The right glove of the Lutador, cut from his body, for the item on the ground. The grip is at the origin."""
    mover, arm, body = build(mm, "fighter")
    k = BODIES["fighter"]["height"] / 2.0
    body.modifiers.clear()
    body.parent = None
    p = np.empty(len(body.data.vertices) * 3)
    body.data.vertices.foreach_get("co", p)
    p = p.reshape(-1, 3)
    out = (p[:, 0] < 0.40 * k) | (p[:, 2] > 1.27 * k) | (p[:, 0] < (0.40 + (1.27 - p[:, 2] / k) * 0.28) * k)
    mesh = bmesh.new()
    mesh.from_mesh(body.data)
    mesh.verts.ensure_lookup_table()
    bmesh.ops.delete(mesh, geom=[mesh.verts[i] for i in np.nonzero(out)[0]], context="VERTS")
    middle = sum((v.co for v in mesh.verts), Vector()) / len(mesh.verts)
    bmesh.ops.translate(mesh, verts=mesh.verts, vec=-middle)
    mesh.to_mesh(body.data)
    mesh.free()
    body.vertex_groups.clear()
    bpy.data.objects.remove(arm)
    for image in bpy.data.images:
        if image.size[0] > 512:
            image.scale(512, 512)
            image.pack()
    mm.export("gauntlet")


def mirrored(blade):
    """The same weapon in the other hand."""
    around, far, high, yaw, pitch, roll = blade
    return (-around, far, high, -yaw, pitch, -roll)


def pair(right, left=None):
    """Both weapons. Without the left one, it does the same on its side."""
    return {"blade_r": right, "blade_l": mirrored(left or right)}


def reached(mover, spine, **blades):
    """Angles of the arms with the weapons in these places and the trunk turned."""
    pose = mover.settled({"base": STILL, "hips": STILL, "spine": spine, **blades})
    return {bone: value for bone, value in pose.items() if bone not in ("base", "hips")}


# the two feet of someone that leans to one side after a blow, shared by the three that fight with weapons
def lunge(right, left, side, frames, forward=0.40):
    """A step of the foot of the side that strikes. frames: (leaves, lands, turns back, ends)."""
    a, b, c, end = frames
    sign = 1 if side == "r" else -1
    ahead, behind = (right, left) if side == "r" else (left, right)
    front = [(0, *ahead, 0), (a, *ahead, 0), (b, 0.150 * sign, 0.640, -4 * sign, 0, 6, 0.10), (c, 0.150 * sign, 0.640, -4 * sign, 0, 6, 0), (end, ahead[0], ahead[1] + forward, *ahead[2:], 0.03)]
    back = [(0, *behind, 0), (b - 2, *behind, 0), (b + 3, behind[0], 0.060, -28 * sign, -24, 14, 0.02), (c, behind[0], 0.060, -30 * sign, -8, 18, 0), (end, behind[0], behind[1] + forward, *behind[2:], 0.03)]
    return {side: front, "l" if side == "r" else "r": back}


def ninja(mm):
    """Quick and sure of herself: one blade ahead, the other waits behind, and the whole body goes into each cut."""
    mover, arm, body = build(mm, "ninja")
    act = monsters.act
    ready = ((0.0, 0.01, 0.062), (0.018, 0.014), (2, 0, 26, -5, 0, 24), (2, 0, -20, 5), {"r": (0.150, 0.200, -4, 10), "l": (-0.200, -0.230, 48, 20)})
    relaxed = ((0.030, -0.005, 0.026), (0.010, 0.004), (0, 3.0, 6, -1, -1.6, -3), (4, 0, 4, 15), {"r": (0.095, -0.08, -14, 8), "l": (-0.130, 0.045, 9, 8)})
    guard = {"blade_r": (-30, 0.40, 1.00, -10, -16, 0), "blade_l": (84, 0.34, 0.98, 146, -14, 0)}
    loose = {"arm_r": (-3, -10, 6), "fore_r": (16, 0, 0), "hand_r": STILL, "arm_l": (-3, 10, -6), "fore_l": (16, 0, 0), "hand_l": STILL}

    def walking(t):
        s = motion.wave(t, 0.06)
        return {"blade_r": (-52 - 12 * s, 0.33, 0.97 + 0.02 * s, -10, -14 + 4 * s, 0), "blade_l": (52 - 12 * s, 0.33, 0.97 - 0.02 * s, 10, -14 - 4 * s, 0)}

    def running(t):
        # the arms stay behind and the wind takes the blades
        s = motion.wave(t, 0.06)
        return {"blade_r": (-112 - 5 * s, 0.34, 1.04 + 0.02 * s, -164, -10 + 5 * s, 0), "blade_l": (112 - 5 * s, 0.34, 1.04 - 0.02 * s, 164, -10 - 5 * s, 0)}
    steps(mover, guard, loose, ready, relaxed, walking, running)
    rest = motion.first(ready, guard, 2.0, 0.3)
    plain = mover.settled(rest)
    fists = {bone: value for bone, value in plain.items() if bone[:3] in ("arm", "for", "han", "gri")}
    hips = reached(mover, (-6, 0, 0), **pair((-60, 0.27, 1.02, 14, 28, 0)))
    wide = reached(mover, (0, 0, 0), **pair((-62, 0.46, 1.16, -34, 4, 0)))
    change(mover, "draw", 22, relaxed, ready, {0: {**loose, **FLAT}, 8: {**hips, "head": STILL}, 14: {**wide, "head": STILL}, 22: {**fists, **FLAT}}, {"r": (1, 11), "l": (9, 20)})
    change(mover, "sheathe", 26, ready, relaxed, {0: {**fists, **FLAT}, 8: {**wide, "head": STILL}, 15: {**hips, "head": STILL}, 26: {**loose, **FLAT}}, {"l": (2, 13), "r": (12, 24)})
    motion.brake(mover, "stop", *braked(mover, ready, plain))
    motion.brake(mover, "stop_relax", *braked(mover, relaxed, motion.first(relaxed, loose, 1.3, 0.8)))
    fight = lively(mover, ready, relaxed, guard, walking, running, calm="look_around", run="flee_01", dash="flee_01", steady=0.3, room=8)
    right, left = (0.150, 0.200, -4, 0, 10), (-0.200, -0.230, 48, 0, 20)
    taken = lambda name: library.fit(next(iter(library.read(name, BODIES["algoz"]["height"]).values())), mover)
    cuts, scythe = taken("cuts"), taken("scythe")
    # One blade from above to the other side, and the other blade back: the same cut of the library, each to its side.
    slash = [(0, 156), (4, 162), (8, 169), (11, 176), (14, 184), (18, 192), (22, 196), (34, 199)]
    long = [(0, 0, 0), (7, 10, 0.03), (11, 0, 0.12), (15, 0, 0.10), (34, 0, 0)]
    weight = [(0, 0.0, 0), (5, 0.08, 2), (11, 0.14, 16), (17, 0.15, 18), (24, 0.08, 8), (34, 0, 0)]
    first = library.strike(mover, "attack_1", library.mirrored(cuts), slash, long, fight, (178, 0.0, 0.10), advance=(0.4, 11), enter=5, leave=22, until=20,
                           steps={"r": (1, 9), "l": (10, 18)}, weight=weight, pair=0.9)
    second = library.strike(mover, "attack_2", cuts, slash, long, fight, (178, 0.0, 0.10), advance=(0.4, 11), enter=5, leave=22, until=20, begin=first,
                            steps={"l": (1, 9), "r": (10, 18)}, weight=weight, pair=0.9)
    # She winds herself up behind the left shoulder and lets go: the right blade crosses in front of the other.
    third = library.strike(mover, "attack_3", cuts, [(0, 424), (6, 431), (10, 440), (14, 452), (17, 462), (20, 470), (24, 476), (30, 480), (44, 484)],
                           [(0, 0, 0), (12, 6, 0), (17, 0, 0.12), (24, 0, 0.10), (44, 0, 0)], fight, (462, 0.0, 0.10), advance=(0.4, 15), enter=5, leave=30, until=28, begin=second,
                           steps={"r": (4, 14), "l": (14, 22)}, weight=[(0, 0.08, 6), (10, 0.12, 8), (17, 0.13, 16), (24, 0.12, 14), (44, 0, 0)], pair=0.9)
    # A whole turn on the feet with the two blades open.
    library.strike(mover, "attack_4", scythe, [(0, 404), (6, 412), (12, 424), (18, 440), (23, 455), (28, 468), (34, 476), (52, 482)],
                   [(0, 0, 0), (52, 0, 0)], fight, (440, 0.0, 0.0), advance=(0.4, 18), enter=5, leave=35, begin=third, gaze=0.0, steps={"r": (3, 14), "l": (16, 26)},
                   weight=[(0, 0.06, 6), (18, 0.08, 6), (30, 0.10, 6), (52, 0, 0)], pair=0.9)
    # Danca das Laminas: she winds herself up low and is gone at 9. She is back at 39, at the end of a cut, almost on the ground, and straightens up slowly.
    library.strike(mover, "spin", cuts, [(0, 156), (5, 162), (9, 169), (38, 190), (39, 192), (46, 196), (76, 199)],
                   [(0, 0, 0), (9, 6, 0), (38, 0, 0.12), (46, -10, 0.12, 14), (54, -8, 0.06, 10), (76, 0, 0)], fight, (178, 0.0, 0.10), advance=(0.0, 1), enter=4, leave=54,
                   coil=[(0, 0, 0), (9, 12, 24), (38, -14, -22), (46, -20, -34), (56, -10, -16), (76, 0, 0)],
                   weight=[(0, 0, 0), (9, 0.20, 24), (38, 0.27, 26), (46, 0.25, 20), (56, 0.16, 10), (76, 0, 0)], pair=0.9)
    # Veu da Noite: she draws the two blades across herself, low, and closes the night with them.
    library.strike(mover, "skill_2", cuts, [(0, 156), (8, 166), (14, 180), (20, 188), (32, 199)], [(0, 0, 0), (8, 20, 0), (14, 10, 0.02, -20), (20, 0, 0.02, -14), (32, 0, 0)],
                   fight, (178, 0.0, 0.10), advance=(0.0, 1), enter=4, leave=22, coil=[(0, 0, 0), (8, 8, 14), (14, -6, -10), (22, -4, -8), (32, 0, 0)],
                   weight=[(0, 0, 0), (8, 0.10, 10), (14, 0.20, 24), (21, 0.17, 18), (32, 0, 0)], pair=0.9)
    # Meia-Lua: the arm goes back with the hips and throws from the shoulder.
    library.strike(mover, "skill_3", cuts, [(0, 424), (6, 434), (10, 446), (13, 460), (16, 470), (21, 478), (34, 484)], [(0, 0, 0), (13, 0, 0.12), (20, 0, 0.10), (34, 0, 0)],
                   fight, (462, 0.0, 0.10), advance=(0.0, 1), enter=4, leave=24, coil=[(0, 0, 0), (6, 12, 20), (9, 10, 18), (13, -8, -8), (18, -12, -18), (26, -4, -8), (34, 0, 0)],
                   weight=[(0, 0.04, 2), (8, 0.10, 2), (13, 0.14, 16), (20, 0.12, 14), (34, 0, 0)], pair=0.9)
    # The second part: she comes out of the air over its back with the two blades already falling.
    library.strike(mover, "skill_3_back", scythe, [(0, 600), (4, 612), (8, 628), (11, 642), (14, 655), (18, 661), (26, 663), (39, 664)],
                   [(0, 0, 0), (8, 0, 0.08), (14, 0, 0.14), (24, 0, 0.12, 0), (30, 30, 0.08, 60), (39, 30, 0, 80)], fight, (655, 0.0, 0.20), turn=-14.0, advance=(0.0, 1), enter=2, leave=26,
                   rise=leap(0, 7, 14, 0.55), tuck=(0.18, 0.10), drop=-0.07, pair=0.9)
    # Cortina da Noite: she rises with the two blades over the head and drives them down into the smoke.
    library.strike(mover, "skill_4", scythe, [(0, 588), (9, 612), (15, 630), (19, 645), (23, 656), (30, 661), (42, 663), (54, 664)],
                   [(0, 0, 0), (15, 0, 0.08), (23, 0, 0.12), (34, 0, 0.10, 0), (42, 30, 0.06, 60), (54, 30, 0, 80)], fight, (655, 0.0, 0.10), turn=-14.0, advance=(0.0, 1), enter=4, leave=36,
                   weight=[(0, 0, 0), (13, -0.02, -6), (23, 0.24, 26), (33, 0.22, 22), (44, 0.10, 8), (54, 0, 0)], pair=0.9)
    motion.struck(mover, plain, right, left, act)
    dart(mover, rest, right, left)
    return arm


def twirl(mover, rest, right, left, frames, out, name="spin", lost=0.10, turns=2):
    """Whole turns over the left foot with the weapons far from the body."""
    k = frames / 26.0
    f = lambda frame: round(frame * k)
    wind = {key: (value[0] * 0.8, value[1] * 0.7, value[2], *value[3:]) for key, value in out.items()}
    monsters.act(mover, name, {
        0: rest,
        f(4): {"base": (0.03, -0.03, lost + 0.05), "hips": (-3, 0, -12), "spine": (-8, 0, -34), "head": (4, 0, 44), **wind},
        f(8): {"base": (-0.05, 0.0, lost), "hips": (-4, -4, 6), "spine": (-12, -6, 0), "head": (8, 4, 14), **out},
        f(15): {"base": (-0.05, 0.0, lost), "hips": (-4, -5, 6), "spine": (-12, -7, 4), "head": (8, 4, 4), **out},
        f(20): {"base": (0.03, 0.03, lost + 0.06), "hips": (-6, 0, 10), "spine": (-16, 0, 20), "head": (12, 0, -24), **wind},
        frames: rest}, {
        "l": [(0, *left, 0), (f(3), *left, 0), (f(8), -0.060, -0.080, 10, -14, 10, 0.02), (f(15), -0.060, -0.080, 10, -14, 10, 0), (f(20), -0.170, -0.240, 30, 0, 20, 0.01), (frames, *left, 0)],
        "r": [(0, *right, 0), (f(4), *right, 0), (f(9), 0.270, -0.200, -16, -34, 14, 0.05), (f(14), 0.270, -0.200, -16, -34, 14, 0), (f(19), 0.200, 0.200, -8, 0, 12, 0.05), (frames, *right, 0)]},
        turn=[(0, 0), (f(4), -30), (f(9), 170 * turns / 2), (f(14), 540 * turns / 2), (f(19), 360 * turns - 12), (f(22), 360 * turns + 2), (frames, 360 * turns)])


def reaper(mm):
    """One scythe longer than himself. He drags it behind as if it weighed nothing, and every blow comes from the hips."""
    mover, arm, body = build(mm, "reaper")
    mover.handle = 0.32
    act = monsters.act
    ready = ((0.0, 0.015, 0.060), (0.020, 0.012), (3, 0, -16, 1, 0, -14), (-2, 0, 14, 8), {"r": (0.235, -0.170, -34, 22), "l": (-0.205, 0.190, 12, 14)})
    relaxed = motion.RELAXED
    # both hands on the shaft across the body, the blade high ahead of him with the edge to the enemy
    guard = {"blade_r": (0, 0.34, 1.16, -35, 50, 0), "shaft": (1.0, 0, 0)}
    loose = {"arm_r": (-4, -13, 8), "fore_r": (16, 0, 0), "hand_r": STILL, "arm_l": (-4, 13, -8), "fore_l": (16, 0, 0), "hand_l": STILL}

    # One hand pulls the handle down in front of the shoulder, and the steel hangs behind him.
    def walking(t):
        return {"carry": slung(motion.wave(t, 0.14, 2), -3), **motion.walk_arms(t, "l", 0.9)}

    def running(t):
        return {"carry": slung(motion.wave(t, 0.26, 2), -14), **motion.run_arms(t, "l")}
    steps(mover, guard, loose, ready, relaxed, walking, running)
    rest = motion.first(ready, guard, 2.0, 0.3)
    plain = mover.settled(rest)
    fists = {bone: value for bone, value in plain.items() if bone[:3] in ("arm", "for", "han", "gri")}
    hang = {bone: value for bone, value in loose.items() if bone.endswith("_l")}
    back = {**reached(mover, (-4, 0, 0), blade_r=(-62, 0.28, 1.62, -20, 100, 0)), **hang}
    wide = {**reached(mover, (0, 0, 0), blade_r=(-72, 0.48, 1.34, -84, 34, 40)), **hang}
    change(mover, "draw", 22, relaxed, ready, {0: {**loose, **FLAT}, 9: {**back, "head": STILL}, 15: {**wide, "head": STILL}, 22: {**fists, **FLAT}}, {"r": (1, 11), "l": (9, 20)})
    change(mover, "sheathe", 26, ready, relaxed, {0: {**fists, **FLAT}, 8: {**wide, "head": STILL}, 15: {**back, "head": STILL}, 26: {**loose, **FLAT}}, {"l": (2, 13), "r": (12, 24)})
    # the scythe goes on a little when he stops, and the free hand opens
    r, l = ready[4]["r"], ready[4]["l"]
    act(mover, "stop", {
        0: {**rest, "base": (0.0, 0.0, 0.115), "hips": (-7, 0, 8), "spine": (-14, 0, -12), "head": (14, 0, 4), "blade_r": (-88, 0.38, 1.02, -166, 8, 60), "arm_l": (12, 22, -14), "fore_l": (60, 0, 0)},
        5: {"base": (0.01, -0.10, 0.125), "hips": (5, 0, 4), "spine": (-6, 0, -12), "head": (2, 0, 6), "blade_r": (-70, 0.40, 1.06, -136, 7, 66), "arm_l": (20, 26, -10), "fore_l": (46, 0, 0)},
        11: {"base": (0.01, -0.01, 0.125), "hips": (0, 0, -6), "spine": (-8, 0, -14), "head": (6, 0, 12), "blade_r": (-80, 0.36, 1.03, -160, 8, 54), "arm_l": (8, 18, -8), "fore_l": (34, 0, 0)},
        22: rest}, {
        "r": [(0, 0.120, 0.430, -4, 16, 6, 0), (4, 0.120, 0.500, -4, 0, 6, 0), (11, 0.120, 0.500, -6, 0, 8, 0), (21, r[0], r[1] + 0.22, r[2], 0, r[3], 0.03), (22, r[0], r[1] + 0.22, r[2], 0, r[3], 0)],
        "l": [(0, -0.110, -0.330, 6, -34, 6, 0), (3, -0.110, -0.200, 8, -34, 8, 0), (12, l[0], l[1] + 0.22, l[2], 0, l[3], 0.06), (22, l[0], l[1] + 0.22, l[2], 0, l[3], 0)]}, advance=(0.22, 4), weight=0.6)
    motion.brake(mover, "stop_relax", *braked(mover, relaxed, motion.first(relaxed, loose, 1.3, 0.8)))
    fight = lively(mover, ready, relaxed, guard, walking, running, walk="swagger", steady=0.45)
    laid = shouldered(mover, ready, rest)

    right, left = (0.235, -0.170, -34, 0, 22), (-0.205, 0.190, 12, 0, 14)
    # Two cuts at the height of the neck, there and back, of someone that swings a heavy hammer. The feet step while the game carries him.
    reap = library.fit(next(iter(library.read("reap", BODIES["algoz"]["height"]).values())), mover)
    # The hips open first, the chest and the arms go after them, and the steel comes last: at the end of so long a shaft it pulls the whole body around.
    def cut(name, opening, begin=None):
        return library.strike(mover, name, reap, [(0, 196), (6, 210), (9, 220), (12, 233), (15, 248), (18, 259), (24, 265), (38, 268)],
                              [*opening, (7, 24, -150, 0, 0.08), (9, 20, -158, 0, 0.10), (11, 12, -136, 0, 0.12), (13, 4, -84, 0, 0.18), (14, 0, -44, 0, 0.24), (15, -5, 0, 0, 0.28), (16, -8, 42, 0, 0.26),
                               (18, -8, 98, 0, 0.16), (21, 0, 140, 0, 0.06), (25, 8, 158, 0, 0), (30, 12, 156, 0, 0), (38, 16, 138, 0, 0)],
                              fight, (247, 0.0, 0.06), advance=(0.4, 13), enter=4, leave=27, settled=0.45, wide=-1, steps={"l": (3, 12), "r": (15, 24)},
                              coil=[(0, 0, 0), (5, -14, -14), (8, -16, -22), (10, 2, -20), (12, 18, -8), (14, 24, 8), (17, 20, 20), (22, 12, 20), (30, 6, 12), (38, 2, 4)],
                              begin=begin, weight=[(0, 0.02, 0), (7, 0.10, -6), (11, 0.09, 2), (15, 0.19, 18), (20, 0.20, 20), (27, 0.14, 10), (38, 0.05, 0)], drop=0.18)
    first = cut("attack_1", [(0, 40, -60, 0, 0), (4, 32, -110, 0, 0.05)])
    cut("attack_1_shoulder", [(0, 30, -150, 0, 0), (4, 28, -148, 0, 0.05)], laid)
    # Back by the other side, higher: the hips turn first again and the steel is dragged after them.
    second = library.strike(mover, "attack_2", reap, [(0, 264), (6, 268), (9, 276), (12, 289), (15, 302), (18, 313), (24, 322), (38, 326)],
                            [(0, 8, 156, 0, 0), (6, 12, 164, 0, 0.06), (9, 12, 152, 0, 0.1), (11, 9, 126, 0, 0.12), (13, 5, 74, 0, 0.18), (14, 2, 38, 0, 0.24), (15, 0, 0, 0, 0.28), (16, 2, -40, 0, 0.26), (18, 8, -92, 0, 0.16), (21, 16, -130, 0, 0.08), (26, 26, -146, 0, 0.03), (38, 34, -140, 0, 0)],
                            fight, (290, 0.0, 0.06), advance=(0.4, 13), enter=4, leave=28, settled=0.4, begin=first, wide=1, steps={"r": (3, 12), "l": (15, 24)},
                            coil=[(0, 0, 0), (5, 10, 12), (8, 8, 18), (10, -6, 14), (12, -20, 2), (14, -26, -12), (17, -22, -26), (22, -14, -24), (30, -6, -12), (38, 0, -4)],
                            weight=[(0, 0.16, 14), (7, 0.18, 10), (11, 0.15, 12), (15, 0.16, 18), (21, 0.12, 10), (28, 0.08, 4), (38, 0.02, 0)])
    # The harvest: a long step with the scythe over the head, the body falls first and the beak after it.
    scythe = library.fit(next(iter(library.read("scythe", BODIES["algoz"]["height"]).values())), mover)
    library.strike(mover, "attack_3", scythe, [(0, 586), (5, 597), (10, 610), (14, 625), (16, 638), (18, 648), (20, 654), (22, 658), (26, 661), (32, 663), (44, 664)],
                   [(0, 55, -60, 0, 0), (5, 84, -30, 0, 0), (10, 122, -8, 0, 0), (14, 152, 0, 0, 0), (16.5, 156, 0, 0, 0), (18, 134, 0, 0, 0.05), (19.2, 92, 0, 0, 0.15), (20.2, 48, 0, 0, 0.25), (21, 14, 0, 0, 0.25), (22.5, -5, 0, 0, 0.2),
                    (25, 0, 0, 0, 0.18), (28, -4, 0, 0, 0.15), (44, 0, 0, 0, 0)],
                   fight, (655, 0.0, 0.20), turn=-14.0, begin=second, leave=32, settled=0.6,
                   coil=[(0, 0, 0), (8, -8, -14), (14, -14, -24), (17, 2, -18), (20, 12, 4), (24, 10, 12), (34, 4, 8), (44, 0, 2)],
                   weight=[(0, 0.02, 0), (10, -0.02, -6), (16, 0.0, -4), (21, 0.10, 10), (26, 0.13, 12), (34, 0.09, 6), (44, 0.02, 0)])
    # Rasga-Veu: he folds into the dark (nobody sees the middle), comes out low behind them and cuts all the backs with one pull of the hips.
    library.strike(mover, "spin", reap, [(0, 196), (8, 206), (17, 216), (20, 230), (23, 248), (26, 259), (33, 265), (52, 268)],
                   [(0, 30, -150, 0, 0), (8, 8, -160, 0, 0.05), (16, 2, -164, 0, 0.12), (19, 0, -138, 0, 0.14), (21, -3, -84, 0, 0.2), (22, -4, -42, 0, 0.26), (23, -5, 0, 0, 0.32), (24, -4, 46, 0, 0.3), (26, 0, 102, 0, 0.2), (29, 6, 146, 0, 0.08), (34, 12, 162, 0, 0), (52, 16, 140, 0, 0)],
                   laid, (247, 0.0, 0.06), advance=(0.0, 1), enter=6, leave=38, settled=0.0, wide=-1, begin=laid,
                   coil=[(0, 0, 0), (8, -14, -18), (16, -20, -30), (18, 0, -28), (20, 18, -14), (22, 28, 6), (25, 24, 24), (31, 14, 22), (52, 4, 8)],
                   weight=[(0, 0.02, 0), (8, 0.28, 26), (16, 0.30, 16), (20, 0.24, 14), (23, 0.24, 20), (30, 0.22, 18), (40, 0.12, 8), (52, 0.04, 0)], drop=0.12)
    # Gancho dos Mortos: the beak goes into the floor, both hands close on the shaft, and the legs and the back tear it out towards him.
    library.strike(mover, "skill_2", scythe, [(0, 586), (6, 600), (11, 618), (14, 636), (16, 648), (18, 655), (21, 660), (30, 662), (36, 650), (42, 636), (48, 625), (66, 610)],
                   [(0, 40, -130, 0, 0), (6, 92, -40, 0, 0), (11, 142, -16, 0, 0.04), (14, 144, -16, 0, 0.06), (16, 108, -4, 0, 0.12), (17.2, 50, 0, 0, 0.25), (18, 6, 0, 0, 0.3), (20, -6, 0, 0, 0.28), (29, -6, 0, 0, 0.3), (32, -4, 0, 0, 0.2), (36, 6, -4, 0, 0.05), (41, 24, -10, 0, 0.02), (48, 34, -16, 0, 0.10), (66, 46, 0, 0, 0)],
                   fight, (655, 0.0, 0.20), turn=-14.0, advance=(0.0, 1), begin=laid, enter=5, leave=48, settled=0.6,
                   coil=[(0, 0, 0), (11, -12, -22), (15, 4, -14), (19, 12, 6), (28, 10, 8), (31, 0, 4), (36, -16, -14), (43, -20, -24), (52, -10, -12), (66, 0, 0)],
                   weight=[(0, 0.02, 0), (11, 0.0, -6), (18, 0.16, 14), (28, 0.22, 18), (32, 0.20, 8), (38, 0.14, -14), (46, 0.08, -10), (66, 0.02, 0)])
    # Colheita: the scythe is offered to the side and one slow pull takes everything; then he stands straight with the steel up and drinks.
    library.strike(mover, "skill_3", reap, [(0, 196), (10, 210), (18, 220), (22, 233), (25, 248), (28, 259), (36, 266), (66, 268)],
                   [(0, 30, -150, 0, 0), (8, 34, -140, 0, 0), (14, 26, -152, 0, 0.05), (19, 18, -162, 0, 0.1), (21, 12, -136, 0, 0.12), (23, 6, -84, 0, 0.18), (24, 2, -44, 0, 0.24), (25, 0, 0, 0, 0.3), (26, 0, 46, 0, 0.28), (28, 4, 104, 0, 0.18), (31, 14, 140, 0, 0.06), (38, 40, 128, 0, 0), (48, 74, 60, 0, 0), (66, 66, 0, 0, 0)],
                   fight, (247, 0.0, 0.06), advance=(0.0, 1), begin=laid, enter=5, leave=50, settled=0.6, wide=-1,
                   coil=[(0, 0, 0), (10, -14, -18), (18, -20, -30), (20, 0, -28), (22, 16, -14), (24, 24, 6), (28, 20, 22), (36, 8, 16), (48, -20, -24), (66, 0, 0)],
                   weight=[(0, 0.0, -4), (10, 0.0, -8), (18, 0.10, -4), (25, 0.18, 16), (32, 0.14, 10), (46, -0.02, -14), (56, 0.0, -8), (66, 0.02, 0)], drop=0.1)
    # Possessao: he falls ahead into the body (nobody sees the middle) and tears his way out of it from under, with the steel to the sky.
    library.strike(mover, "skill_4", scythe, [(0, 586), (10, 600), (14, 612), (50, 662), (58, 661), (62, 655), (65, 646), (68, 634), (72, 622), (84, 610), (112, 600)],
                   [(0, 40, -130, 0, 0), (8, 60, -50, 0, 0), (14, 30, -10, 0, 0.1), (50, -10, 0, 0, 0.1), (59, -14, 0, 0, 0.12), (62, 0, 0, 0, 0.26), (63.5, 40, 0, 0, 0.3), (65, 84, 0, 0, 0.2), (68, 122, 0, 0, 0.05), (74, 140, 0, 0, 0), (84, 122, -4, 0, 0), (96, 78, -8, 0, 0), (112, 60, 0, 0, 0)],
                   fight, (655, 0.0, 0.10), turn=-14.0, advance=(0.0, 1), begin=laid, enter=6, leave=88, settled=0.6,
                   coil=[(0, 0, 0), (12, 10, 12), (50, 14, 22), (58, 14, 26), (62, -6, 10), (66, -16, -14), (76, -12, -18), (92, -4, -8), (112, 0, 0)],
                   rise=leap(60, 69, 82, 1.0), tuck=(0.30, 0.14),
                   weight=[(0, 0.02, 0), (12, 0.20, 26), (50, 0.30, 24), (58, 0.32, 24), (63, 0.10, 0), (69, 0.0, -12), (82, 0.16, 8), (92, 0.12, 8), (112, 0.02, 0)])
    motion.struck(mover, plain, right, left, act)
    return arm


# The shaft on the right shoulder, one hand on it and the steel behind him with the edge to the ground (Mover.carried).
SLUNG = (0.215, -0.03, 1.700, 0.36, 206, 30, 0)


def slung(bounce=0.0, lower=0.0):
    x, y, z, far, yaw, pitch, roll = SLUNG
    return (x, y, z + 0.004 * bounce, far, yaw, pitch + lower + 1.6 * bounce, roll)


def shouldered(mover, ready, rest):
    """Ceifador: between the fights he rests the scythe on the shoulder with one hand, the weight on one leg and the chin up, as who is in no hurry."""
    k = mover.size
    turn = lambda *angles: motion.rot(*angles).to_quaternion()
    feet = {"r": (0.170, -0.150, -36, 16), "l": (-0.150, 0.130, 10, 8)}
    ground = {s: (x * k, y * k, *more) for s, (x, y, *more) in feet.items()}
    life = library.fit(library.read("algoz", BODIES["algoz"]["height"])["standing_relax"], mover)
    first, last = 40, 520
    free = {"arm_l": (2, 15, -10), "fore_l": (22, 0, 0), "hand_l": STILL}
    toss = lambda share, late=0.0: math.exp(-(((share - 0.60) * (last - first) - late) / 8.0) ** 2)

    def arms(share):
        breath, slow, up = motion.wave(share, 0.2, 3), motion.wave(share, 0.45), toss(share, 9)
        x, y, z, far, yaw, pitch, roll = SLUNG
        return {"carry": (x, y, z + 0.02 * up, far, yaw + 1.5 * slow, pitch + 0.8 * breath + 6.0 * up, roll),
                "arm_l": (2 + 1.2 * breath, 15, -10), "fore_l": (22 + 3 * slow, 0, 0), "hand_l": STILL}
    stance = library.Stance(turn(-1, 0, -14), turn(1, 3, -12), turn(3, 0, 8), {}, Vector((0.030, -0.01, -0.035)) * k, {})
    stood = library.still(mover, "shoulder", life, first, last, ground, 60, around=stance, led=arms, sunk=lambda share: 0.018 * (toss(share) - 0.5 * toss(share, 14)))
    r, l = feet["r"], feet["l"]
    ends = {"base": (0.030, -0.01, 0.035), "hips": (-1, 0, -14), "spine": (2, 3, 2), "head": (2, -3, 20), "carry": SLUNG, **free}
    motion.act(mover, "stop_shoulder", {
        0: {"base": (0.0, 0.0, 0.115), "hips": (-7, 0, 8), "spine": (-14, 0, -10), "head": (14, 0, 2), "arm_l": (12, 22, -14), "fore_l": (60, 0, 0), "hand_l": STILL, "carry": slung(0, -14)},
        4: {"base": (0.01, -0.08, 0.130), "hips": (4, 0, 8), "spine": (-6, 0, -12), "head": (4, 0, 4), "arm_l": (30, 26, -10), "fore_l": (46, 0, 0), "hand_l": STILL, "carry": slung(0, -8)},
        11: {"base": (0.02, -0.03, 0.08), "hips": (0, 0, -4), "spine": (0, 1, -4), "head": (3, 0, 12), "arm_l": (14, 20, -10), "fore_l": (32, 0, 0), "hand_l": STILL, "carry": slung(0, 5)},
        22: ends}, {
        "r": [(0, 0.120, 0.430, -4, 16, 6, 0), (4, 0.120, 0.500, -4, 0, 6, 0), (11, 0.120, 0.500, -6, 0, 8, 0), (21, r[0], r[1] + 0.22, r[2], 0, r[3], 0.03)],
        "l": [(0, -0.110, -0.330, 6, -34, 6, 0), (3, -0.110, -0.200, 8, -34, 8, 0), (12, l[0], l[1] + 0.22, l[2], 0, l[3], 0.06), (22, l[0], l[1] + 0.22, l[2], 0, l[3], 0)]}, (0.22, 4), 0.5)
    library.settle(mover, "stop_shoulder", stood, 12)
    # From the guard to the shoulder: one lazy turn of the shaft in the fist while it passes over him, and it falls behind.
    lying = mover.lifted(ends)
    a, b = ready[4]["r"], ready[4]["l"]
    steel = lying["blade_r"]
    motion.act(mover, "hoist", {
        0: {**rest, "shaft": (1.0, 0, 0)},
        8: {"base": (0.01, 0.0, 0.10), "hips": (-2, 0, -14), "spine": (-4, 0, -4), "head": (4, 0, 14), "blade_r": (-24, 0.40, 1.22, -24, 66, steel[5] * 0.15), "shaft": (0.5, 0, 0), **free},
        18: {"base": (0.02, 0.0, 0.03), "hips": (0, 0, -14), "spine": (2, 1, -4), "head": (1, 0, 16), "blade_r": (-44, 0.42, 1.46, -4, 104, steel[5] * 0.6), "shaft": (0.0, 0, 0), **free},
        28: {"base": (0.03, -0.01, 0.055), "hips": (-1, 0, -14), "spine": (0, 3, 0), "head": (3, 0, 18), "blade_r": steel, "shaft": (0.0, 0, 0), **free},
        40: {**{b: v for b, v in ends.items() if b != "carry"}, "blade_r": steel, "shaft": (0.0, 0, 0)}}, {
        "r": [(0, a[0], a[1], a[2], 0, a[3], 0), (28, a[0], a[1], a[2], 0, a[3], 0), (38, r[0], r[1], r[2], 0, r[3], 0.02)],
        "l": [(0, b[0], b[1], b[2], 0, b[3], 0), (10, b[0], b[1], b[2], 0, b[3], 0), (24, l[0], l[1], l[2], 0, l[3], 0.04), (40, l[0], l[1], l[2], 0, l[3], 0)]}, None, 0.5)
    library.settle(mover, "hoist", stood, 28)
    # The dodge: he falls ahead into his own smoke, runs bent over the ground, and comes out of it on one knee with the steel still on the shoulder.
    fall = {"base": (0.0, 0.20, 0.24), "hips": (-26, 0, 6), "spine": (-26, 0, 4), "head": (38, 0, -6), "carry": slung(0, -30), "arm_l": (-44, 26, -8), "fore_l": (30, 0, 0), "hand_l": STILL}
    dive = {"base": (0.0, 0.18, 0.34), "hips": (-34, 0, -8), "spine": (-30, 0, -10), "head": (48, 0, 10), "carry": slung(0, -40), "arm_l": (-58, 30, -8), "fore_l": (24, 0, 0), "hand_l": STILL}
    knee = {"base": (0.0, 0.06, 0.40), "hips": (-8, 0, -12), "spine": (-20, 0, -8), "head": (20, 0, 14), "carry": slung(0, -8), "arm_l": (22, 30, -12), "fore_l": (40, 0, 0), "hand_l": STILL}
    motion.act(mover, "dodge", {0: ends, 4: fall, 9: dive, 14: knee, 17: {**knee, "base": (0.0, 0.03, 0.36)}, 28: ends}, {
        "r": [(0, r[0], r[1] + 0.22, r[2], 0, r[3], 0), (2, r[0], r[1] + 0.22, r[2], 0, r[3], 0), (7, 0.160, 0.620, -8, 0, 12, 0.08), (12, 0.190, 0.480, -14, 0, 14, 0), (17, 0.190, 0.460, -14, 0, 14, 0), (27, r[0], r[1] + 0.22, r[2], 0, r[3], 0.04)],
        "l": [(0, l[0], l[1] + 0.22, l[2], 0, l[3], 0), (3, l[0], l[1] + 0.22, l[2], 0, l[3], 0), (9, -0.170, -0.420, 24, -40, 12, 0.03), (17, -0.170, -0.420, 24, -42, 12, 0), (28, l[0], l[1] + 0.22, l[2], 0, l[3], 0)]}, None, 0.5)
    library.settle(mover, "dodge", stood, 18)
    return (*stood[:3], {"blade_r": steel, "shaft": (0.0, 0, 0)})


def warrior(mm, arm, body, loose, reach, raised):
    """The first hero, now with a sword as long as himself: both hands on the handle, and the whole body behind each blow."""
    mover = monsters.Beast(arm)
    mover.chains = mm.hero_skirt()[0]
    mover.handle = 0.24
    act = motion.act
    ready = ((0.0, 0.0, 0.085), (0.016, 0.010), (-4, 0, -8, -9, 0, -14), (6, 0, 8, 4), {"r": (0.200, -0.200, -34, 22), "l": (-0.185, 0.130, 8, 12)})
    relaxed = motion.RELAXED
    # the point low ahead, the handle beside the right hip
    guard = {"blade": (-18, 0.36, 1.05, 20, -17, 0)}

    # The flat of the blade lies on the shoulder plate and one hand pulls the handle down in front of it.
    def carry(pitch, bounce=0.0):
        return (0.315, -0.07, 1.785 + 0.004 * bounce, 0.50, 191, pitch + 1.6 * bounce, 112)

    def walking(t):
        return {"carry": carry(31, motion.wave(t, 0.14, 2)), **motion.walk_arms(t, "l", 0.9)}

    def running(t):
        return {"carry": carry(15, motion.wave(t, 0.26, 2)), **motion.run_arms(t, "l")}
    # The weight on one shoulder: the trunk turns less and stays more upright.
    march = {**motion.WALK, "twist": 5, "lean": -3, "bob": 0.025}
    charge = {**motion.RUN, "twist": 9, "turn": 9, "lean": -22, "chin": 12}
    motion.stand(mover, "relax", 360, 2, relaxed, loose, 1.3, 0.8)
    motion.stand(mover, "idle", 200, 2, ready, guard, 1.8, 0.3)
    swing = lambda t: {**motion.walk_arms(t, "r"), **motion.walk_arms(t, "l")}
    pump = lambda t: {**motion.run_arms(t, "r"), **motion.run_arms(t, "l")}
    motion.travel(mover, "walk", motion.WALK_FRAMES, motion.WALK_SPEED, march, walking, 0.38)
    motion.travel(mover, "walk_relax", motion.WALK_FRAMES, motion.WALK_SPEED, motion.WALK, swing, 0.38)
    motion.travel(mover, "run", motion.RUN_FRAMES, motion.RUN_SPEED, charge, running, 0.6)
    motion.travel(mover, "run_relax", motion.RUN_FRAMES, motion.RUN_SPEED, motion.RUN, pump, 0.6)
    rest = motion.first(ready, guard, 1.8, 0.3)
    plain = mover.settled(rest)
    fists = {bone: value for bone, value in plain.items() if bone[:3] in ("arm", "for", "han", "gri")}
    motion.change(mover, "draw", 22, relaxed, ready, {0: {**loose, **FLAT}, 8: reach, 13: raised, 22: {**fists, **FLAT}}, {"r": (1, 11), "l": (9, 20)})
    motion.change(mover, "sheathe", 26, ready, relaxed, {0: {**fists, **FLAT}, 9: raised, 15: reach, 26: {**loose, **FLAT}}, {"l": (2, 13), "r": (12, 24)})
    # The end of a run: the heel holds the ground, the blade goes on over the head and falls to the guard.
    r, l = ready[4]["r"], ready[4]["l"]
    skid = mover.lifted({"base": (0.0, 0.0, 0.115), "hips": (-7, 0, 8), "spine": (-14, 0, -10), "head": (14, 0, 2), "arm_l": (12, 22, -14), "fore_l": (70, 0, 0), "hand_l": STILL, "carry": carry(15)})
    held = mover.lifted({"base": (0.01, -0.08, 0.130), "hips": (4, 0, 8), "spine": (-6, 0, -12), "head": (4, 0, 4), "arm_l": (30, 26, -10), "fore_l": (54, 0, 0), "hand_l": STILL, "carry": carry(20)})
    down = {bone: plain[bone] for bone in ("arm_l", "fore_l", "hand_l")}
    fallen = {**{bone: value for bone, value in rest.items() if bone != "blade"}, "blade_r": rest["blade"], **down}
    act(mover, "stop", {
        0: skid, 4: held,
        9: {"base": (0.01, -0.01, 0.11), "hips": (-2, 0, 4), "spine": (-6, 0, -6), "head": (4, 0, 2), "blade_r": (-24, 0.40, 1.52, 4, 82, 0), "arm_l": (50, 14, -30), "fore_l": (70, 0, 0)},
        14: {"base": (0.01, 0.03, 0.155), "hips": (-7, 0, -2), "spine": (-17, 0, -6), "head": (12, 0, 8), "blade_r": (-16, 0.44, 1.05, 16, -24, 0), **down},
        22: fallen}, {
        "r": [(0, 0.120, 0.430, -4, 16, 6, 0), (4, 0.120, 0.500, -4, 0, 6, 0), (11, 0.120, 0.500, -6, 0, 8, 0), (21, r[0], r[1] + 0.22, r[2], 0, r[3], 0.03)],
        "l": [(0, -0.110, -0.330, 6, -34, 6, 0), (3, -0.110, -0.200, 8, -34, 8, 0), (12, l[0], l[1] + 0.22, l[2], 0, l[3], 0.06), (22, l[0], l[1] + 0.22, l[2], 0, l[3], 0)]}, (0.22, 4), 0.5)
    motion.brake(mover, "stop_relax", relaxed, motion.first(relaxed, loose, 1.3, 0.8), False)
    fight = lively(mover, ready, relaxed, guard, walking, running, alert=None, walk="swagger", steady=0.55)
    fight = (*fight[:3], {"blade_r": guard["blade"], "shaft": (1.0, 0, 0)})
    right, left = (0.200, -0.200, -34, 0, 22), (-0.185, 0.130, 8, 0, 12)
    laid = rested(mover, ready, plain, rest, skid, held, carry)
    # Two great cuts and a hammer on the ground, with the whole movement of someone that swings a sledgehammer. The feet step while the game carries him.
    sledge = library.fit(next(iter(library.read("sledge", BODIES["algoz"]["height"]).values())), mover)
    reap = library.fit(next(iter(library.read("reap", BODIES["algoz"]["height"]).values())), mover)
    # From over the right shoulder down to the left hip. The hips open first, the chest goes after them, then the hands, and the steel comes last:
    # it is behind the hands until the middle, passes them at the enemy and pulls the whole body around.
    # From the shoulder it does not pass by the front first.
    def cut(name, opening, begin=None):
        return library.strike(mover, name, sledge, [(0, 156), (3, 168), (6, 180), (9, 187), (12, 192), (14, 196), (15.5, 201), (17, 206), (19, 211), (23, 217), (30, 222), (37, 224)],
                               [*opening, (6, 58, -140, 40, 0), (9, 40, -168, 42, 0), (11, 34, -170, 42, 0), (13, 26, -132, 42, 0.04), (14.5, 12, -66, 42, 0.12), (15.5, 2, -10, 42, 0.18), (16.5, -8, 40, 42, 0.18),
                                (18, -16, 92, 40, 0.12), (20, -16, 128, 36, 0.05), (23, -8, 150, 30, 0.02), (28, -4, 146, 30, 0.02), (37, -8, 120, 30, 0)],
                               fight, (203, 0.0, 0.06), advance=(0.4, 13), enter=4, leave=27, settled=0.45, gaze=0.7, wide=-1, steps={"l": (3, 12), "r": (15, 24)},
                               coil=[(0, 0, 0), (6, -24, -34), (8, -26, -42), (10, -10, -40), (12, 14, -22), (14, 30, 4), (16, 36, 28), (19, 34, 44), (24, 26, 42), (30, 18, 28), (37, 8, 14)],
                               begin=begin, weight=[(0, 0.02, 0), (7, 0.10, -8), (11, 0.06, -6), (14, 0.12, 4), (16.5, 0.19, 8), (21, 0.17, 4), (28, 0.11, 0), (37, 0.05, 0)])
    first = cut("attack_1", [(0, 72, -30, 30, 0), (3, 78, -80, 35, 0)])
    cut("attack_1_shoulder", [(0, 44, -152, 40, 0), (3, 50, -148, 40, 0)], laid)
    # the steel comes back up to the right
    second = library.strike(mover, "attack_2", reap, [(0, 264), (7, 268), (10, 276), (13, 289), (16, 302), (19, 313), (24, 322), (37, 326)],
                            [(0, -14, 104, -35, 0.04), (7, -14, 122, -35, 0.05), (10, -20, 106, -38, 0.1), (13, -12, 58, -40, 0.15), (15, 2, 4, -40, 0.22), (17, 16, -48, -38, 0.18), (20, 32, -100, -34, 0.1), (24, 42, -124, -30, 0.05), (28, 48, -126, -26, 0.03), (37, 58, -92, -20, 0.04)],
                            fight, (290, 0.0, 0.06), advance=(0.4, 13), enter=4, leave=28, settled=0.3, begin=first, wide=1,
                            coil=[(0, 0, 0), (7, 6, 10), (10, -10, 6), (13, -20, -8), (16, -22, -22), (20, -16, -30), (25, -10, -24), (31, -5, -12), (37, 0, -4)], steps={"r": (3, 12), "l": (15, 24)},
                            weight=[(0, 0.15, 18), (8, 0.16, 14), (12, 0.14, 10), (16, 0.09, 4), (22, 0.06, -2), (28, 0.05, 0), (37, 0.02, 0)])
    # over the head, and the whole body falls on the ground with the steel
    library.strike(mover, "attack_3", sledge, [(0, 254), (6, 263), (11, 270), (15, 278), (18, 287), (20, 293), (22, 301), (24, 306), (28, 312), (36, 320), (49, 326)],
                   [(0, 60, -20, 0, 0), (6, 88, -14, 0, 0), (11, 120, -20, 0, 0), (15, 142, -24, 0, 0), (17.5, 136, -16, 0, 0), (19, 106, -8, 0, 0), (20.2, 66, -3, 0, 0.05), (21.5, 12, 0, 0, 0.1), (23, -12, 2, 0, 0.1), (26, -4, 3, 0, 0.08), (29, -9, 3, 0, 0.08), (36, -7, 4, 0, 0.05), (49, -2, 8, 0, 0)],
                   fight, (300, 0.0, 0.20), leave=35, settled=0.6, begin=second,
                   coil=[(0, 0, 0), (7, -12, -18), (12, -18, -32), (15, -12, -34), (18, 8, -16), (21, 14, 10), (24, 10, 18), (34, 6, 12), (49, 2, 4)],
                   weight=[(0, 0, 0), (12, -0.02, -6), (17, 0.02, -4), (22, 0.07, 6), (25, 0.02, 0), (30, 0.04, 2), (49, 0.03, 0)])
    # one whole turn on the feet, as who throws a hammer, with the steel at the end of the arms
    hurl = library.fit(next(iter(library.read("leap", BODIES["algoz"]["height"]).values())), mover)
    library.strike(mover, "spin", hurl, [(0, 22), (4, 34), (8, 54), (12, 78), (16, 96), (20, 110), (25, 122), (34, 130)],
                   [(0, 20, -20, 0, 0), (4, 4, -62, 0, 0), (8, -5, -58, 0, 0), (13, -8, -42, 0, 0), (17, -7, -24, 0, 0), (21, -4, 14, 0, 0), (25, 0, 56, 0, 0), (29, 6, 70, 0, 0), (34, 12, 60, 0, 0)],
                   fight, (70, 0.0, 0.0), advance=(0.0, 1), enter=4, leave=25, settled=0.45, gaze=0.0, wide=-1, around=(0.46, 0.42),
                   coil=[(0, 0, 0), (3, -8, -22), (7, 16, -10), (13, 20, 4), (19, 10, 8), (24, 4, 14), (34, 0, 4)],
                   weight=[(0, 0.02, 0), (6, 0.12, 6), (18, 0.12, 6), (34, 0.02, 0)])
    warrior_skills(mover, rest, right, left, fight, sledge)
    motion.struck(mover, plain, right, left)
    mm.roll(arm, body, fists)


def leap(start, top, land, height):
    """Height of a jump at a frame: up and down as a thrown stone, with the top at its own frame."""
    def at(frame):
        if not start < frame < land:
            return 0.0
        half = top - start if frame < top else land - top
        return height * (1 - ((frame - top) / half) ** 2)
    return at


def rested(mover, ready, plain, rest, skid, held, carry):
    """Between the fights the steel lies on the right shoulder, with the left foot ahead, as the old masters of the two-handed sword rested it: the bones
    take the weight and the two hands only hang from the handle. First cuts leave from there."""
    k = mover.size
    turn = lambda *angles: motion.rot(*angles).to_quaternion()
    feet = {"r": (0.185, -0.190, -38, 20), "l": (-0.165, 0.150, 6, 10)}
    ground = {s: (x * k, y * k, *more) for s, (x, y, *more) in feet.items()}
    life = library.fit(library.read("algoz", BODIES["algoz"]["height"])["standing_relax"], mover)
    first, last = 40, 520
    # Once in the loop the shoulder throws the steel a little up and takes it again in a better place.
    toss = lambda share, late=0.0: math.exp(-(((share - 0.60) * (last - first) - late) / 7.0) ** 2)

    def arms(share):
        breath = motion.wave(share, 0.2, 3)
        x, y, z, far, yaw, pitch, roll = LAID
        up = toss(share, 9)
        return {"carry": (x, y, z + 0.035 * up, far, yaw, pitch + 0.7 * breath - 5.0 * up, roll), "both": (1.0, 0, 0)}
    stance = library.Stance(turn(-1, 0, -9), turn(-2, 3, -10), turn(4, 0, 6), {}, Vector((0.015, -0.01, -0.045)) * k, {})
    stood = library.still(mover, "shoulder", life, first, last, ground, 60, around=stance, led=arms, sunk=lambda share: 0.028 * (toss(share) - 0.5 * toss(share, 14)))
    r, l = feet["r"], feet["l"]
    ends = {"base": (0.015, -0.01, 0.045), "hips": (-1, 0, -9), "spine": (-1, 3, -1), "head": (6, -3, 16), "carry": LAID, "both": (1.0, 0, 0)}
    # the end of a run, with the steel always on the shoulder
    motion.act(mover, "stop_shoulder", {
        0: {**skid, "both": (0.0, 0, 0)}, 4: {**{b: v for b, v in held.items() if b != "blade_r"}, "carry": carry(20), "both": (0.0, 0, 0)},
        10: {"base": (0.01, -0.03, 0.10), "hips": (0, 0, 0), "spine": (-4, 1, -8), "head": (4, 0, 8), "carry": carry(26), "arm_l": (44, 10, -30), "fore_l": (70, 0, 0), "both": (0.25, 0, 0)},
        22: ends}, {
        "r": [(0, 0.120, 0.430, -4, 16, 6, 0), (4, 0.120, 0.500, -4, 0, 6, 0), (11, 0.120, 0.500, -6, 0, 8, 0), (21, r[0], r[1] + 0.22, r[2], 0, r[3], 0.03)],
        "l": [(0, -0.110, -0.330, 6, -34, 6, 0), (3, -0.110, -0.200, 8, -34, 8, 0), (12, l[0], l[1] + 0.22, l[2], 0, l[3], 0.06), (22, l[0], l[1] + 0.22, l[2], 0, l[3], 0)]}, (0.22, 4), 0.5)
    library.settle(mover, "stop_shoulder", stood, 12)
    # From the guard to the shoulder: the legs throw it up, it passes the head and falls on the plate, and the knees take the weight.
    lying = mover.lifted(ends)
    a, b = ready[4]["r"], ready[4]["l"]
    motion.act(mover, "hoist", {
        0: rest,
        8: {"base": (0.005, 0.0, 0.125), "hips": (-3, 0, -6), "spine": (-7, 0, -4), "head": (6, 0, 8), "blade": (-20, 0.42, 1.16, 6, 58, 0)},
        18: {"base": (0.01, 0.0, 0.035), "hips": (1, 0, -8), "spine": (3, 2, -8), "head": (0, 0, 12), "blade": (-24, 0.44, 1.60, 4, 96, 0)},
        27: {"base": (0.015, -0.01, 0.075), "hips": (-2, 0, -9), "spine": (-4, 3, -6), "head": (6, 0, 14), "blade": lying["blade_r"]},
        40: {"base": (0.015, -0.01, 0.045), "hips": (-1, 0, -9), "spine": (-1, 3, -1), "head": (6, -3, 16), "blade": lying["blade_r"]}}, {
        "r": [(0, a[0], a[1], a[2], 0, a[3], 0), (28, a[0], a[1], a[2], 0, a[3], 0), (38, r[0], r[1], r[2], 0, r[3], 0.02)],
        "l": [(0, b[0], b[1], b[2], 0, b[3], 0), (10, b[0], b[1], b[2], 0, b[3], 0), (24, l[0], l[1], l[2], 0, l[3], 0.04), (40, l[0], l[1], l[2], 0, l[3], 0)]}, None, 0.5)
    library.settle(mover, "hoist", stood, 26)
    return (*stood[:3], {"blade_r": lying["blade_r"], "shaft": (1.0, 0, 0)})


def warrior_skills(mover, rest, right, left, fight, sledge):
    act = motion.act
    still = dict(advance=(0.0, 1))
    # Golpe Atordoante: a short leap with the steel over the head, and the whole body falls after it.
    scythe = library.fit(next(iter(library.read("scythe", BODIES["algoz"]["height"]).values())), mover)
    library.strike(mover, "skill_2", scythe, [(0, 588), (8, 602), (14, 614), (20, 632), (24, 644), (27, 651), (29, 656), (32, 660), (42, 663), (58, 664)],
                   [(0, 55, -20, 0, 0), (7, 78, -10, 0, 0), (13, 112, 0, 0, 0), (19, 142, 0, 0, 0), (23, 140, 0, 0, 0), (26, 100, 0, 0, 0.05), (28, 46, 0, 0, 0.2), (29.5, 0, 0, 0, 0.25), (31, -13, 0, 0, 0.2), (34, -4, 0, 0, 0.18), (37, -10, 0, 0, 0.16), (44, -8, 0, 0, 0.12), (58, -2, 4, 0, 0)],
                   fight, (655, 0.0, 0.20), turn=-14.0, leave=42, settled=0.6,
                   coil=[(0, 0, 0), (10, -6, -10), (18, -14, -24), (23, -4, -26), (27, 10, -6), (30, 10, 8), (42, 6, 6), (58, 0, 0)], rise=leap(12, 20, 28, 0.55), tuck=(0.16, 0.24),
                   weight=[(0, 0.02, 0), (10, 0.16, 8), (14, 0.02, -4), (24, 0.0, -4), (30, 0.20, 18), (40, 0.17, 14), (58, 0.02, 0)], drop=0.1, **still)
    # Empalar: the whole body behind the point, then the legs and the back lift who is on the steel and throw him over the front.
    driven = {"base": (-0.02, 0.27, 0.27), "hips": (-8, 0, 14), "spine": (-18, 0, 12), "head": (14, 0, -24), "blade": (-3, 0.78, 1.36, 0, 4, 90)}
    pulled = {"base": (0.04, -0.13, 0.17), "hips": (2, 0, -30), "spine": (0, -4, -36), "head": (0, 0, 62), "blade": (-68, 0.42, 1.22, -44, 6, 90)}
    planted = {"l": [(0, *left, 0), (7, *left, 0), (15, -0.170, 0.680, 4, 0, 8, 0.10)], "r": [(0, *right, 0), (9, *right, 0), (17, 0.200, -0.200, -30, -30, 14, 0)]}
    act(mover, "skill_3", {
        0: rest, 9: pulled,
        13: {"base": (0.01, 0.06, 0.23), "hips": (-4, 0, -8), "spine": (-10, 0, -12), "head": (8, 0, 20), "blade": (-34, 0.46, 1.30, -20, 4, 90)},
        17: driven,
        22: {**driven, "base": (-0.02, 0.28, 0.28), "blade": (-3, 0.79, 1.37, 0, 6, 90)},
        29: {"base": (0.0, 0.22, 0.25), "hips": (-6, 0, 6), "spine": (-14, 0, 6), "head": (14, 0, -10), "blade": (-2, 0.68, 1.34, 0, 20, 50)},
        39: {"base": (0.0, 0.20, 0.16), "hips": (4, 0, 0), "spine": (8, 0, 0), "head": (6, 0, 0), "blade": (0, 0.50, 1.64, 0, 60, 0)},
        49: {"base": (0.0, 0.19, 0.155), "hips": (5, 0, 0), "spine": (11, 0, 0), "head": (7, 0, 0), "blade": (0, 0.47, 1.68, 0, 65, 0)},
        55: {"base": (0.02, 0.16, 0.17), "hips": (4, 0, -8), "spine": (14, 0, -10), "head": (2, 0, 16), "blade": (-8, 0.42, 1.74, -10, 82, 0)},
        62: {"base": (0.0, 0.25, 0.21), "hips": (-9, 0, 8), "spine": (-20, 0, 8), "head": (18, 0, -14), "blade": (4, 0.72, 1.46, 6, 18, 0)},
        66: {"base": (-0.01, 0.27, 0.25), "hips": (-10, 0, 12), "spine": (-26, 0, 14), "head": (22, 0, -24), "blade": (12, 0.70, 1.10, 18, -10, 0)},
        74: {"base": (-0.01, 0.24, 0.23), "hips": (-9, 0, 12), "spine": (-23, 0, 14), "head": (20, 0, -24), "blade": (12, 0.67, 1.06, 18, -12, 0)},
        90: rest}, {
        "l": [*planted["l"], (75, -0.170, 0.680, 4, 0, 8, 0), (89, *left, 0.05)],
        "r": [*planted["r"], (28, 0.200, -0.200, -30, -26, 14, 0), (39, 0.200, -0.200, -34, 0, 20, 0), (54, 0.200, -0.200, -34, 0, 20, 0), (63, 0.200, -0.200, -30, -26, 14, 0), (75, 0.200, -0.200, -30, -26, 14, 0), (87, *right, 0)]}, None, 0.6)
    # The same thrust on whoever is too heavy for the arms: the steel goes deeper, turns inside and comes out.
    thrust = library.fit(next(iter(library.read("thrust", BODIES["algoz"]["height"]).values())), mover)
    library.strike(mover, "skill_3_heavy", thrust, [(0, 2), (6, 12), (10, 20), (13, 27), (17, 38), (24, 48), (36, 60), (41, 71), (48, 84), (62, 96)],
                   [(0, 6, 0, 0, -0.05), (9, 2, 0, 0, -0.24), (12, 2, 0, 0, -0.12), (17, 4, 0, 0, 0.10), (24, 5, 0, 10, 0.06), (30, 7, 0, 75, 0.12), (36, 7, 0, 80, 0.12), (42, 6, 0, 50, 0), (50, 4, 0, 10, 0), (62, 6, 0, 0, 0)],
                   fight, (44, 0.0, 0.20), turn=-55.0, leave=48, settled=0.6, wide=1, **still)
    # Queda da Coroa: the steel is offered to the sky, the legs sink, and he falls from there with all of it.
    library.strike(mover, "skill_4", sledge, [(0, 252), (14, 266), (22, 271), (30, 273), (40, 276), (54, 280), (59, 287), (62, 294), (65, 302), (70, 308), (88, 318), (112, 326)],
                   [(0, 60, -20, 0, 0), (12, 82, 0, 0, 0), (22, 88, 0, 0, 0.05), (28, 92, 0, 0, 0.05), (36, 120, 0, 0, 0), (50, 144, -10, 0, 0), (57, 130, -6, 0, 0), (61, 72, 0, 0, 0.05), (64.5, 0, 0, 0, 0.1), (66.5, -13, 0, 0, 0.1), (70, -4, 0, 0, 0.1), (74, -10, 0, 0, 0.1), (90, -8, 0, 0, 0.1), (112, -2, 4, 0, 0)],
                   fight, (300, 0.0, 0.20), leave=90, settled=0.6, enter=10,
                   coil=[(0, 0, 0), (22, 0, -4), (33, -14, -26), (44, -10, -28), (53, -6, -30), (58, 10, -14), (63, 14, 8), (70, 8, 12), (90, 5, 8), (112, 0, 0)], rise=leap(36, 50, 64, 2.3), tuck=(0.36, 0.18),
                   weight=[(0, 0.02, 0), (22, 0.0, -4), (33, 0.30, 14), (38, 0.0, -6), (50, 0.0, -10), (60, 0.0, 4), (66, 0.10, 6), (88, 0.08, 4), (112, 0.02, 0)], **still)


def glove(mm):
    """The two gloves of the Lutador, turned as his hands are in the skin and with the wrist at the origin."""
    mover, arm, body = build(mm, "fighter")
    turns = {s: motion.STRAIGHT["hand_" + s].transposed().to_4x4() for s in "rl"}
    import gear
    gear.weapon("fists", {"Right": turns["r"], "Left": turns["l"]})


def necromancer(mm):
    """The look leads the spell: head high, the chest still, the staff beside him and the left hand free."""
    mover, arm, body = build(mm, "necromancer")
    casting.tuck(mover)
    act = monsters.act
    ready = ((0.0, -0.010, 0.040), (0.016, 0.006), (0, 0, 6, 1, 0, 4), (1, 0, -10, 5), {"r": (0.165, 0.095, -4, 12), "l": (-0.150, -0.150, 26, 18)})
    relaxed = ((0.020, -0.005, 0.026), (0.010, 0.004), (0, 2.0, 4, 1, -1, -2), (1, 0, -2, 12), {"r": (0.120, -0.02, -14, 6), "l": (-0.130, 0.045, 12, 6)})
    upright = (-50, 0.42, 1.32, 0, 90, 0)
    waiting = {"arm_l": (14, 20, -16), "fore_l": (62, 0, -10), "hand_l": (-14, 0, 0)}
    guard = {"blade_r": upright, **waiting}
    loose = {"arm_r": (-3, -13, 8), "fore_r": (16, 0, 0), "hand_r": STILL, "arm_l": (-3, 14, -8), "fore_l": (18, 0, 0), "hand_l": STILL}

    def walking(t):
        # the staff goes ahead with the left foot and stays on the ground while he passes it
        s = motion.wave(t, 0.06)
        return {"blade_r": (-60 - 4 * s, 0.44, 1.34 + 0.03 * s, 0, 86 - 7 * s, 0), "arm_l": (10 - 7 * s, 20, -14), "fore_l": (52, 0, -10), "hand_l": (-10, 0, 0)}

    def running(t):
        s = motion.wave(t, 0.1)
        return {"blade_r": (-82 - 6 * s, 0.44, 1.02 + 0.02 * s, -16, 34 + 4 * s, 0), "arm_l": (-24 - 9 * s, 26, -6), "fore_l": (34, 0, 0), "hand_l": (-10, 0, 0)}
    steps(mover, guard, loose, ready, relaxed, walking, running)
    rest = motion.first(ready, guard, 2.0, 0.3)
    plain = mover.settled(rest)
    held = {bone: value for bone, value in plain.items() if bone[:3] in ("arm", "for", "han", "gri")}
    back = reached(mover, (-2, 0, 0), blade_r=(-60, 0.30, 1.64, 0, 100, 0))
    back = {**back, "arm_l": (0, 14, -8), "fore_l": (24, 0, 0), "hand_l": STILL}
    ahead = {**reached(mover, (0, 0, 0), blade_r=(-52, 0.48, 1.34, -10, 80, 0)), "arm_l": (10, 18, -10), "fore_l": (44, 0, 0), "hand_l": STILL}
    change(mover, "draw", 22, relaxed, ready, {0: {**loose, **FLAT}, 9: {**back, "head": STILL}, 15: {**ahead, "head": STILL}, 22: {**held, **FLAT}}, {"r": (1, 11), "l": (9, 20)})
    change(mover, "sheathe", 26, ready, relaxed, {0: {**held, **FLAT}, 8: {**ahead, "head": STILL}, 15: {**back, "head": STILL}, 26: {**loose, **FLAT}}, {"l": (2, 13), "r": (12, 24)})
    motion.brake(mover, "stop", *braked(mover, ready, plain))
    motion.brake(mover, "stop_relax", *braked(mover, relaxed, motion.first(relaxed, loose, 1.3, 0.8)))
    lively(mover, ready, relaxed, guard, walking, running, calm="idle", steady=0.4)
    right, left = (0.165, 0.095, -4, 0, 12), (-0.150, -0.150, 26, 0, 18)

    # He rests on the staff, that stands on the ground beside him.
    k = mover.size
    takes = {("pitch" if "pitch" in name else file if file in ("spells", "rites") else "casts" if name.startswith("A person") else name): library.fit(take, mover)
             for file in ("algoz", "casts", "spells", "rites") for name, take in library.read(file, BODIES["algoz"]["height"]).items()}
    turn = lambda *angles: motion.rot(*angles).to_quaternion()
    leaning = library.Stance(turn(0, 2.5, 8), turn(-3, 3.0, 2), turn(-1, 0, -8), {}, Vector((0.022, -0.005, -0.048)) * k, {})
    bpy.data.actions.remove(bpy.data.actions["idle"])
    fight = casting.rest(mover, "idle", takes["standing_relax"], 40, 520, {s: (x * k, y * k, way, out) for s, (x, y, way, out) in ready[4].items()}, leaning,
                         (0.420, 0.43, 0.0), (0.355, 0.345, 1.31))
    library.settle(mover, "draw", fight, 14)
    library.settle(mover, "sheathe", fight, 0, 8)
    library.settle(mover, "stop", fight, 11)
    # The staff is a rod: the hips go first, the chest after them, the hand over the shoulder, and the point throws the orb.
    r, l = [tuple(v * k if i < 2 else v for i, v in enumerate(foot)) for foot in (right, left)]
    casting.throw(mover, "attack_1", takes["pitch"], [(0, 84), (4, 90), (7, 96), (10, 101), (13, 107), (15, 111), (17, 115), (20, 120), (25, 126), (42, 150)],
[(0, 88, 0), (4, 128, 22), (8, 146, 6), (11, 146, 0), (13, 130, 0), (14, 98, 0), (15, 58, 2), (16, 26, 5), (17, 6, 9), (19, -11, 16), (22, -13, 20), (27, 4, 20), (42, 60, 0)], fight, {
                      "l": [(0, *l, 0), (3, *l, 0), (11, l[0], 0.300, 4, 0, 12, 0.05), (13, l[0], 0.310, 4, 0, 12, 0), (27, l[0], 0.310, 4, 0, 12, 0), (40, *l, 0.03), (42, *l, 0)],
                      "r": [(0, *r, 0), (10, *r, 0), (17, r[0], r[1], 4, -30, 8, 0), (27, r[0], r[1], 4, -24, 8, 0), (38, *r, 0), (42, *r, 0)]},
                  hips=(0.45, 0.45), chest=(0.50, 0.30), travel=[(0, 0.0, -0.01, 0.03), (6, 0.03, -0.09, 0.07), (11, 0.02, 0.02, 0.08), (15, -0.01, 0.13, 0.12), (20, -0.02, 0.17, 0.15), (27, -0.01, 0.14, 0.11), (34, 0.0, 0.05, 0.02), (42, 0.0, 0.0, 0.03)],
                  bow=[(0, 0), (12, 0), (16, -12), (21, -26), (28, -20), (42, 0)], enter=6, leave=24, gaze=0.85, free=0.55)
    spells = takes["spells"]
    foot = lambda s, *keys: [(f, *((r if s == "r" else l) if not spot else (spot[0] * k, spot[1] * k, *spot[2:])), lift) for f, spot, lift in keys]
    # The free hand closes on a soul far away, and the whole body pulls it out.
    casting.throw(mover, "attack_2", spells, [(0, 14), (4, 26), (9, 44), (12, 60), (14, 68), (18, 82), (23, 92), (36, 120)], [(0, 88, 0), (9, 82, -6), (12, 82, -6), (18, 97, 0), (24, 97, 0), (36, 88, 0)], fight, {
                      "l": foot("l", (0, None, 0), (3, None, 0), (9, (-0.150, 0.320, 6, 0, 12), 0.05), (11, (-0.150, 0.330, 6, 0, 12), 0), (25, (-0.150, 0.330, 6, 0, 12), 0), (34, None, 0.04), (36, None, 0)),
                      "r": foot("r", (0, None, 0), (36, None, 0))},
                  hips=(0.7, 0.7), chest=(0.75, 0.6), travel=[(0, 0.0, 0.0, 0.03), (5, 0.0, 0.03, 0.05), (11, 0.0, 0.14, 0.09), (14, 0.01, 0.06, 0.10), (19, 0.02, -0.13, 0.12), (25, 0.02, -0.10, 0.09), (36, 0.0, 0.0, 0.03)],
                  bow=[(0, 0), (11, 4), (18, -34), (24, -32), (36, 0)], enter=6, leave=22, gaze=0.8, hand=[(0, 0.36, 0.35, 1.31), (9, 0.37, 0.40, 1.30), (13, 0.37, 0.36, 1.30), (19, 0.37, 0.26, 1.30), (25, 0.37, 0.28, 1.30), (36, 0.36, 0.35, 1.31)])
    # The staff goes up and its end falls on the ground with the weight of a long step: the seal opens there.
    casting.throw(mover, "attack_3", spells, [(0, 186), (5, 198), (10, 212), (14, 226), (18, 243), (23, 252), (31, 262), (43, 280)], [(0, 88, 0), (8, 96, 0), (14, 100, 0), (18, 98, 0), (24, 98, 0), (43, 88, 0)], fight, {
                      "r": foot("r", (0, None, 0), (4, None, 0), (11, (0.150, 0.160, -6, -8, 10), 0.16), (17, (0.150, 0.420, -4, 0, 10), 0), (31, (0.150, 0.420, -4, 0, 10), 0), (41, None, 0.04), (43, None, 0)),
                      "l": foot("l", (0, None, 0), (12, None, 0), (18, (-0.150, -0.150, 26, -24, 14), 0), (31, (-0.150, -0.150, 26, -20, 14), 0), (40, None, 0), (43, None, 0))},
                  hips=(0.6, 0.6), chest=(0.6, 0.6), travel=[(0, 0.0, 0.0, 0.03), (6, -0.02, -0.03, 0.05), (12, -0.02, 0.02, 0.02), (18, 0.0, 0.17, 0.16), (22, 0.0, 0.18, 0.18), (30, 0.0, 0.16, 0.14), (43, 0.0, 0.0, 0.03)],
                  bow=[(0, 0), (10, 0), (14, -12), (18, -16), (22, -18), (30, -14), (43, 0)], enter=6, leave=28, gaze=0.7, near=True, hand=[(0, 0.14, 0.34, 1.31), (6, 0.16, 0.32, 1.46), (11, 0.14, 0.34, 1.72), (14, 0.12, 0.38, 1.70), (18, 0.12, 0.42, 1.26), (21, 0.12, 0.42, 1.22), (29, 0.13, 0.38, 1.27), (43, 0.14, 0.34, 1.31)])
    # A wide sweep over the front, and three souls leave the point in a spiral.
    casting.throw(mover, "attack_4", spells, [(0, 412), (5, 426), (9, 436), (12, 446), (14, 452), (16, 458), (20, 470), (26, 486), (38, 505)],
                  [(0, 88, 0), (4, 70, -50), (9, 45, -120), (12, 40, -100), (14, 34, -50), (16, 28, 0), (18, 22, 40), (22, 22, 70), (28, 45, 50), (38, 70, 0)], fight, {
                      "l": foot("l", (0, None, 0), (4, None, 0), (12, (-0.160, 0.300, 14, 0, 12), 0.05), (14, (-0.160, 0.310, 14, 0, 12), 0), (26, (-0.160, 0.310, 14, 0, 12), 0), (36, None, 0.04), (38, None, 0)),
                      "r": foot("r", (0, None, 0), (11, None, 0), (17, (0.165, 0.095, 6, -26, 8), 0), (26, (0.165, 0.095, 6, -20, 8), 0), (35, None, 0), (38, None, 0))},
                  hips=(0.7, 0.7), chest=(0.7, 0.6), travel=[(0, 0.0, 0.0, 0.03), (7, 0.05, -0.06, 0.09), (12, 0.03, 0.02, 0.09), (16, -0.02, 0.11, 0.09), (21, -0.04, 0.13, 0.10), (28, -0.02, 0.09, 0.07), (38, 0.0, 0.0, 0.03)],
                  enter=6, leave=24, gaze=0.8, free=0.3)
    # The staff and the free hand rise to the sky, everything waits, and he falls behind it: the dead answer.
    casting.throw(mover, "spin", spells, [(0, 552), (6, 566), (13, 588), (18, 606), (21, 616), (24, 630), (26, 638), (30, 650), (38, 662), (46, 680), (60, 712)], [(0, 88, 0), (14, 94, 0), (21, 97, 0), (26, 92, 0), (40, 92, 0), (60, 88, 0)], fight, {
                      "r": foot("r", (0, None, 0), (22, None, 0), (28, (0.175, 0.095, -10, -20, 20), 0), (40, (0.175, 0.095, -10, -20, 20), 0), (52, None, 0), (60, None, 0)),
                      "l": foot("l", (0, None, 0), (19, None, 0), (24, (-0.170, 0.200, 16, 0, 18), 0.06), (26, (-0.170, 0.260, 16, 0, 18), 0), (42, (-0.170, 0.260, 16, 0, 18), 0), (56, None, 0.05), (60, None, 0))},
                  hips=(1, 1), chest=(1, 1), turn=-32.0, calm=0.62, travel=[(0, 0.0, 0.0, 0.03), (8, 0.0, -0.02, 0.07), (18, 0.0, -0.03, 0.0), (22, 0.0, -0.02, 0.0), (26, 0.0, 0.06, 0.22), (30, 0.0, 0.05, 0.26), (40, 0.0, 0.05, 0.23), (60, 0.0, 0.0, 0.03)],
                  enter=8, leave=42, gaze=0.7,
                  near=True, hand=[(0, 0.14, 0.34, 1.31), (8, 0.10, 0.36, 1.52), (17, 0.08, 0.34, 1.88), (22, 0.08, 0.34, 1.90), (26, 0.10, 0.42, 1.24), (29, 0.10, 0.42, 1.18), (42, 0.12, 0.40, 1.22), (60, 0.14, 0.34, 1.31)])
    # Cortejo: the free hand goes into the ground, closes, and drags the dead out of it with the back.
    rites = takes["rites"]
    casting.throw(mover, "skill_2", rites, [(0, 14), (6, 38), (12, 60), (17, 72), (22, 80), (27, 94), (33, 112), (40, 132), (46, 146), (56, 160)], [(0, 88, 0), (12, 84, -4), (22, 84, -4), (36, 94, 0), (56, 88, 0)], fight, {
                      "l": foot("l", (0, None, 0), (4, None, 0), (11, (-0.170, 0.230, 14, 0, 18), 0.05), (13, (-0.170, 0.240, 14, 0, 18), 0), (42, (-0.170, 0.240, 14, 0, 18), 0), (54, None, 0.04), (56, None, 0)),
                      "r": foot("r", (0, None, 0), (6, None, 0), (14, (0.165, 0.060, -8, -26, 14), 0), (26, (0.165, 0.060, -8, -26, 14), 0), (36, None, 0), (56, None, 0))},
                  hips=(0.8, 0.8), chest=(0.85, 0.7), travel=[(0, 0.0, 0.0, 0.03), (7, 0.0, 0.05, 0.14), (15, 0.0, 0.10, 0.34), (21, 0.0, 0.09, 0.35), (30, 0.0, 0.05, 0.16), (38, 0.0, 0.02, 0.05), (56, 0.0, 0.0, 0.03)],
                  enter=6, leave=40, gaze=0.6, near=True, hand=[(0, 0.14, 0.34, 1.31), (8, 0.19, 0.35, 1.20), (16, 0.24, 0.35, 1.04), (22, 0.24, 0.35, 1.03), (32, 0.18, 0.35, 1.24), (40, 0.14, 0.34, 1.34), (56, 0.14, 0.34, 1.31)])
    # Espinhaco: the point of the staff goes into the ground and the whole body rips it open to the front.
    casting.throw(mover, "skill_3", rites, [(0, 306), (6, 300), (12, 294), (16, 287), (19, 278), (22, 267), (25, 261), (34, 257), (46, 252), (62, 246)], [(0, 88, 0), (5, 50, 0), (11, -40, 0), (17, -46, 0), (20, -10, 0), (23, 32, 0), (27, 46, 0), (38, 48, 0), (62, 88, 0)], fight, {
                      "r": foot("r", (0, None, 0), (14, None, 0), (21, (0.150, 0.420, -4, 0, 10), 0.09), (23, (0.150, 0.440, -4, 0, 10), 0), (42, (0.150, 0.440, -4, 0, 10), 0), (58, None, 0.05), (62, None, 0)),
                      "l": foot("l", (0, None, 0), (18, None, 0), (24, (-0.150, -0.150, 26, -28, 14), 0), (42, (-0.150, -0.150, 26, -22, 14), 0), (56, None, 0), (62, None, 0))},
                  hips=(0.6, 0.6), chest=(0.6, 0.5), travel=[(0, 0.0, 0.0, 0.03), (7, 0.0, -0.06, 0.14), (13, 0.0, -0.04, 0.26), (17, 0.0, 0.0, 0.26), (22, 0.0, 0.19, 0.16), (27, 0.0, 0.21, 0.12), (40, 0.0, 0.17, 0.10), (62, 0.0, 0.0, 0.03)],
                  enter=7, leave=42, gaze=0.8)
    # O Rei Enterrado: he opens the arms and holds the weight of the giant up, trembling. Both fall together.
    casting.throw(mover, "skill_4", rites, [(0, 520), (8, 492), (18, 464), (28, 446), (48, 436), (62, 426), (68, 416), (73, 384), (77, 356), (81, 344), (92, 338), (112, 330)],
                  [(0, 88, 0), (18, 92, 0), (30, 96, 0), (64, 100, 0), (70, 100, 0), (76, 90, 0), (92, 90, 0), (112, 88, 0)], fight, {
                      "r": foot("r", (0, None, 0), (8, None, 0), (16, (0.210, 0.060, -8, 0, 20), 0.04), (18, (0.210, 0.060, -8, 0, 20), 0), (92, (0.210, 0.060, -8, 0, 20), 0), (108, None, 0.03), (112, None, 0)),
                      "l": foot("l", (0, None, 0), (68, None, 0), (75, (-0.170, 0.240, 16, 0, 18), 0.09), (77, (-0.170, 0.280, 16, 0, 18), 0), (94, (-0.170, 0.280, 16, 0, 18), 0), (110, None, 0.04), (112, None, 0))},
                  hips=(0.7, 0.7), chest=(0.8, 0.7), travel=[(0, 0.0, 0.0, 0.03), (10, 0.0, 0.0, 0.10), (28, 0.0, -0.05, 0.03), (64, 0.0, -0.07, 0.02), (70, 0.0, -0.04, 0.02), (76, 0.0, 0.09, 0.24), (82, 0.0, 0.09, 0.28), (94, 0.0, 0.07, 0.22), (112, 0.0, 0.0, 0.03)],
                  bow=[(0, 0), (14, -20), (28, -42), (66, -48), (70, -40), (76, 14), (81, 30), (94, 20), (112, 0)],
                  enter=10, leave=92, gaze=0.6, near=True, hand=[(0, 0.14, 0.34, 1.31), (12, 0.10, 0.36, 1.50), (28, 0.08, 0.34, 1.86), (66, 0.08, 0.34, 1.90), (70, 0.08, 0.34, 1.90), (76, 0.10, 0.42, 1.24), (81, 0.10, 0.42, 1.18), (94, 0.12, 0.40, 1.22), (112, 0.14, 0.34, 1.31)])
    motion.struck(mover, plain, right, left, act)
    glide(mover, rest, right, left)
    library.settle(mover, "dodge", fight, 21)
    return arm


def bellringer(mm):
    """Blind, and calm because she hears everything: the staff stands beside her, the free hand waits open, and the blows are the ones of somebody
    that rings a heavy bell, with the weight of the hips behind the shaft."""
    mover, arm, body = build(mm, "bellringer")
    necromancer_staff, casting.STAFF = casting.STAFF, 1.16
    casting.tuck(mover)
    mover.handle = 0.30
    act = monsters.act
    ready = ((0.0, -0.010, 0.036), (0.014, 0.006), (0, 0, 8, 0, 0, 2), (4, 0, -10, 5), {"r": (0.135, 0.085, -6, 8), "l": (-0.125, -0.130, 22, 12)})
    relaxed = ((0.016, -0.005, 0.022), (0.010, 0.004), (0, 2.0, 3, 0, -1, -2), (6, 0, -2, 9), {"r": (0.100, -0.02, -10, 4), "l": (-0.110, 0.040, 10, 4)})
    upright = (-52, 0.32, 1.15, 0, 90, 0)
    # the open hand feels the air ahead of her
    waiting = {"arm_l": (16, 16, -14), "fore_l": (56, 0, -8), "hand_l": (-12, 0, 0)}
    guard = {"blade_r": upright, **waiting}
    loose = {"arm_r": (-2, -10, 6), "fore_r": (16, 0, 0), "hand_r": STILL, "arm_l": (-2, 11, -6), "fore_l": (18, 0, 0), "hand_l": STILL}

    def walking(t):
        # the staff goes ahead with the left foot, as the stick of a blind woman, and stays on the ground while she passes it
        s = motion.wave(t, 0.06)
        return {"blade_r": (-58 - 4 * s, 0.33, 1.16 + 0.03 * s, 0, 86 - 7 * s, 0), "arm_l": (8 - 8 * s, 14, -10), "fore_l": (36, 0, -6), "hand_l": (-8, 0, 0)}

    def running(t):
        s = motion.wave(t, 0.1)
        return {"blade_r": (-70 - 5 * s, 0.31, 1.00 + 0.02 * s, -6, 14 + 4 * s, 0), "arm_l": (-14 - 16 * s, 18, -4), "fore_l": (58, 0, 0), "hand_l": (-8, 0, 0)}
    steps(mover, guard, loose, ready, relaxed, walking, running)
    rest = motion.first(ready, guard, 2.0, 0.3)
    plain = mover.settled(rest)
    held = {bone: value for bone, value in plain.items() if bone[:3] in ("arm", "for", "han", "gri")}
    back = reached(mover, (-2, 0, 0), blade_r=(-60, 0.25, 1.42, 0, 100, 0))
    back = {**back, "arm_l": (0, 11, -6), "fore_l": (24, 0, 0), "hand_l": STILL}
    ahead = {**reached(mover, (0, 0, 0), blade_r=(-52, 0.35, 1.18, -10, 80, 0)), "arm_l": (10, 14, -10), "fore_l": (44, 0, 0), "hand_l": STILL}
    change(mover, "draw", 22, relaxed, ready, {0: {**loose, **FLAT}, 9: {**back, "head": STILL}, 15: {**ahead, "head": STILL}, 22: {**held, **FLAT}}, {"r": (1, 11), "l": (9, 20)})
    change(mover, "sheathe", 26, ready, relaxed, {0: {**held, **FLAT}, 8: {**ahead, "head": STILL}, 15: {**back, "head": STILL}, 26: {**loose, **FLAT}}, {"l": (2, 13), "r": (12, 24)})
    motion.brake(mover, "stop", *braked(mover, ready, plain))
    motion.brake(mover, "stop_relax", *braked(mover, relaxed, motion.first(relaxed, loose, 1.3, 0.8)))
    lively(mover, ready, relaxed, guard, walking, running, calm="idle", steady=0.4)
    right, left = (0.135, 0.085, -6, 0, 8), (-0.125, -0.130, 22, 0, 12)

    k = mover.size
    takes = {file: library.fit(next(iter(library.read(file, BODIES["algoz"]["height"]).values())), mover) for file in ("bell", "reap")}
    calm = library.fit(library.read("algoz", BODIES["algoz"]["height"])["standing_relax"], mover)
    turn = lambda *angles: motion.rot(*angles).to_quaternion()
    leaning = library.Stance(turn(0, 2.5, 8), turn(-1, 3.0, 2), turn(3, 0, -8), {}, Vector((0.022, -0.005, -0.040)) * k, {})
    bpy.data.actions.remove(bpy.data.actions["idle"])
    fight = casting.rest(mover, "idle", calm, 40, 520, {s: (x * k, y * k, way, out) for s, (x, y, way, out) in ready[4].items()}, leaning,
                         (0.330, 0.300, 0.0), (0.285, 0.232, 1.145))
    library.settle(mover, "draw", fight, 14)
    library.settle(mover, "sheathe", fight, 0, 8)
    library.settle(mover, "stop", fight, 11)

    # The first toll: the bell comes around from her left with both hands on the shaft, the hips before it.
    swing = library.mirrored(takes["reap"])
    first = library.strike(mover, "attack_1", swing, [(0, 196), (6, 210), (9, 220), (12, 233), (15, 248), (18, 259), (24, 265), (38, 268)],
                           [(0, 70, 30, 0, 0), (4, 48, 90, 0, 0.03), (7, 34, 128, 0, 0.05), (9, 28, 134, 0, 0.06), (11, 20, 112, 0, 0.09), (13, 8, 66, 0, 0.14), (14, 4, 34, 0, 0.18), (15, 0, 0, 0, 0.2), (16, 0, -36, 0, 0.18),
                            (18, 4, -80, 0, 0.12), (21, 14, -112, 0, 0.05), (25, 26, -126, 0, 0), (30, 36, -120, 0, 0), (38, 44, -106, 0, 0)],
                           fight, (247, 0.0, 0.06), advance=(0.4, 13), enter=4, leave=27, settled=0.45, wide=1, steps={"r": (3, 12), "l": (15, 24)},
                           coil=[(0, 0, 0), (5, 12, 12), (8, 14, 18), (10, -2, 16), (12, -16, 6), (14, -22, -8), (17, -18, -18), (22, -10, -18), (30, -6, -10), (38, -2, -4)],
                           weight=[(0, 0.02, 0), (7, 0.08, -4), (11, 0.08, 2), (15, 0.15, 12), (20, 0.15, 14), (27, 0.10, 8), (38, 0.04, 0)], drop=0.10)
    # The second comes back by the other side, from under and up, as the clapper that answers.
    second = library.strike(mover, "attack_2", swing, [(0, 264), (6, 268), (9, 276), (12, 289), (15, 302), (18, 313), (24, 322), (38, 326)],
                            [(0, 26, -124, 0, 0), (6, 4, -140, 0, 0.04), (9, -10, -132, 0, 0.07), (11, -14, -106, 0, 0.1), (13, -8, -62, 0, 0.14), (14, 0, -32, 0, 0.18), (15, 10, 0, 0, 0.2), (16, 22, 32, 0, 0.18), (18, 42, 72, 0, 0.12), (21, 62, 96, 0, 0.05), (26, 74, 90, 0, 0), (38, 80, 50, 0, 0)],
                            fight, (290, 0.0, 0.06), advance=(0.4, 13), enter=4, leave=28, settled=0.5, begin=first, wide=-1, steps={"l": (3, 12), "r": (15, 24)},
                            coil=[(0, 0, 0), (5, -8, -10), (8, -8, -16), (10, 6, -12), (12, 18, -2), (14, 22, 10), (17, 18, 20), (22, 12, 18), (30, 6, 10), (38, 0, 4)],
                            weight=[(0, 0.13, 10), (7, 0.17, 12), (11, 0.14, 10), (15, 0.08, 4), (21, 0.04, -2), (28, 0.04, 0), (38, 0.02, 0)])
    # The great toll: the staff goes over the head, waits there, and the whole body falls with the bell.
    library.strike(mover, "attack_3", takes["bell"], [(0, 300), (5, 312), (10, 323), (15, 333), (18, 339), (20, 346), (22, 356), (24, 372), (27, 388), (33, 396), (40, 404), (50, 414)],
                   [(0, 78, 40, 0, 0), (5, 86, 14, 0, 0), (10, 112, 0, 0, 0), (15, 134, 0, 0, 0), (17, 138, 0, 0, 0), (19, 112, 0, 0, 0.04), (20.2, 74, 0, 0, 0.12), (21.2, 36, 0, 0, 0.18), (22, 8, 0, 0, 0.2), (23.5, -10, 0, 0, 0.18), (26, -5, 0, 0, 0.16), (30, -8, 0, 0, 0.14), (50, 10, 0, 0, 0)],
                   fight, (356, 0.0, 0.16), advance=(0.4, 20), begin=second, enter=5, leave=33, settled=0.6, steps={"r": (6, 21), "l": (24, 36)},
                   coil=[(0, 0, 0), (8, -6, -10), (15, -10, -16), (18, 2, -10), (21, 10, 6), (26, 8, 8), (38, 2, 4), (50, 0, 0)],
                   weight=[(0, 0.02, 0), (10, -0.02, -8), (17, -0.02, -10), (22, 0.12, 6), (27, 0.10, 2), (36, 0.06, 0), (50, 0.02, 0)])
    # Her abilities have movements of their own (art/tripo/toll_moves.glb). r and l: where the feet stand.
    rites = library.fit(next(iter(library.read("toll", BODIES["algoz"]["height"]).values())), mover)
    r, l = [tuple(v * k if i < 2 else v for i, v in enumerate(foot)) for foot in (right, left)]
    foot = lambda s, *keys: [(f, *((r if s == "r" else l) if not spot else (spot[0] * k, spot[1] * k, *spot[2:])), lift) for f, spot, lift in keys]
    # Badalada: she gathers the staff over the hip and pushes the bell ahead with the whole step.
    library.strike(mover, "spin", rites, [(0, 10), (5, 24), (9, 38), (13, 50), (16, 62), (18, 74), (23, 86), (29, 104), (36, 122), (44, 142), (52, 160)],
                   [(0, 80, 24, 0, 0), (6, 66, 26, 0, 0), (11, 56, 14, 0, 0), (15, 34, 4, 0, 0), (18, 14, 0, 0, 0.03), (24, 9, 0, 0, 0.03), (32, 22, 4, 0, 0), (40, 48, 10, 0, 0), (52, 78, 20, 0, 0)],
                   fight, (76, 0.0, 0.14), advance=(0.0, 18), enter=5, leave=30, settled=0.8,
                   weight=[(0, 0.0, 0), (9, 0.05, -6), (13, 0.07, 0), (18, 0.10, 10), (26, 0.09, 10), (38, 0.03, 2), (52, 0.0, 0)], drop=0.10)
    # Manto de Bronze: both arms lift the weight of the bell that comes, and pull it down over everybody.
    casting.throw(mover, "skill_2", rites, [(0, 180), (5, 194), (10, 208), (14, 222), (20, 246), (26, 276), (32, 312), (37, 328), (50, 350)], [(0, 88, 0), (12, 94, 0), (26, 94, 0), (36, 88, 0), (50, 88, 0)], fight, {
                      "r": foot("r", (0, None, 0), (50, None, 0)),
                      "l": foot("l", (0, None, 0), (4, None, 0), (11, (-0.190, 0.02, 20, 0, 18), 0.05), (13, (-0.190, 0.02, 20, 0, 18), 0), (36, (-0.190, 0.02, 20, 0, 18), 0), (48, None, 0.03), (50, None, 0))},
                  hips=(0.8, 0.8), chest=(0.8, 0.8), travel=[(0, 0.0, 0.0, 0.036), (7, 0.0, 0.0, 0.06), (14, 0.0, -0.02, 0.15), (24, 0.0, -0.02, 0.16), (30, 0.0, 0.02, 0.06), (36, 0.0, 0.04, 0.17), (41, 0.0, 0.03, 0.13), (50, 0.0, -0.01, 0.036)],
                  bow=[(0, 0), (14, -8), (26, -10), (35, 14), (42, 6), (50, 0)], enter=6, leave=38, gaze=0.7, near=True,
                  hand=[(0, 0.10, 0.29, 1.145), (6, 0.10, 0.30, 1.32), (13, 0.08, 0.28, 1.62), (26, 0.08, 0.28, 1.64), (35, 0.13, 0.34, 1.08), (41, 0.12, 0.32, 1.10), (50, 0.10, 0.29, 1.145)])
    # Vigilia: one knee on the ground, the head down over the staff, and the free hand goes around as who lights the candles.
    casting.throw(mover, "skill_3", rites, [(0, 366), (5, 382), (10, 396), (16, 412), (21, 436), (27, 462), (38, 490), (44, 514), (50, 534), (56, 550), (64, 566)], [(0, 88, 0), (64, 88, 0)], fight, {
                      "r": foot("r", (0, None, 0), (3, None, 0), (10, (0.130, 0.200, -6, 0, 14), 0.05), (12, (0.130, 0.200, -6, 0, 14), 0), (46, (0.130, 0.200, -6, 0, 14), 0), (61, None, 0.03), (64, None, 0)),
                      "l": foot("l", (0, None, 0), (6, None, 0), (17, (-0.140, -0.330, 6, -62, 6), 0.02), (20, (-0.140, -0.330, 6, -62, 6), 0), (42, (-0.140, -0.330, 6, -62, 6), 0), (57, None, 0.05), (64, None, 0))},
                  hips=(0.5, 0.5), chest=(0.6, 0.6), calm=0.35, travel=[(0, 0.0, 0.0, 0.036), (8, 0.0, 0.0, 0.14), (18, 0.0, 0.0, 0.40), (22, 0.0, 0.0, 0.42), (40, 0.0, 0.0, 0.42), (50, 0.0, 0.01, 0.18), (58, 0.0, 0.0, 0.05), (64, 0.0, 0.0, 0.036)],
                  enter=6, leave=48, gaze=0.35, near=True, hand=[(0, 0.10, 0.29, 1.145), (9, 0.11, 0.30, 1.10), (19, 0.12, 0.28, 0.98), (40, 0.12, 0.28, 0.98), (52, 0.10, 0.30, 1.12), (64, 0.10, 0.29, 1.145)])
    # Ultimo Toque: the staff goes up with the whole body, everything waits, and its end falls on the ground: the hour.
    casting.throw(mover, "skill_4", rites, [(0, 596), (8, 608), (16, 620), (26, 632), (37, 645), (41, 658), (44, 670), (50, 682), (62, 700), (78, 740), (98, 780)], [(0, 88, 0), (20, 93, 0), (38, 96, 0), (44, 90, 0), (98, 88, 0)], fight, {
                      "r": foot("r", (0, None, 0), (8, None, 0), (15, (0.180, 0.060, -10, 0, 18), 0.03), (17, (0.180, 0.060, -10, 0, 18), 0), (34, (0.180, 0.060, -10, -14, 18), 0), (43, (0.180, 0.060, -10, 0, 18), 0), (76, (0.180, 0.060, -10, 0, 18), 0), (92, None, 0.03), (98, None, 0)),
                      "l": foot("l", (0, None, 0), (36, None, 0), (43, (-0.180, 0.120, 16, 0, 18), 0.07), (45, (-0.180, 0.130, 16, 0, 18), 0), (80, (-0.180, 0.130, 16, 0, 18), 0), (95, None, 0.04), (98, None, 0))},
                  hips=(0.8, 0.8), chest=(0.8, 0.8), calm=0.25, travel=[(0, 0.0, 0.0, 0.036), (10, 0.0, 0.0, 0.09), (24, 0.0, -0.02, 0.0), (37, 0.0, -0.03, -0.01), (41, 0.0, 0.02, 0.08), (44, 0.0, 0.05, 0.22), (49, 0.0, 0.05, 0.27), (64, 0.0, 0.04, 0.20), (80, 0.0, 0.02, 0.10), (98, 0.0, 0.0, 0.036)],
                  enter=8, leave=72, gaze=0.7, near=True, hand=[(0, 0.10, 0.29, 1.145), (8, 0.09, 0.30, 1.30), (24, 0.07, 0.28, 1.74), (37, 0.07, 0.26, 1.80), (41, 0.08, 0.32, 1.50), (44, 0.10, 0.36, 1.12), (49, 0.10, 0.36, 1.04), (66, 0.10, 0.34, 1.08), (98, 0.10, 0.29, 1.145)])
    motion.struck(mover, plain, right, left, act)
    glide(mover, rest, right, left)
    library.settle(mover, "dodge", fight, 21)
    casting.STAFF = necromancer_staff
    return arm


def glide(mover, rest, right, left):
    """The spectral dodge: he folds, the cloth goes ahead of him and he stands again somewhere else."""
    lean = {"base": (0.0, 0.10, 0.30), "hips": (-24, 0, 0), "spine": (-30, 0, 8), "head": (34, 0, -6), "blade_r": (-84, 0.38, 0.98, -10, 14, 0), "arm_l": (-24, 20, 0), "fore_l": (14, 0, 0), "hand_l": STILL}
    monsters.act(mover, "dodge", {0: rest, 5: lean, 17: lean, 23: {"base": (0.0, 0.0, 0.12), "hips": (-4, 0, 4), "spine": (-6, 0, 6), "head": (5, 0, -6), "blade_r": (-64, 0.44, 1.24, 0, 72, 0), "arm_l": (20, 30, -10), "fore_l": (40, 0, 0), "hand_l": (-20, 0, 0)}, 28: rest}, {
        "r": [(0, *right, 0), (4, *right, 0), (9, 0.150, -0.10, -4, -30, 10, 0.10), (18, 0.150, -0.10, -4, -30, 10, 0), (23, *right, 0.04), (28, *right, 0)],
        "l": [(0, *left, 0), (3, *left, 0), (8, -0.150, 0.20, 6, -14, 10, 0.10), (18, -0.150, 0.20, 6, -14, 10, 0), (25, *left, 0.05), (28, *left, 0)]}, advance=None)


def slide(mover, rest, right, left, low, up):
    """A dodge on the feet: the body drops, slides over the front leg and comes back to the guard."""
    monsters.act(mover, "dodge", {0: rest, 5: low, 11: low, 17: low, 22: up, 28: rest}, {
        "r": [(0, *right, 0), (2, *right, 0), (7, 0.200, 0.560, -18, 0, 16, 0.07), (17, 0.200, 0.520, -18, 0, 16, 0), (24, *right, 0.04), (28, *right, 0)],
        "l": [(0, *left, 0), (4, *left, 0), (9, -0.210, -0.420, 34, -40, 16, 0.03), (17, -0.210, -0.460, 34, -44, 16, 0), (25, *left, 0.05), (28, *left, 0)]}, advance=None)


def dart(mover, rest, right, left):
    """Ninja: she becomes a gust. One push, the body flat in the air with the blades behind, and a stop as sudden as the start."""
    push = {"base": (0.0, 0.10, 0.22), "hips": (-26, 0, 8), "spine": (-30, 0, 4), "head": (30, 0, -10), "blade_r": (-104, 0.36, 0.98, -166, -6, 0), "blade_l": (104, 0.36, 0.98, 166, -6, 0)}
    fly = {"base": (0.0, 0.16, 0.02), "hips": (-58, 0, 4), "spine": (-20, 0, 6), "head": (56, 0, -8), "blade_r": (-126, 0.34, 1.10, -172, 4, 0), "blade_l": (126, 0.34, 1.06, 172, 8, 0)}
    late = {**fly, "base": (0.0, 0.14, 0.06), "hips": (-50, 0, -4), "spine": (-20, 0, -8), "head": (50, 0, 10)}
    land = {"base": (0.0, -0.10, 0.36), "hips": (-4, 0, 24), "spine": (-22, 0, 22), "head": (16, 0, -40), "blade_r": (-50, 0.46, 0.84, -76, -8, 0), "blade_l": (88, 0.38, 1.12, 150, 12, 0)}
    up = {"base": (0.0, -0.02, 0.17), "hips": (0, 0, 26), "spine": (-12, 0, 24), "head": (8, 0, -34), "blade_r": (-36, 0.42, 0.96, -26, -14, 0), "blade_l": (86, 0.35, 1.02, 148, -6, 0)}
    monsters.act(mover, "dodge", {0: rest, 2: push, 5: fly, 10: late, 14: land, 17: land, 22: up, 28: rest}, {
        "r": [(0, *right, 0), (1, *right, 0), (5, 0.110, -0.760, 0, -78, 4, 0, 0.42), (10, 0.110, -0.560, 0, -60, 6, 0, 0.34), (13, 0.170, 0.420, -14, 0, 14, 0.02, 0.0), (18, 0.170, 0.420, -14, 0, 14, 0, 0.0), (25, *right, 0.03, 0.0), (28, *right, 0, 0.0)],
        "l": [(0, *left, 0), (2, *left, 0), (6, -0.110, -0.900, 0, -84, 4, 0, 0.26), (10, -0.110, -0.760, 4, -72, 6, 0, 0.18), (14, -0.250, -0.400, 52, -20, 26, 0, 0.0), (18, -0.250, -0.400, 52, -14, 26, 0, 0.0), (26, *left, 0.02, 0.0), (28, *left, 0, 0.0)]}, advance=None)


def algoz(mm):
    """Stands still with the arms down and lets the blow come. Then the whole weight goes behind one fist.
    The poses and the time of the blows were read by eye in a video that the owner of the game sent; it is not captured motion."""
    mover, arm, body = build(mm, "algoz")
    mover.split = True
    act = monsters.act
    ready = ((0.0, 0.0, 0.030), (0.010, 0.006), (0, 0, -6, 1, 0, -3), (-1, 0, 6, 3), {"r": (0.205, -0.090, -18, 12), "l": (-0.200, 0.110, 10, 10)})
    relaxed = ((0.030, -0.005, 0.030), (0.010, 0.004), (0, 2.5, 4, 1, -1.5, -2), (1, 0, 2, 13), {"r": (0.175, -0.070, -18, 12), "l": (-0.185, 0.060, 10, 12)})
    guard = {"arm_r": (-4, -7, 8), "fore_r": (22, 0, 0), "hand_r": STILL, "arm_l": (-2, 7, -8), "fore_l": (22, 0, 0), "hand_l": STILL}
    loose = {"arm_r": (-3, -7, 8), "fore_r": (18, 0, 0), "hand_r": STILL, "arm_l": (-3, 7, -8), "fore_l": (18, 0, 0), "hand_l": STILL}

    # standing, walking and running come from the library of Tripo (art/library.py); the blows are ours
    takes = library.read("algoz", BODIES["algoz"]["height"])
    k = mover.size
    feet = lambda spots: {s: (x * k, y * k, turn, out) for s, (x, y, turn, out) in spots.items()}
    calm = library.still(mover, "relax", takes["standing_relax"], 40, 1040, feet({"r": (0.150, 0.030, -12, 8), "l": (-0.165, 0.0, 14, 10)}), base=(0, 0, -0.014))
    alert = library.still(mover, "idle", takes["idle"], 30, 240, feet(ready[4]), 30, (0, 0, -0.017))
    library.stride(mover, ("walk", "walk_relax"), takes["walk"], 20, (60, 78), 55, motion.WALK_SPEED, 0.38, sink=0.022)
    library.stride(mover, ("run", "run_relax"), takes["run"], 12, (34, 42), 31, motion.RUN_SPEED, 0.6, sink=0.02)
    library.between(mover, "draw", 22, calm, alert, {"r": (1, 11), "l": (9, 20)})
    library.between(mover, "sheathe", 26, alert, calm, {"l": (2, 13), "r": (12, 24)})
    rest = motion.first(ready, guard, 1.4, 0.5)
    motion.brake(mover, "stop", *braked(mover, ready, rest))
    motion.brake(mover, "stop_relax", *braked(mover, relaxed, motion.first(relaxed, loose, 1.3, 0.8)))
    library.settle(mover, "stop", alert, 8)
    library.settle(mover, "stop_relax", calm, 8)
    right, left = (0.205, -0.090, -18, 0, 12), (-0.200, 0.110, 10, 0, 10)
    after = lambda foot, moved: (foot[0], foot[1] + moved, *foot[2:])
    behind_l = {"arm_l": (-34, 26, -6), "fore_l": (78, 0, 0)}
    behind_r = {"arm_r": (-34, -26, 6), "fore_r": (78, 0, 0)}
    # Cross: from the hanging arm, without a guard before it.
    hit = {"base": (-0.03, 0.12, 0.12), "hips": (-5, 0, 28), "spine": (-10, -4, 28), "head": (9, 0, -50), "arm_r": aimed(-54, 90, 40), "fore_r": (5, 0, 0), **behind_l}
    act(mover, "attack_1", {
        0: rest,
        3: {"base": (0.03, -0.03, 0.09), "hips": (-1, 0, -20), "spine": (-3, 0, -24), "head": (2, 0, 40), "arm_r": (-26, -30, 8), "fore_r": (92, 0, 0), "arm_l": (18, 24, -12), "fore_l": (52, 0, 0)},
        7: hit, 10: {**hit, "spine": (-10, -4, 31), "head": (9, 0, -53)}, 24: rest}, {
        "l": [(0, *left, 0), (6, -0.190, 0.560, 8, 0, 12, 0.03), (13, -0.190, 0.560, 8, 0, 12, 0), (24, *after(left, 0.36), 0.02)],
        "r": [(0, *right, 0), (2, *right, 0), (7, 0.190, 0.02, 2, -34, 10, 0.01), (12, 0.190, 0.02, 2, -34, 10, 0), (23, *after(right, 0.36), 0.02)]}, advance=(0.36, 7), weight=0.4)
    # Rise: he drops under the other arm and the legs lift the fist.
    act(mover, "attack_2", {
        0: rest,
        4: {"base": (-0.05, 0.03, 0.20), "hips": (-6, -4, 20), "spine": (-14, -8, 20), "head": (14, 6, -34), "arm_l": (-24, 24, -4), "fore_l": (74, 0, 0), "arm_r": (14, -26, 12), "fore_r": (58, 0, 0)},
        8: {"base": (0.02, 0.13, 0.04), "hips": (4, 0, -26), "spine": (4, 0, -26), "head": (-2, 0, 44), "arm_l": aimed(30, 100, -20), "fore_l": (72, 0, 0), **behind_r},
        11: {"base": (0.03, 0.13, 0.02), "hips": (6, 0, -30), "spine": (8, 0, -30), "head": (-6, 0, 50), "arm_l": aimed(26, 122, -20), "fore_l": (62, 0, 0), **behind_r},
        26: rest}, {
        "l": [(0, *left, 0), (3, *left, 0), (8, -0.180, 0.400, -20, -22, 10, 0.03), (13, -0.180, 0.400, -20, -26, 10, 0), (25, *after(left, 0.36), 0.03)],
        "r": [(0, *right, 0), (3, *right, 0), (8, 0.200, 0.180, -26, -8, 14, 0.03), (13, 0.200, 0.180, -26, -8, 14, 0), (24, *after(right, 0.36), 0.02)]}, advance=(0.36, 8), weight=0.4)
    # Kick: the sole goes straight through, and the arms stay down.
    act(mover, "attack_3", {
        0: rest,
        6: {"base": (-0.10, 0.05, 0.045), "hips": (6, -4, 6), "spine": (-4, 0, 4), "head": (-2, 0, -8), "arm_r": (-8, -30, 10), "fore_r": (54, 0, 0), "arm_l": (14, 30, -10), "fore_l": (56, 0, 0)},
        11: {"base": (-0.09, 0.16, 0.055), "hips": (28, -4, 16), "spine": (6, 0, 6), "head": (-28, 0, -20), "arm_r": (-30, -40, 0), "fore_r": (44, 0, 0), "arm_l": (24, 42, 0), "fore_l": (48, 0, 0)},
        14: {"base": (-0.09, 0.17, 0.055), "hips": (29, -4, 17), "spine": (6, 0, 6), "head": (-28, 0, -20), "arm_r": (-32, -42, 0), "fore_r": (42, 0, 0)},
        21: {"base": (-0.04, 0.12, 0.10), "hips": (2, 0, 2), "spine": (-10, 0, 0), "head": (6, 0, -4), "arm_r": (-8, -28, 8), "fore_r": (46, 0, 0), "arm_l": (6, 28, -8), "fore_l": (46, 0, 0)},
        33: rest}, {
        "r": [(0, *right, 0), (6, 0.120, 0.52, -4, -8, 12, 0.0, 0.56), (11, 0.060, 1.56, 0, 66, 8, 0.0, 0.84), (14, 0.060, 1.56, 0, 66, 8, 0.0, 0.83), (20, 0.140, 0.62, -6, 0, 12, 0.0, 0.36), (27, *after(right, 0.36), 0.0, 0.0), (33, *after(right, 0.36), 0)],
        "l": [(0, *left, 0), (6, -0.130, 0.28, 30, 0, 10, 0.02), (23, -0.130, 0.28, 30, 0, 10, 0), (33, *after(left, 0.36), 0.03)]}, advance=(0.36, 11), weight=0.5)
    # The heavy straight: everything goes back, waits, and arrives at once. The elbow of the other arm pays for it.
    coil = {"base": (0.04, -0.12, 0.20), "hips": (-2, 0, -34), "spine": (-6, 4, -34), "head": (4, 0, 64), "arm_r": (-40, -32, 6), "fore_r": (104, 0, 0), "arm_l": aimed(40, 62, -30), "fore_l": (40, 0, 0)}
    blow = {"base": (-0.03, 0.34, 0.27), "hips": (-8, 0, 32), "spine": (-14, -5, 30), "head": (13, 0, -56), "arm_r": aimed(-60, 90, 40), "fore_r": (3, 0, 0), "arm_l": (-46, 26, -4), "fore_l": (92, 0, 0)}
    held = {**blow, "base": (-0.03, 0.36, 0.28), "spine": (-14, -5, 33), "head": (13, 0, -59)}
    lunge_l = (-0.195, 0.760, 6, 0, 12)
    lunge_r = (0.215, -0.170, -14, -30, 12)
    act(mover, "attack_4", {
        0: rest, 8: coil, 12: {**coil, "base": (0.05, -0.14, 0.21), "spine": (-6, 4, -38), "head": (4, 0, 68)}, 16: {**blow, "base": (-0.03, 0.22, 0.25)}, 25: {**held, "base": (-0.03, 0.24, 0.26)},
        34: {"base": (0.0, 0.18, 0.13), "hips": (-4, 0, 10), "spine": (-8, 0, 8), "head": (6, 0, -14), "arm_r": (16, -24, 10), "fore_r": (50, 0, 0), "arm_l": (-14, 24, -8), "fore_l": (52, 0, 0)},
        46: rest}, {
        "l": [(0, *left, 0), (9, *left, 0), (16, *lunge_l, 0.09), (30, *lunge_l, 0), (45, *after(left, 0.36), 0.05)],
        "r": [(0, *right, 0), (3, *right, 0), (8, 0.215, -0.200, -34, 0, 16, 0.04), (12, 0.215, -0.200, -34, 0, 16, 0), (17, 0.215, 0.080, -14, -32, 12, 0.0), (28, 0.215, 0.080, -14, -32, 12, 0), (42, *after(right, 0.36), 0.04)]}, advance=(0.36, 16), weight=0.4)
    # Passo Ausente: he only straightens. Between 10 and 19 nobody sees him, and the feet change place there.
    calm = {"base": (0.0, 0.0, 0.012), "hips": (0, 0, 0), "spine": (3, 0, 0), "head": (-3, 0, 0), "arm_r": (-2, -16, 8), "fore_r": (12, 0, 0), "arm_l": (-2, 16, -8), "fore_l": (12, 0, 0)}
    act(mover, "spin", {
        0: rest, 7: calm, 11: calm, 17: coil, 21: {**coil, "spine": (-6, 4, -38), "head": (4, 0, 68)}, 26: blow, 36: held,
        46: {"base": (0.0, 0.16, 0.13), "hips": (-4, 0, 10), "spine": (-8, 0, 8), "head": (6, 0, -14), "arm_r": (16, -24, 10), "fore_r": (50, 0, 0), "arm_l": (-14, 24, -8), "fore_l": (52, 0, 0)},
        58: rest}, {
        "l": [(0, *left, 0), (19, *left, 0), (26, -0.195, 0.700, 6, 0, 12, 0.09), (40, -0.195, 0.700, 6, 0, 12, 0), (56, *left, 0.05)],
        "r": [(0, *right, 0), (12, *right, 0), (17, 0.215, -0.200, -34, 0, 16, 0), (21, 0.215, -0.200, -34, 0, 16, 0), (27, *lunge_r, 0), (39, *lunge_r, 0), (53, *right, 0.04)]}, weight=0.4)
    # Portoes Abertos: low as a horse stance, and both fists leave to the sides at once.
    gathered = {"base": (0.0, 0.0, 0.20), "hips": (-2, 0, 0), "spine": (-10, 0, 0), "head": (8, 0, 0), "arm_r": (24, -30, 30), "fore_r": (112, 0, 0), "arm_l": (24, 30, -30), "fore_l": (112, 0, 0)}
    opened = {"base": (0.0, 0.02, 0.34), "hips": (-3, 0, 0), "spine": (2, 0, 0), "head": (2, 0, 0), "arm_r": aimed(-84, 88, 0), "fore_r": (6, 0, 0), "arm_l": aimed(84, 88, 0), "fore_l": (6, 0, 0)}
    act(mover, "skill_2", {
        0: rest, 9: gathered, 15: {**gathered, "base": (0.0, 0.0, 0.30), "spine": (-14, 0, 0), "head": (11, 0, 0)}, 20: opened,
        34: {**opened, "base": (0.0, 0.02, 0.33)}, 45: {"base": (0.0, 0.01, 0.15), "hips": (-1, 0, -2), "spine": (0, 0, -2), "head": (0, 0, 3), "arm_r": (6, -40, 10), "fore_r": (34, 0, 0), "arm_l": (6, 40, -10), "fore_l": (34, 0, 0)},
        56: rest}, {
        "r": [(0, *right, 0), (6, *right, 0), (14, 0.420, -0.02, -34, 0, 34, 0.05), (38, 0.420, -0.02, -34, 0, 34, 0), (53, *right, 0.05)],
        "l": [(0, *left, 0), (1, *left, 0), (8, -0.420, 0.04, 34, 0, 34, 0.05), (41, -0.420, 0.04, 34, 0, 34, 0), (56, *left, 0.05)]}, weight=0.4)
    # Ida e Volta: the fist lifts him, and the other one waits on the far side. Gone from 23 to 41.
    risen = {"base": (0.0, 0.16, 0.02), "hips": (6, 0, 28), "spine": (8, 0, 26), "head": (-4, 0, -44), "arm_r": aimed(-34, 118, 20), "fore_r": (58, 0, 0), **behind_l}
    high = {**blow, "base": (-0.03, 0.30, 0.20), "spine": (-4, -5, 30), "head": (3, 0, -56), "arm_r": aimed(-60, 100, 40)}
    act(mover, "skill_3", {
        0: rest,
        8: {"base": (0.06, 0.02, 0.26), "hips": (-8, 4, -22), "spine": (-18, 8, -22), "head": (18, -6, 38), "arm_r": (-26, -26, 4), "fore_r": (78, 0, 0), "arm_l": (14, 26, -12), "fore_l": (58, 0, 0)},
        14: risen, 18: {**risen, "arm_r": aimed(-30, 134, 20), "fore_r": (48, 0, 0)}, 24: {**risen, "arm_r": aimed(-30, 136, 20), "fore_r": (46, 0, 0)},
        38: {**coil, "head": (-8, 0, 64)}, 45: {**coil, "spine": (-4, 4, -40), "head": (-8, 0, 70)}, 51: high, 62: {**high, "base": (-0.03, 0.32, 0.21), "spine": (-4, -5, 33), "head": (3, 0, -59)},
        73: {"base": (0.0, 0.14, 0.11), "hips": (-3, 0, 10), "spine": (-5, 0, 8), "head": (4, 0, -14), "arm_r": (16, -24, 10), "fore_r": (50, 0, 0), "arm_l": (-14, 24, -8), "fore_l": (52, 0, 0)},
        88: rest}, {
        "l": [(0, *left, 0), (24, *left, 0), (38, *left, 0), (45, *left, 0), (51, -0.195, 0.640, 6, 0, 12, 0.08), (65, -0.195, 0.640, 6, 0, 12, 0), (84, *left, 0.05)],
        "r": [(0, *right, 0), (6, *right, 0), (14, 0.205, 0.160, 4, -20, 12, 0.03), (24, 0.205, 0.160, 4, -24, 12, 0), (38, 0.215, -0.200, -34, 0, 16, 0), (45, 0.215, -0.200, -34, 0, 16, 0), (52, *lunge_r, 0), (64, *lunge_r, 0), (81, *right, 0.04)]}, weight=0.4)
    sentence(mover, rest, right, left)
    def fall(mover, name, keys, feet, **more):
        # with the big pauldrons the left forearm would end inside the helmet: here that arm stays along the body
        if name == "death":
            keys[31].update({"arm_l": (34, 26, 0), "fore_l": (30, 0, 0)})
            for frame in (37, 45):
                keys[frame].update({"arm_l": (10, 30, 0), "fore_l": (16, 0, 0)})
        act(mover, name, keys, feet, **more)
    motion.struck(mover, rest, right, left, fall)
    drift(mover, rest, right, left)
    return arm


def sentence(mover, rest, right, left):
    """Sentenca: he leaves the ground, nobody sees him from 27 to 46, and he comes down from 4 m with one fist. Then he crosses his arms."""
    def up(frame):
        if frame <= 21:
            return 0.0
        if frame < 36:
            return 4.0 * motion.ease(20, 36, frame)
        return max(0.0, 4.0 * (1 - ((frame - 36) / 24.0) ** 2)) if frame < 60 else 0.0
    ground = {"base": (0.02, 0.10, 0.54), "hips": (-30, 0, 14), "spine": (-46, 10, 22), "head": (46, 0, -22), "arm_r": (84, -4, 4), "fore_r": (4, 0, 0), "arm_l": (-40, 44, 0), "fore_l": (30, 0, 0)}
    crossed = {"base": (0.0, 0.0, 0.020), "hips": (1, 0, 0), "spine": (4, 0, 0), "head": (-6, 0, 0), "arm_r": aimed(20, 34, 62), "fore_r": (86, 0, 0), "arm_l": aimed(-20, 48, -62), "fore_l": (86, 0, 0)}
    keys = {
        0: rest,
        11: {"base": (0.0, 0.0, 0.36), "hips": (-16, 0, 0), "spine": (-26, 0, 0), "head": (28, 0, 0), "arm_r": (-42, -30, 0), "fore_r": (40, 0, 0), "arm_l": (-42, 30, 0), "fore_l": (40, 0, 0)},
        17: {"base": (0.0, 0.0, 0.42), "hips": (-18, 0, 0), "spine": (-28, 0, 0), "head": (30, 0, 0), "arm_r": (-48, -30, 0), "fore_r": (36, 0, 0), "arm_l": (-48, 30, 0), "fore_l": (36, 0, 0)}}
    air = {21: ((0.0, 0.03, 0.0), (0, 0, 0), (4, 0, 0), (-10, 0, 0), (60, -30, 0), (40, 0, 0), (60, 30, 0), (40, 0, 0)),
           28: ((0.0, 0.0, 0.0), (6, 0, 0), (10, 0, 0), (-14, 0, 0), (110, -30, 0), (50, 0, 0), (20, 40, 0), (40, 0, 0)),
           45: ((0.0, 0.0, 0.0), (6, 0, -18), (12, 0, -28), (-22, 0, 42), (146, -22, -8), (70, 0, 0), (60, 46, 0), (30, 0, 0)),
           54: ((0.0, 0.02, 0.06), (-6, 0, -12), (-6, 0, -26), (-8, 0, 36), (152, -20, -8), (56, 0, 0), (40, 50, 0), (30, 0, 0)),
           60: (ground["base"], ground["hips"], ground["spine"], ground["head"], ground["arm_r"], ground["fore_r"], ground["arm_l"], ground["fore_l"])}
    names = ("base", "hips", "spine", "head", "arm_r", "fore_r", "arm_l", "fore_l")
    marks = sorted(air)
    for frame in range(21, 61):
        i = max(n for n in range(len(marks)) if marks[n] <= frame)
        a, b = marks[i], marks[min(i + 1, len(marks) - 1)]
        s = (frame - a) / max(b - a, 1)
        now = {name: tuple(p + (q - p) * s for p, q in zip(air[a][n], air[b][n])) for n, name in enumerate(names)}
        side, front, lost = now["base"]
        keys[frame] = {**now, "base": (side, front, lost - up(frame))}
    keys.update({64: {**ground, "base": (0.02, 0.10, 0.56)}, 82: ground,
                 96: {"base": (0.0, 0.03, 0.14), "hips": (-6, 0, 2), "spine": (-10, 0, 4), "head": (8, 0, -6), "arm_r": (18, -28, 16), "fore_r": (50, 0, 0), "arm_l": (14, 28, -16), "fore_l": (50, 0, 0)},
                 110: crossed, 132: {**crossed, "spine": (5, 0, 0)}, 148: rest})
    knelt_l, knelt_r = (-0.250, 0.340, 12, 0, 20), (0.225, -0.300, -14, -56, 12)
    feet = {"l": [(0, *left, 0), (20, *left, 0)], "r": [(0, *right, 0), (20, *right, 0)]}
    for frame in range(21, 61):
        s = motion.ease(30, 58, frame)
        tuck = motion.ease(24, 40, frame) * (1 - motion.ease(48, 60, frame))
        hang = motion.ease(20, 26, frame) * (1 - motion.ease(50, 59, frame))
        for name, start, end, fold in (("l", left, knelt_l, 0.34), ("r", right, knelt_r, 0.16)):
            x, y, turn, pitch, out = (p + (q - p) * s for p, q in zip(start, end))
            feet[name].append((frame, x, y, turn, pitch - 34 * hang * (1 - s), out, 0, up(frame) + fold * tuck))
    feet["l"] += [(84, *knelt_l, 0), (100, *left, 0.04), (148, *left, 0)]
    feet["r"] += [(80, *knelt_r, 0), (94, *right, 0.05), (148, *right, 0)]
    monsters.act(mover, "skill_4", keys, feet, weight=0.4)


def drift(mover, rest, right, left):
    """Algoz: he does not duck. The body turns its side to the blow and the coat goes ahead of it."""
    low = {"base": (0.03, 0.06, 0.20), "hips": (-8, -6, 26), "spine": (-14, -6, 18), "head": (16, 4, -38), "arm_r": (-16, -30, 8), "fore_r": (44, 0, 0), "arm_l": (-24, 30, -8), "fore_l": (44, 0, 0)}
    up = {"base": (0.0, 0.03, 0.09), "hips": (-3, 0, 6), "spine": (-5, 0, 4), "head": (6, 0, -8), "arm_r": (-8, -24, 12), "fore_r": (34, 0, 0), "arm_l": (-8, 24, -12), "fore_l": (34, 0, 0)}
    slide(mover, rest, right, left, low, up)


ALL = {"fighter": fighter, "ninja": ninja, "reaper": reaper, "necromancer": necromancer, "bellringer": bellringer, "algoz": algoz}
