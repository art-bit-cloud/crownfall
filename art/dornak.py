"""Dornak, the smith: bones, weights and clips for the still model that came from Tripo (dornak_v2.glb, 2.20 m). The mesh is not changed.
Usage: blender -b --factory-startup --python art/dornak.py -- <dornak_v2.glb> <martelo.glb> [look <folder> <clip:second,...>]
Writes assets/models/dornak.glb. Clips: forge, settle, rest, look_up, listen, speak."""
import math
import os
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import library
import limbs
from limbs import Curve, turn

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = os.path.join(os.path.dirname(HERE), "assets", "models", "dornak.glb")
V = Vector
FPS = 60
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = FPS
bpy.ops.import_scene.gltf(filepath=ARGS[0])
body = max((o for o in bpy.data.objects if o.type == "MESH"), key=lambda o: len(o.data.vertices))
world = body.matrix_world.copy()
body.parent = None
body.data.transform(world)
body.matrix_world = Matrix.Identity(4)
for ob in list(bpy.data.objects):
    if ob != body:
        bpy.data.objects.remove(ob)
body.name = "Dornak"

# --- bones: he looks to -Y, his right hand is at -X, the iron arm at +X --------------------------------------------------------------
JOINTS = {
    "hips": (None, V((0, 0.03, 1.045)), V((0, 0.03, 1.30))),
    "spine": ("hips", V((0, 0.03, 1.30)), V((0, 0.035, 1.56))),
    "chest": ("spine", V((0, 0.035, 1.56)), V((0, 0.035, 1.90))),
    "head": ("chest", V((0, 0.035, 1.93)), V((0, 0.035, 2.18))),
    "braid_r": ("head", V((-0.066, -0.150, 1.890)), V((-0.066, -0.165, 1.72))),
    "braid_l": ("head", V((0.066, -0.150, 1.890)), V((0.066, -0.165, 1.72))),
    "arm_r": ("chest", V((-0.292, 0.055, 1.782)), V((-0.418, 0.050, 1.518))),
    "fore_r": ("arm_r", V((-0.418, 0.050, 1.518)), V((-0.473, -0.044, 1.200))),
    "hand_r": ("fore_r", V((-0.473, -0.044, 1.200)), V((-0.479, -0.088, 1.060))),
    "curl_r": ("hand_r", V((-0.484, -0.088, 1.068)), V((-0.470, -0.088, 0.990))),
    "tip_r": ("curl_r", V((-0.470, -0.088, 1.000)), V((-0.430, -0.088, 0.965))),
    "grip_r": ("hand_r", V((-0.440, -0.088, 1.045)), V((-0.440, -0.188, 1.045))),
    "arm_l": ("chest", V((0.330, 0.055, 1.793)), V((0.435, 0.050, 1.490))),
    "fore_l": ("arm_l", V((0.435, 0.050, 1.490)), V((0.495, -0.044, 1.200))),
    "hand_l": ("fore_l", V((0.495, -0.044, 1.200)), V((0.484, -0.088, 1.060))),
    "curl_l": ("hand_l", V((0.489, -0.088, 1.068)), V((0.475, -0.088, 0.990))),
    "tip_l": ("curl_l", V((0.475, -0.088, 1.000)), V((0.435, -0.088, 0.965))),
    "grip_l": ("hand_l", V((0.440, -0.088, 1.045)), V((0.440, -0.188, 1.045))),
    "leg_r": ("hips", V((-0.176, 0.030, 1.000)), V((-0.231, 0.055, 0.510))),
    "shin_r": ("leg_r", V((-0.231, 0.055, 0.510)), V((-0.297, 0.100, 0.132))),
    "foot_r": ("shin_r", V((-0.297, 0.100, 0.132)), V((-0.330, -0.10, 0.03))),
    "leg_l": ("hips", V((0.176, 0.030, 1.000)), V((0.231, 0.055, 0.510))),
    "shin_l": ("leg_l", V((0.231, 0.055, 0.510)), V((0.297, 0.100, 0.132))),
    "foot_l": ("shin_l", V((0.297, 0.100, 0.132)), V((0.330, -0.10, 0.03))),
}
arm = bpy.data.objects.new("Rig", bpy.data.armatures.new("Rig"))
bpy.context.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
for name, (parent, head, tail) in JOINTS.items():
    bone = arm.data.edit_bones.new(name)
    bone.head, bone.tail = head, tail
    bone.parent = arm.data.edit_bones[parent] if parent else None
