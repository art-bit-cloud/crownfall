"""Turns a character generated outside (one mesh in A-pose, no skeleton) into a mesh for our own rig and clips.
The weights come from the shape of a standing person, so the clips in make_models.py work without changes."""
import math
import os
import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

SOURCES = os.path.join(os.path.dirname(os.path.abspath(__file__)), "tripo")


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def load(name, turn, height, faces, texture=2048, bright=1.0):
    """Facing +Y, feet on the ground, centered. bright: the arena is dark, so the paint may need more light."""
    bpy.ops.import_scene.gltf(filepath=os.path.join(SOURCES, name + ".glb"))
    ob = next(o for o in bpy.context.selected_objects if o.type == "MESH")
    world = Matrix.Rotation(math.radians(turn), 4, "Z") @ ob.matrix_world
    ob.parent = None
    ob.data.transform(world)
    ob.matrix_world = Matrix()
    for other in [o for o in bpy.data.objects if o.type == "EMPTY"]:
        bpy.data.objects.remove(other)
    points = coords(ob)
    low, high = points.min(0), points.max(0)
    scale = height / (high[2] - low[2])
    ob.data.transform(Matrix.Scale(scale, 4) @ Matrix.Translation((-(low[0] + high[0]) / 2, 0, -low[2])))
    ob.data.calc_loop_triangles()
    count = len(ob.data.loop_triangles)
    if count > faces:
        less = ob.modifiers.new("Less", "DECIMATE")
        less.ratio = faces / count
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.modifier_apply(modifier="Less")
    nodes = [n for slot in ob.material_slots for n in slot.material.node_tree.nodes if n.type == "TEX_IMAGE" and n.image]
    paint = {n.image.name: read(n.image) for n in nodes}
    empty = next(p for name, p in paint.items() if "olor" in name)[:, :, :3].sum(2) < 0.004
    for node in nodes:
        image, p = node.image, paint[node.image.name]
        p = fill(p, empty)
        while p.shape[0] > texture:
            p = (p[::2, ::2] + p[1::2, ::2] + p[::2, 1::2] + p[1::2, 1::2]) / 4
        if "olor" in image.name:
            p[:, :, :3] = 1 - (1 - np.clip(p[:, :, :3], 0, 1)) ** bright
        image.scale(p.shape[1], p.shape[0])
        image.pixels.foreach_set(p.astype(np.float32).ravel())
        image.update()
        image.pack()
    return ob


def read(image):
    p = np.empty(len(image.pixels), np.float32)
    image.pixels.foreach_get(p)
    return p.reshape(image.size[1], image.size[0], 4)


def fill(p, empty):
    """Spreads the paint over the empty parts of the texture, or black dots show at the seams."""
    if p.shape[0] < 8 or not empty.any():
        return p
    full = (~empty)[:, :, None].astype(np.float32)
    add = lambda a: a[::2, ::2] + a[1::2, ::2] + a[::2, 1::2] + a[1::2, 1::2]
    weight = add(full)
    small = fill(add(p * full) / np.maximum(weight, 1), weight[:, :, 0] == 0)
    return np.where(empty[:, :, None], np.repeat(np.repeat(small, 2, 0), 2, 1), p)


def coords(ob):
    data = np.empty(len(ob.data.vertices) * 3)
    ob.data.vertices.foreach_get("co", data)
    return data.reshape(-1, 3)


def scaled(joints, k):
    return {name: tuple(v * k for v in at) for name, at in joints.items()}


def weigh(p, joints, tabard=None):
    """{bone: weight per vertex} in the generated pose. joints: right side, mirrored for the left one."""
    x, y, z = p.T
    side = np.abs(x)
    j = {k: np.array(v, float) for k, v in joints.items()}
    n = len(p)
    w = {}
    # arms
    edge = j["shoulder"][0] - 0.04 + np.clip((j["shoulder"][2] - z) * 0.25, 0, 0.06) + np.clip(j["hip"][2] - z, 0, 0.2)
    arm = smooth(edge - 0.03, edge + 0.07, side) * (z > j.get("reach", j["hand"] - 0.22)[2])
    mirrored = np.stack([side, y, z], 1)

    def along(a, b):
        d = b - a
        return (mirrored - a) @ d / np.linalg.norm(d), np.linalg.norm(d)
    upper, upper_length = along(j["shoulder"], j["elbow"])
    lower, lower_length = along(j["elbow"], j["wrist"])
    axis = (j["elbow"] - j["shoulder"]) / upper_length
    off = mirrored - j["shoulder"] - np.outer(upper, axis)
    plate = smooth(0.06, 0.12, off[:, 2]) * (1 - smooth(upper_length * 0.8, upper_length * 1.1, upper))
    fore = smooth(-0.04, 0.04, lower) * smooth(upper_length * 0.5, upper_length * 0.8, upper)
    hand = smooth(lower_length - 0.03, lower_length + 0.03, lower) * fore
    shoulder_plate = 0.45 * plate * arm
    arm_only = arm - shoulder_plate
    # trunk
    trunk = 1 - arm_only
    head = smooth(j["neck"][2] - 0.02, j["neck"][2] + 0.03, z) * ((side < j["neck"][0]) | (z > j.get("horns", j["neck"] + 0.16)[2])) * (y > j.get("nape", (0, -9, 0))[1]) * trunk
    trunk = trunk - head
    legs = (1 - smooth(j["hip"][2] - 0.14, j["hip"][2] + 0.04, z)) * trunk
    trunk = trunk - legs
    cloth = np.zeros(n)
    if tabard:
        cloth = ((side < tabard["half"]) & (y > tabard["front"]) & (z < tabard["top"]) & (z > tabard["low"])) * 1.0
        back = ((side < tabard.get("back_half", tabard["half"])) & (y < tabard["back"]) & (z < tabard["top"])  & (z > tabard["low"])) * 1.0
        trunk = np.where(cloth + back > 0, 0, trunk)
        legs = np.where(cloth + back > 0, 0, legs)
        hang = smooth(tabard["top"], tabard["top"] - 0.12, z) if False else np.clip((tabard["top"] - z) / 0.12, 0, 1)
        w["tabard"] = cloth * hang
        w["hips"] = cloth * (1 - hang) + back
    up = smooth(j["spine"][2] - 0.06, j["spine"][2] + 0.08, z)
    w["hips"] = w.get("hips", 0) + trunk * (1 - up)
    w["spine"] = trunk * up
    w["head"] = head
    right = smooth(-0.04, 0.04, x)
    shin = 1 - smooth(j["knee"][2] - 0.05, j["knee"][2] + 0.05, z)
    foot = 1 - smooth(j["ankle"][2] - 0.03, j["ankle"][2] + 0.03, z)
    for name, part, arm_part in (("r", right, x > 0), ("l", 1 - right, x <= 0)):
        w["leg_" + name] = legs * part * (1 - shin)
        w["shin_" + name] = legs * part * shin * (1 - foot)
        w["foot_" + name] = legs * part * shin * foot
        a = arm_only * arm_part
        w["arm_" + name] = a * (1 - fore)
        w["fore_" + name] = a * (fore - hand)
        w["hand_" + name] = a * hand
    return w


def stand(ob, joints, tabard=None, fingers=(70, 60), arm_down=(0.16, 0.0, -1), fore_down=(0.07, 0.04, -1), toes=8, hinge=False, thumb=None):
    """Lowers the arms and straightens the legs, writes the vertex groups and returns the new joints.
    hinge: the forearm follows the turn of the arm and then only straightens, so that the elbow is not twisted."""
    p = coords(ob)
    w = weigh(p, joints, tabard)
    j = {k: Vector(v) for k, v in joints.items()}
    out = np.zeros_like(p)
    placed = {}

    def chain(name, start, end, target, base):
        """base: where the start joint went."""
        turn = (end - start).rotation_difference(Vector(target))
        return turn, base + turn @ (end - start)

    moves = {}
    for s, sign in (("r", 1), ("l", -1)):
        m = {k: Vector((v.x * sign, v.y, v.z)) for k, v in j.items()}
        t = lambda v: (v[0] * sign, v[1], v[2])
        turn, elbow = chain("arm", m["shoulder"], m["elbow"], t(arm_down), m["shoulder"])
        moves["arm_" + s] = (turn, m["shoulder"], m["shoulder"])
        turn, wrist = chain("fore", m["elbow"], m["wrist"], t(fore_down), elbow)
        if hinge:
            above = moves["arm_" + s][0]
            turn = (above @ (m["wrist"] - m["elbow"])).rotation_difference(Vector(t(fore_down))) @ above
        moves["fore_" + s] = (turn, m["elbow"], elbow)
        moves["hand_" + s] = (turn, m["wrist"], wrist)
        palm = wrist + turn @ (m["hand"] - m["wrist"])
        placed.update({"arm_" + s: m["shoulder"], "fore_" + s: elbow, "hand_" + s: palm})
        turn, knee = chain("leg", m["hip"], m["knee"], t((0.02, 0.0, -1)), m["hip"])
        moves["leg_" + s] = (turn, m["hip"], m["hip"])
        turn, ankle = chain("shin", m["knee"], m["ankle"], t((0.01, -0.05, -1)), knee)
        moves["shin_" + s] = (turn, m["knee"], knee)
        moves["foot_" + s] = (Quaternion((0, 0, 1), math.radians(toes * sign)), m["ankle"], ankle)
        placed.update({"leg_" + s: m["hip"], "shin_" + s: knee, "foot_" + s: ankle})
    for name, weight in w.items():
        if name in moves:
            turn, old, new = moves[name]
            r = np.array(turn.to_matrix())
            moved = (p - np.array(old)) @ r.T + np.array(new)
        else:
            moved = p
        out += moved * np.asarray(weight)[:, None]
    thumbs = {}
    # thumb: (back, across) in degrees. It leaves the front of the hand and lies over the grip.
    # Only the sword hand: the other one is shaped differently and its cuff would be caught.
    for s, sign in (("r", 1),) if thumb else ():
        q = out - np.array(placed["hand_" + s])
        share = smooth(0.040, 0.058, q[:, 1]) * (1 - smooth(0.015, 0.035, q[:, 2])) * (q[:, 2] > -0.052) * (np.asarray(w["hand_" + s]) > 0.5)
        thumbs[s] = share
        r = np.array(Matrix.Rotation(math.radians(thumb[1] * sign), 3, "Y") @ Matrix.Rotation(-math.radians(thumb[0]), 3, "X"))
        pivot = np.array((0.0, 0.05, 0.02))
        out = out * (1 - share[:, None]) + ((q - pivot) @ r.T + pivot + np.array(placed["hand_" + s])) * share[:, None]
    # fingers close around the grip, which points forward
    for s, sign in (("r", 1), ("l", -1)):
        for step, degrees in enumerate(fingers):
            center = np.array(placed["hand_" + s]) + np.array((0.0 if step == 0 else -0.05 * sign, 0, -0.035 if step == 0 else -0.05))
            turn, old, new = moves["hand_" + s]
            reach = (p - np.array(j["hand"]) * (sign, 1, 1)) @ (np.array(j["hand"] - j["wrist"]) * (sign, 1, 1))
            reach = reach / (j["hand"] - j["wrist"]).length
            bend = smooth(0.015 + 0.05 * step, 0.045 + 0.05 * step, reach) * (np.asarray(w["hand_" + s]) > 0.5)
            if s in thumbs:
                bend = bend * (1 - thumbs[s])
            r = np.array(Matrix.Rotation(math.radians(degrees * sign), 3, "Y"))
            out = out * (1 - bend[:, None]) + ((out - center) @ r.T + center) * bend[:, None]
    ground = out[:, 2].min()
    out[:, 2] -= ground
    ob.data.vertices.foreach_set("co", out.ravel())
    ob.data.update()
    for name, weight in w.items():
        group = ob.vertex_groups.new(name=name)
        weight = np.asarray(weight)
        for i in np.nonzero(weight > 0.01)[0]:
            group.add([int(i)], float(weight[i]), "REPLACE")
    placed.update({"hips": j["hip"] * 1.0, "spine": j["spine"], "head": Vector((0, j["neck"].y, j["neck"].z)), "tabard": Vector((0, 0.08, joints["hip"][2]))})
    placed["hips"].x = 0
    return {k: Vector((v.x, v.y, v.z - ground)) for k, v in placed.items()}