bpy.ops.object.mode_set(mode="OBJECT")


# --- weights --------------------------------------------------------------------------------------------------------------------------
def step(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


def chain(values, cuts):
    """values: names from the first to the last; cuts: how much each next one takes over, from 0 to 1."""
    out, left = {}, 1.0
    for i, name in enumerate(values):
        take = cuts[i] if i < len(cuts) else 0.0
        out[name] = left * (1 - take)
        left *= take
    return out


def along(p, name):
    """How far a point is past the joint of a bone, on the line that halves the angle between this bone and the one before."""
    parent, head, tail = JOINTS[name]
    before = (head - JOINTS[parent][1]).normalized()
    return (p - head).dot((before + (tail - head).normalized()).normalized())


def weigh(p, is_eye):
    x, y, z = p
    if is_eye:
        return {"head": 1.0}
    side = "l" if x > 0 else "r"
    ax = abs(x)
    # The arm begins at the armpit; the line follows the side of the vest, and lower the empty space between the arm and the clothes.
    edge = Curve([(0.90, 0.390), (1.0, 0.386), (1.06, 0.368), (1.28, 0.366), (1.355, 0.328), (1.58, 0.281), (1.815, 0.258)]).at(z)
    low = z < 1.60
    in_arm = step(edge - (0.006 if low else 0.055), edge + (0.006 if low else 0.045), ax) if 0.90 < z < 1.92 else 0.0
    out = {}
    if in_arm > 0:
        elbow, wrist = along(p, "fore_" + side), along(p, "hand_" + side)
        if side == "l":
            # iron does not bend: it turns at the pins
            part = chain(["arm_l", "fore_l", "hand_l"], [step(-0.012, 0.012, elbow), step(-0.008, 0.008, wrist)])
        else:
            part = chain(["arm_r", "fore_r", "hand_r"], [step(-0.075, 0.075, elbow), step(-0.045, 0.040, wrist)])
        thumb = y < -0.105 and ax < 0.468 and z > 0.985
        if z < 1.09 and not thumb:
            bend = 0.010 if side == "l" else 0.018
            fingers = chain(["hand_" + side, "curl_" + side, "tip_" + side], [step(1.066 + bend, 1.066 - bend, z), step(1.000 + bend, 1.000 - bend, z + max(0.44 - ax, 0.0) * 0.9)])
            hand = part.pop("hand_" + side)
            for name, value in fingers.items():
                part[name] = part.get(name, 0.0) + value * hand
        for name, value in part.items():
            out[name] = out.get(name, 0.0) + value * in_arm
    rest = 1.0 - in_arm
    if rest > 0:
        if z > 1.12:
            trunk = chain(["hips", "spine", "chest", "head"], [step(1.20, 1.40, z), step(1.46, 1.66, z), head_share(p)])
            braid = step(1.895, 1.855, z) * step(1.700, 1.725, z) * step(-0.108, -0.128, y) * step(0.010, 0.030, ax) * step(0.125, 0.105, ax)
            if braid > 0:
                trunk = {k: v * (1 - braid) for k, v in trunk.items()}
                trunk["braid_" + side] = braid
        else:
            # the apron follows the legs a little, and the trousers wholly
            leg = step(1.06, 0.55, z) * 0.9 + step(0.55, 0.42, z) * 0.1
            half = step(-0.10, 0.10, x)
            knee, ankle = step(0.60, 0.43, z), step(0.20, 0.10, z)
            trunk = {"hips": 1 - leg}
            for s, share in (("l", half), ("r", 1 - half)):
                for name, value in chain(["leg_" + s, "shin_" + s, "foot_" + s], [knee, ankle]).items():
                    trunk[name] = trunk.get(name, 0.0) + value * share * leg
        for name, value in trunk.items():
            out[name] = out.get(name, 0.0) + value * rest
    return out


def head_share(p):
    """The beard is of the head, and it hangs in front of the chest; behind it the neck bends."""
    x, y, z = p
    neck = step(1.865, 1.955, z)
    beard = step(-0.085, -0.105, y) * step(1.715, 1.735, z) * step(0.150, 0.125, abs(x))
    return max(neck, beard)


# Below the armpit nothing joins the arm to the clothes, but the model came with bridges between them: thin faces that would stretch.
import bmesh

bm = bmesh.new()
bm.from_mesh(body.data)
arms = {v: sum(w for k, w in weigh(v.co, False).items() if k[:4] in ("arm_", "fore", "hand", "curl", "tip_")) > 0.5 for v in bm.verts}
bridges = [f for f in bm.faces if len({arms[v] for v in f.verts}) > 1 and min(v.co.z for v in f.verts) < 1.50]
print("BRIDGES", len(bridges))
bmesh.ops.delete(bm, geom=bridges, context="FACES")
bm.to_mesh(body.data)
bm.free()

groups = {name: body.vertex_groups.new(name=name) for name in JOINTS}
eyes = {v for poly in body.data.polygons if body.data.materials[poly.material_index].name.startswith("Olhos") for v in poly.vertices}
for v in body.data.vertices:
    share = {k: w for k, w in weigh(v.co, v.index in eyes).items() if w > 0.004}
    total = sum(share.values())
    for name, value in sorted(share.items(), key=lambda kv: -kv[1])[:4]:
        groups[name].add([v.index], value / total, "REPLACE")
body.parent = arm
body.modifiers.new("Rig", "ARMATURE").object = arm

# --- the work ---------------------------------------------------------------------------------------------------------------------------
rig = limbs.Body(arm, (0, -1, 0))
AT = {name: data[1] for name, data in JOINTS.items()}
FACE = 0.947
SPOT = V((0.02, -1.14, FACE + 0.026))
# how far the tongs go through the iron fist
SLIDE = 0.12
FACE_DOWN = 0.196
# the head of the hammer is so far from the fist: with one hand he holds it nearer to the head than the leather (SLIP), as a smith does
SLIP = 0.17
REACH = 0.855 - SLIP
# he stands this much nearer to the anvil than the model
NEAR = V((0, -0.15, 0))
TILT = 20.0
FEET = {"r": (AT["foot_r"] + V((-0.02, 0.10, 0)), turn(z=-8), V((-0.25, -1, 0)), 0.0), "l": (AT["foot_l"] + V((-0.01, -0.13, 0)), turn(z=4), V((0.20, -1, 0)), 0.0)}


def hammer(head_at, up, yaw):
    """Place and turn of the right hand from where the face of the hammer is. up: degrees that the handle rises. yaw: to his left."""
    facing = (Matrix.Rotation(math.radians(yaw), 3, "Z") @ Matrix.Rotation(math.radians(-up - TILT), 3, "X")).to_quaternion()
    handle = facing @ (Quaternion((1, 0, 0), math.radians(TILT)) @ V((0, -1, 0)))
    down = facing @ (Quaternion((1, 0, 0), math.radians(TILT)) @ V((0, 0, -1)))
    grip = head_at - down * FACE_DOWN - handle * REACH
    return grip, facing


def wrist(side, grip, facing):
    return grip - facing @ (AT["grip_" + side] - AT["hand_" + side])


LEFT_GRIP = V((0.345, -0.540, 1.105))
way = (SPOT - LEFT_GRIP)
LEFT_TURN = (Matrix.Rotation(math.atan2(way.x, -way.y), 3, "Z") @ Matrix.Rotation(math.asin(-way.z / way.length), 3, "X")).to_quaternion()

# When he stops, the tongs let the piece go and lie on the edge of the anvil.
FREE_GRIP = V((0.420, -0.455, 1.085))
way = V((0.17, -1.02, FACE + 0.03)) - FREE_GRIP
FREE_TURN = (Matrix.Rotation(math.atan2(way.x, -way.y), 3, "Z") @ Matrix.Rotation(math.asin(-way.z / way.length), 3, "X")).to_quaternion()

contact, contact_turn = hammer(SPOT + V((0, 0, 0.002)), 0.0, 27.0)
lift, lift_turn = hammer(SPOT + V((0, 0.01, 0.085)), 6.0, 27.0)
bounce, bounce_turn = hammer(SPOT + V((0, 0.0, 0.060)), 7.0, 27.0)
laid, laid_turn = hammer(V((-0.235, -1.15, FACE + 0.002)), 0.0, 10.0)
top = V((-0.470, -0.060, 1.985))
top_turn = (Matrix.Rotation(math.radians(16), 3, "Z") @ Matrix.Rotation(math.radians(-150), 3, "X")).to_quaternion()
half = V((-0.490, -0.440, 1.640))
half_turn = (Matrix.Rotation(math.radians(22), 3, "Z") @ Matrix.Rotation(math.radians(-66), 3, "X")).to_quaternion()
fall = V((-0.430, -0.520, 1.700))
fall_turn = (Matrix.Rotation(math.radians(24), 3, "Z") @ Matrix.Rotation(math.radians(-108), 3, "X")).to_quaternion()
OUT_R, DOWN_R = V((-0.75, 0.65, -0.25)), V((-0.45, 0.85, -0.25))


def moves(**tracks):
    return {k: Curve(v) for k, v in tracks.items()}


# lean: degrees ahead; twist: degrees to his left; tip: degrees to his right side
WORK = dict(lean=22.0, twist=8.0, tip=2.0)
CLIPS = {
    "forge": (1.6, moves(
        grip=[(0, lift), (0.10, lift), (0.42, half), (0.76, top), (0.92, fall), (1.04, contact), (1.07, contact), (1.17, bounce), (1.34, lift + V((0, 0, -0.012))), (1.6, lift)],
        turn=[(0, lift_turn), (0.10, lift_turn), (0.42, half_turn), (0.76, top_turn), (0.92, fall_turn), (1.04, contact_turn), (1.07, contact_turn), (1.17, bounce_turn), (1.34, lift_turn), (1.6, lift_turn)],
        elbow=[(0, DOWN_R), (0.76, OUT_R), (1.04, DOWN_R), (1.6, DOWN_R)],
        lean=[(0, 22.0), (0.10, 22.0), (0.70, 12.5), (1.02, 27.0), (1.20, 25.0), (1.6, 22.0)],
        twist=[(0, 8.0), (0.12, 8.0), (0.70, -13.0), (0.98, 13.0), (1.20, 11.0), (1.6, 8.0)],
        tip=[(0, 2.0), (0.72, -3.5), (1.02, 4.0), (1.6, 2.0)],
        hips=[(0, V((0, -0.030, -0.030))), (0.70, V((-0.022, 0.012, -0.018))), (1.03, V((0.012, -0.060, -0.058))), (1.22, V((0.008, -0.050, -0.048))), (1.6, V((0, -0.030, -0.030)))],
        nod=[(0, 9.0), (0.74, 15.0), (1.04, 5.0), (1.12, 9.0), (1.6, 9.0)],
        look=[(0, -4.0), (0.70, 9.0), (1.0, -9.0), (1.6, -4.0)])),
    "settle": (1.3, moves(
        grip=[(0, lift), (0.45, laid.lerp(lift, 0.5) + V((-0.03, 0.0, 0.085))), (0.95, laid), (1.3, laid)],
        turn=[(0, lift_turn), (0.45, hammer(V((-0.12, -1.12, FACE + 0.10)), 9.0, 18.0)[1]), (0.95, laid_turn), (1.3, laid_turn)],
        elbow=[(0, DOWN_R), (1.3, DOWN_R)],
        lean=[(0, 22.0), (0.9, 18.0), (1.3, 17.0)], twist=[(0, 8.0), (1.0, 3.0), (1.3, 3.0)], tip=[(0, 2.0), (1.1, -2.0), (1.3, -2.0)],
        hips=[(0, V((0, -0.030, -0.030))), (1.1, V((-0.030, 0.015, -0.030))), (1.3, V((-0.030, 0.015, -0.030)))],
        nod=[(0, 9.0), (1.0, 11.0), (1.3, 11.0)], look=[(0, -4.0), (1.0, -3.0), (1.3, -3.0)])),
    "rest": (4.0, moves(
        grip=[(0, laid), (4, laid)], turn=[(0, laid_turn), (4, laid_turn)], elbow=[(0, DOWN_R), (4, DOWN_R)],
        lean=[(0, 17.0), (1.7, 15.4), (4, 17.0)], twist=[(0, 3.0), (2.0, 2.2), (4, 3.0)], tip=[(0, -2.0), (4, -2.0)],
        hips=[(0, V((-0.030, 0.015, -0.030))), (1.8, V((-0.034, 0.017, -0.026))), (4, V((-0.030, 0.015, -0.030)))],
        # he looks at the piece, then for a while at the fire of it from another side
        nod=[(0, 11.0), (1.0, 4.0), (1.6, 3.0), (2.4, 12.5), (3.2, 13.0), (4, 11.0)], look=[(0, -3.0), (1.0, 7.0), (1.7, 8.0), (2.4, -6.0), (3.2, -6.0), (4, -3.0)])),
    "look_up": (1.5, moves(
        grip=[(0, laid), (1.5, laid)], turn=[(0, laid_turn), (1.5, laid_turn)], elbow=[(0, DOWN_R), (1.5, DOWN_R)],
        # first the head, and only then the chest
        nod=[(0, 11.0), (0.12, 12.0), (0.62, -17.0), (1.0, -13.0), (1.5, -7.0)], look=[(0, -3.0), (0.6, 2.0), (1.5, 0.0)],
        lean=[(0, 17.0), (0.45, 17.0), (1.35, 8.0), (1.5, 8.0)], twist=[(0, 3.0), (0.45, 3.0), (1.4, 0.0), (1.5, 0.0)], tip=[(0, -2.0), (0.4, -2.0), (1.5, -1.0)],
        hips=[(0, V((-0.030, 0.015, -0.030))), (0.4, V((-0.030, 0.015, -0.030))), (1.4, V((-0.026, 0.004, -0.020))), (1.5, V((-0.026, 0.004, -0.020)))])),
    "listen": (4.0, moves(
        grip=[(0, laid), (4, laid)], turn=[(0, laid_turn), (4, laid_turn)], elbow=[(0, DOWN_R), (4, DOWN_R)],
        lean=[(0, 8.0), (1.8, 6.6), (4, 8.0)], twist=[(0, 0.0), (4, 0.0)], tip=[(0, -1.0), (4, -1.0)],
        hips=[(0, V((-0.026, 0.004, -0.020))), (1.8, V((-0.028, 0.006, -0.017))), (4, V((-0.026, 0.004, -0.020)))],
        nod=[(0, -7.0), (1.9, -5.4), (4, -7.0)], look=[(0, 0.0), (1.4, 1.6), (2.8, -1.2), (4, 0.0)])),
    "speak": (3.0, moves(
        grip=[(0, laid), (3, laid)], turn=[(0, laid_turn), (3, laid_turn)], elbow=[(0, DOWN_R), (3, DOWN_R)],
        lean=[(0, 8.0), (0.8, 10.0), (1.6, 8.2), (2.2, 9.2), (3, 8.0)], twist=[(0, 0.0), (0.9, 1.6), (2.0, -1.2), (3, 0.0)], tip=[(0, -1.0), (1.0, 0.0), (3, -1.0)],
        hips=[(0, V((-0.026, 0.004, -0.020))), (0.8, V((-0.022, -0.004, -0.024))), (3, V((-0.026, 0.004, -0.020)))],
        nod=[(0, -7.0), (0.35, -2.0), (0.75, -9.0), (1.25, -4.5), (1.7, -8.5), (2.2, -5.0), (3, -7.0)], look=[(0, 0.0), (0.6, 3.0), (1.4, -3.5), (2.2, 2.0), (3, 0.0)])),
}
FREE = {"forge": Curve([(0, 0.0)]), "settle": Curve([(0.25, 0.0), (1.1, 1.0)]), "rest": Curve([(0, 1.0)]), "look_up": Curve([(0, 1.0)]), "listen": Curve([(0, 1.0)]), "speak": Curve([(0, 1.0)])}
LOOPS = ("forge", "rest", "listen", "speak")


# --- the blow of the library ("chop", art/tripo/blows_moves.glb): hips, trunk, head and the way of the hand. There he strikes over his left
# side and looks to +Y; here it is mirrored for the right arm. The anvil is higher than a log, so he bends less.
CHOP = library.read("blows", 2.20)["chop"]
# second of the clip: second of the blow there
WHEN = Curve([(-0.45, 0.85), (0.0, 1.08), (0.10, 1.14), (0.42, 1.42), (0.76, 1.78), (0.90, 1.93), (1.04, 2.17), (1.12, 2.24), (1.35, 2.42), (1.6, 2.55)])
AGAIN = Curve([(1.10, 0.0), (1.6, 1.0)])
DEEP = 0.50
CHOPPED = {"forge": Curve([(0, 1.0)]), "settle": Curve([(0, 1.0), (0.85, 0.0)]), "rest": Curve([(0, 0.0)]), "look_up": Curve([(0, 0.0)]), "listen": Curve([(0, 0.0)]), "speak": Curve([(0, 0.0)])}
LOOSE = Curve([(0, 0.0), (0.08, 0.0), (0.40, 1.0), (0.84, 1.0), (1.01, 0.0), (1.6, 0.0)])


def seen(q, share=1.0):
    q = Quaternion((q.w, -q.x, q.y, -q.z))
    if q.w < 0:
        q.negate()
    return Quaternion().slerp(q, share)


def chop_at(t):
    f = WHEN.at(t) * FPS
    hip, trunk, face = (seen(CHOP.turn(n, f), k) for n, k in (("hips", 0.55), ("spine", DEEP), ("head", DEEP)))
    move = CHOP.place("hips", f) - CHOP.rest["hips"]
    bend = Quaternion().slerp(hip.inverted() @ trunk, 0.5)
    # the eyes stay on the piece, and the legs never get quite straight
    return V((move.x, -move.y, move.z)) * 0.75 + V((0, 0, -0.028)), hip, bend, bend, trunk.inverted() @ face @ turn(x=15.0)


def chop(t):
    now, again = chop_at(t), AGAIN.at(t)
    if again <= 0:
        return now
    return tuple(a.lerp(b, again) if isinstance(a, V) else a.slerp(b, again) for a, b in zip(now, chop_at(t - 1.6)))


def chop_hand(t):
    f = WHEN.at(t) * FPS
    way = CHOP.place("hand_l", f) - CHOP.place("shoulder_l", f)
    return V((way.x, -way.y, way.z)) * 1.06


def pose_at(clip, t):
    seconds, tracks = CLIPS[clip]
    get = lambda name, when: tracks[name].at(when % seconds if clip in LOOPS else min(max(when, 0.0), seconds))
    lean, twist, tip = (get(k, t) for k in ("lean", "twist", "tip"))
    trunk = turn(x=lean * 0.5, y=-tip * 0.5, z=twist * 0.4)
    chest = turn(x=lean * 0.5, y=-tip * 0.5, z=twist * 0.6)
    nod, look = get("nod", t), get("look", t)
    facing = get("turn", t).normalized()
    right = (wrist("r", get("grip", t), facing), facing, get("elbow", t), 0.5)
    free = FREE[clip].at(t)
    hold, iron = LEFT_GRIP.lerp(FREE_GRIP, free) + V((0, 0, 0.05 * math.sin(math.pi * free))), LEFT_TURN.slerp(FREE_TURN, free)
    left = (wrist("l", hold, iron), iron, V((0.75, 0.55, -0.35)), 0.0)
    # The braids hang down whatever the head does, and arrive a little after it.
    late = t - 0.10
    fall = get("lean", late) + get("nod", late)
    swing = (get("lean", late - 0.05) + get("nod", late - 0.05) - fall) * 0.9
    hang = turn(x=min(max(-fall * 0.85 + swing, -46.0), 5.0), z=0.0)
    if fall < 0:
        # with the head back they would sink in the chest: they stay on it
        hang = turn(x=min(max(-fall * 0.2 + swing, -46.0), 0.0) - 2.0)
    extra = {"chest": chest, "braid_r": hang, "braid_l": hang, "grip_r": Quaternion(), "grip_l": Quaternion(),
             "curl_r": turn(y=CURL["r"][0]), "tip_r": turn(y=CURL["r"][1]), "curl_l": turn(y=-CURL["l"][0]), "tip_l": turn(y=-CURL["l"][1])}
    hips_at, hips_turn, head = get("hips", t), turn(x=lean * 0.12, z=twist * 0.15), turn(x=nod, z=look)
    share = CHOPPED[clip].at(t)
    if share > 0:
        at, at_turn, low, high, face = chop(t)
        hips_at, hips_turn, head = hips_at.lerp(at, share), hips_turn.slerp(at_turn, share), head.slerp(face, share)
        trunk, extra["chest"] = trunk.slerp(low, share), chest.slerp(high, share)
    feet = {s: (at + NEAR, *more) for s, (at, *more) in FEET.items()}
    made = rig.pose(hips_at + NEAR, hips_turn, trunk, head, {"r": right, "l": left}, feet, extra)
    free_arm = LOOSE.at(t) if clip == "forge" else 0.0
    if free_arm > 0:
        # away from the iron the arm goes where the library takes it, and the body carries it
        shoulder = made["arm_r"] @ AT["arm_r"]
        hand = right[0].lerp(shoulder + chop_hand(t), free_arm)
        made = rig.pose(hips_at + NEAR, hips_turn, trunk, head, {"r": (hand, *right[1:]), "l": left}, feet, extra)
    return made


CURL = {"r": (-16.0, -34.0), "l": (-20.0, -40.0)}

if "look" in ARGS:
    folder, wanted = ARGS[ARGS.index("look") + 1], ARGS[ARGS.index("look") + 2]
    import look_at
    look_at.run(globals(), folder, wanted)
    sys.exit()

for clip, (seconds, _tracks) in CLIPS.items():
    limbs.new_action(arm, clip)
    worst = {}
    frames = round(seconds * FPS)
    for f in range(0, frames + 1, 2):
        rig.write(pose_at(clip, f / FPS), f)
        for name, much in rig.strain:
            worst[name] = max(worst.get(name, 0.0), much)
    print("CLIP", clip, seconds, "out of reach:", worst)
arm.animation_data.action = None
for bone in arm.pose.bones:
    bone.matrix_basis = Matrix.Identity(4)
bpy.ops.object.select_all(action="DESELECT")
arm.select_set(True)
body.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT, use_selection=True, export_animations=True, export_animation_mode="ACTIONS", export_force_sampling=False, export_optimize_animation_size=False,
                          export_image_format="AUTO", export_yup=True, export_def_bones=False)
print("DORNAK_DONE", os.path.getsize(OUT))