def close_elbows(ob, joints, cuff=0.86, sleeve=1.14):
    """Before the pose: the mouth of the bracer gets narrower and the sleeve above it thicker, so that one goes into the other
    without a step at the elbow."""
    p = coords(ob)
    j = {k: np.array(v, float) for k, v in joints.items()}
    for sign in (1, -1):
        m = p * np.array((sign, 1, 1))
        inside = (m[:, 0] > j["elbow"][0] - 0.12) & (m[:, 2] > j["elbow"][2] - 0.16) & (m[:, 2] < j["elbow"][2] + 0.17)
        for start, end, scale, low, high in ((j["elbow"], j["wrist"], cuff, -0.035, 0.11), (j["elbow"], j["shoulder"], sleeve, 0.0, 0.10)):
            axis = (end - start) / np.linalg.norm(end - start)
            along = (m - start) @ axis
            center = start + np.outer(along, axis)
            top = (low + high) / 2 if scale > 1 else low + 0.03
            share = smooth(low - 0.01, top, along) * (1 - smooth(top, high, along)) * inside
            far = np.linalg.norm(m - center, axis=1)
            share *= far < (0.075 if scale > 1 else 0.2)
            m = center + (m - center) * (1 + (scale - 1) * share)[:, None]
        p = np.where((p[:, 0] * sign > 0)[:, None], m * np.array((sign, 1, 1)), p)
    ob.data.vertices.foreach_set("co", p.ravel())
    ob.data.update()


def light(ob, boxes):
    """Faces inside a box and with a red paint become the "glow" material, repainted by the game."""
    source = next(n for n in ob.material_slots[0].material.node_tree.nodes if n.type == "TEX_IMAGE" and "olor" in n.image.name)
    size = source.image.size[0]
    pixels = np.array(source.image.pixels[:]).reshape(size, size, -1)
    glow = bpy.data.materials.new("glow")
    glow.use_nodes = True
    ob.data.materials.append(glow)
    uv = ob.data.uv_layers.active.data
    count = 0
    for face in ob.data.polygons:
        c = face.center
        if not any(all(a <= v <= b for v, (a, b) in zip((abs(c.x), c.y, c.z), box)) for box in boxes):
            continue
        u, v = np.mean([uv[i].uv for i in face.loop_indices], axis=0)
        r, g, b = pixels[int(v * size) % size, int(u * size) % size, :3]
        if r > 0.22 and r > 2.2 * max(g, b):
            face.material_index = 1
            count += 1
    print("GLOW FACES", count)
