"""The playable characters of Crownfall that came as finished bodies: Lutador, Ninja and Ceifador.
They were made with the arms open. The skin stays as it came: motion.STRAIGHT brings the arms down inside each clip,
so the angles are the ones of the first hero. Joints were read with every body at 2 m, right side."""
import math

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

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
    "reaper": {
        "height": 1.94, "faces": 47000, "bright": 1.3, "sole": (-0.10, 0.18),
        "joints": {"shoulder": (0.215, -0.04, 1.55), "elbow": (0.355, -0.04, 1.33), "wrist": (0.485, 0.02, 1.11), "knuckle": (0.532, 0.04, 1.016), "tip": (0.53, 0.05, 0.904),
                   "hips": (0, 0.0, 1.10), "spine": (0, -0.01, 1.22), "head": (0, 0.0, 1.66), "crown": (0, 0.03, 1.94),
                   "hip": (0.12, -0.01, 1.03), "knee": (0.17, 0.01, 0.57), "ankle": (0.205, -0.05, 0.15), "toe": (0.21, 0.15, 0.04)},
        "skirt": ((0, 45, 90, 135, 180, 225, 270, 315), 1.12, 0.76, 0.30, (0.18, 0.14, -0.13), (0.38, 0.19, -0.23)),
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


def motion_smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def build(mm, name):
    data = BODIES[name]
    k = data["height"] / 2.0
    mm.reset()
    kit = mm.forge()
    body = kit["load"](name + "_v1", 180, data["height"], data["faces"], 2048, data["bright"])
    body.name = body.data.name = "Body"
    if "pale" in data:
        soften(body, data["pale"])
    j = {key: Vector(at) * k for key, at in data["joints"].items()}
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
    fists(body, j["knuckle"], j["tip"], (1, -1))
    arm = mm.rig(body, joints=joints, cape={}, extra=extra)
    leg = (j["hip"] - j["knee"]).length + (j["knee"] - j["ankle"]).length
    motion.HEEL, motion.BALL = data["sole"][0] * k, data["sole"][1] * k
    mover = monsters.Beast(arm)
    mover.chains, mover.size = chains, leg / LEG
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


def fighter(mm):
    """Fights with the left side ahead: jab, straight, hook, thrust kick and the punch on the ground."""
    mover, arm, body = build(mm, "fighter")
    ready = ((0.0, 0.0, 0.075), (0.014, 0.016), (-4, 0, -16, -10, 0, -8), (6, 0, 4, 4), {"r": (0.190, -0.215, -36, 22), "l": (-0.180, 0.150, 6, 10)})
    relaxed = motion.RELAXED
    guard = {"arm_r": (34, -10, 16), "fore_r": (118, 0, 0), "hand_r": STILL, "arm_l": (52, 8, -10), "fore_l": (98, 0, 0), "hand_l": STILL}
    loose = {"arm_r": (-4, -14, 8), "fore_r": (22, 0, 0), "hand_r": STILL, "arm_l": (-4, 14, -8), "fore_l": (22, 0, 0), "hand_l": STILL}

    def bob(t):
        late = motion.wave(t, 0.1, 2)
        return {"arm_r": (34 + 5 * late, -10, 16), "fore_r": (110, 0, 0), "arm_l": (46 + 5 * late, 8, -10), "fore_l": (98, 0, 0)}
    steps(mover, guard, loose, ready, relaxed, bob, None)
    raised = {"arm_r": (20, -34, 10), "fore_r": (90, 0, 0), "hand_r": STILL, "arm_l": (24, 34, -10), "fore_l": (90, 0, 0), "hand_l": STILL}
    change(mover, "draw", 22, relaxed, ready, {0: {**loose, **FLAT}, 10: {**raised, "spine": (6, 0, 0), "head": (2, 0, 0)}, 22: {**guard, **FLAT}}, {"r": (1, 11), "l": (9, 20)})
    change(mover, "sheathe", 26, ready, relaxed, {0: {**guard, **FLAT}, 26: {**loose, **FLAT}}, {"l": (2, 13), "r": (12, 24)})
    rest = motion.first(ready, guard, 2.0, 0.3)
    right, left = (0.190, -0.215, -36, 0, 22), (-0.180, 0.150, 6, 0, 10)
    motion.brake(mover, "stop", *braked(mover, ready, rest))
    motion.brake(mover, "stop_relax", *braked(mover, relaxed, motion.first(relaxed, loose, 1.3, 0.8)))
    act = monsters.act
    guard_r = {"arm_r": (40, -4, 22), "fore_r": (122, 0, 0)}
    guard_l = {"arm_l": (46, 4, -20), "fore_l": (118, 0, 0)}
    # Jab: the left foot slides ahead and the shoulder follows the fist.
    act(mover, "attack_1", {
        0: rest,
        2: {"base": (0.01, -0.03, 0.09), "hips": (-2, 0, -8), "spine": (-6, 0, 2), "head": (4, 0, 6), "arm_l": (48, 10, -6), "fore_l": (116, 0, 0), **guard_r},
        5: {"base": (-0.01, 0.10, 0.10), "hips": (-5, 0, -24), "spine": (-10, 4, -24), "head": (8, 0, 42), "arm_l": aimed(44, 90, -40), "fore_l": (4, 0, 0), **guard_r},
        8: {"base": (-0.01, 0.10, 0.10), "hips": (-5, 0, -24), "spine": (-10, 4, -25), "head": (8, 0, 42), "arm_l": aimed(44, 89, -40), "fore_l": (6, 0, 0)},
        18: rest}, {
        "l": [(0, *left, 0), (5, -0.160, 0.560, 4, 0, 8, 0.04), (10, -0.160, 0.560, 4, 0, 8, 0), (18, *left[:1], 0.150 + 0.36, *left[2:], 0)],
        "r": [(0, *right, 0), (3, *right, 0), (9, 0.185, 0.02, -36, -14, 18, 0.02), (18, 0.190, 0.145, -36, 0, 22, 0.02)]}, advance=(0.36, 5), weight=0.4)
    # Straight: the back heel turns out and the whole side goes with the right fist.
    act(mover, "attack_2", {
        0: rest,
        2: {"base": (0.02, -0.03, 0.10), "hips": (-2, 0, -24), "spine": (-6, 0, -20), "head": (4, 0, 38), "arm_r": (24, -14, 6), "fore_r": (124, 0, 0), **guard_l},
        6: {"base": (-0.03, 0.13, 0.13), "hips": (-7, 0, 30), "spine": (-14, -5, 32), "head": (12, 0, -54), "arm_r": aimed(-58, 92, 40), "fore_r": (3, 0, 0), **guard_l},
        9: {"base": (-0.03, 0.13, 0.13), "hips": (-7, 0, 31), "spine": (-14, -5, 34), "head": (12, 0, -56), "arm_r": aimed(-60, 90, 40), "fore_r": (6, 0, 0)},
        22: rest}, {
        "l": [(0, *left, 0), (6, -0.180, 0.540, 8, 0, 14, 0.03), (12, -0.180, 0.540, 8, 0, 14, 0), (21, -0.180, 0.510, 6, 0, 10, 0)],
        "r": [(0, *right, 0), (2, *right, 0), (6, 0.170, 0.02, 4, -34, 8, 0.01), (11, 0.170, 0.02, 4, -34, 8, 0), (22, 0.190, 0.145, -36, 0, 22, 0.02)]}, advance=(0.36, 6), weight=0.4)
    # Hook: the elbow goes up beside the shoulder and the hips throw it across.
    act(mover, "attack_3", {
        0: rest,
        3: {"base": (-0.05, 0.0, 0.15), "hips": (-3, 0, 14), "spine": (-12, 6, 26), "head": (8, 0, -36), "arm_l": aimed(38, 58, -70), "fore_l": (84, 0, 0), **guard_r},
        7: {"base": (0.03, 0.09, 0.10), "hips": (-3, 0, -30), "spine": (-6, 0, -28), "head": (6, 0, 54), "arm_l": aimed(66, 90, -88), "fore_l": (88, 0, 0), **guard_r},
        10: {"base": (0.04, 0.09, 0.10), "hips": (-3, 0, -40), "spine": (-6, 0, -44), "head": (6, 0, 74), "arm_l": aimed(58, 88, -88), "fore_l": (94, 0, 0)},
        24: rest}, {
        "l": [(0, *left, 0), (3, *left, 0), (8, -0.150, 0.460, -34, -26, 8, 0.02), (13, -0.150, 0.460, -34, -26, 8, 0), (22, -0.180, 0.510, 6, 0, 10, 0.02)],
        "r": [(0, *right, 0), (4, *right, 0), (9, 0.200, 0.08, -40, 0, 22, 0.02), (22, 0.190, 0.145, -36, 0, 22, 0)]}, advance=(0.36, 7), weight=0.4)
    # Thrust kick: knee to the chest, the sole goes through, the trunk pays for it.
    act(mover, "attack_4", {
        0: rest,
        6: {"base": (-0.09, 0.05, 0.045), "hips": (6, -4, 6), "spine": (-6, 0, 4), "head": (0, 0, -8), "arm_r": (30, -22, 10), "fore_r": (104, 0, 0), "arm_l": (52, 14, -10), "fore_l": (100, 0, 0)},
        11: {"base": (-0.08, 0.16, 0.055), "hips": (30, -4, 16), "spine": (8, 0, 6), "head": (-30, 0, -20), "arm_r": (-24, -36, 0), "fore_r": (58, 0, 0), "arm_l": (56, 26, 0), "fore_l": (92, 0, 0)},
        15: {"base": (-0.08, 0.17, 0.055), "hips": (31, -4, 17), "spine": (8, 0, 6), "head": (-30, 0, -20), "arm_r": (-28, -38, 0), "fore_r": (54, 0, 0)},
        22: {"base": (-0.04, 0.10, 0.08), "hips": (4, 0, 2), "spine": (-12, 0, 0), "head": (6, 0, -4), "arm_r": (20, -20, 8), "fore_r": (96, 0, 0), "arm_l": (50, 14, -8), "fore_l": (100, 0, 0)},
        35: rest}, {
        "r": [(0, *right, 0), (6, 0.110, 0.30, -4, -14, 10, 0.0, 0.52), (11, 0.030, 1.06, 0, 74, 6, 0.0, 0.93), (14, 0.030, 1.06, 0, 74, 6, 0.0, 0.92), (20, 0.110, 0.42, -6, 0, 10, 0.0, 0.42), (30, 0.190, 0.145, -36, 0, 22, 0.02), (35, 0.190, 0.145, -36, 0, 22, 0)],
        "l": [(0, *left, 0), (6, -0.120, 0.28, 30, 0, 8, 0.02), (24, -0.120, 0.28, 30, 0, 8, 0), (35, -0.180, 0.510, 6, 0, 10, 0.03)]}, advance=(0.36, 11), weight=0.5)
    # Both feet leave the ground for a moment and the right fist goes down with all the weight.
    act(mover, "spin", {
        0: rest,
        8: {"base": (0.0, 0.0, -0.14), "hips": (10, 0, -20), "spine": (18, 0, -34), "head": (-6, 0, 46), "arm_r": (150, -8, -14), "fore_r": (64, 0, 0), "arm_l": (96, 10, 10), "fore_l": (30, 0, 0)},
        10: {"base": (0.0, 0.02, -0.12), "hips": (8, 0, -16), "spine": (14, 0, -30), "head": (-4, 0, 40), "arm_r": (156, -8, -12), "fore_r": (54, 0, 0)},
        14: {"base": (0.02, 0.10, 0.50), "hips": (-30, 0, 14), "spine": (-50, 10, 24), "head": (50, 0, -24), "arm_r": (86, 0, 4), "fore_r": (4, 0, 0), "arm_l": (-34, 40, 0), "fore_l": (40, 0, 0)},
        24: {"base": (0.02, 0.09, 0.50), "hips": (-29, 0, 14), "spine": (-48, 10, 24), "head": (44, 0, -22), "arm_r": (84, 0, 4), "fore_r": (8, 0, 0), "arm_l": (-30, 38, 0), "fore_l": (44, 0, 0)},
        33: {"base": (0.0, 0.03, 0.22), "hips": (-12, 0, 0), "spine": (-26, 0, 6), "head": (20, 0, -6), "arm_r": (40, -8, 10), "fore_r": (70, 0, 0), "arm_l": (30, 14, -6), "fore_l": (80, 0, 0)},
        42: rest}, {
        "l": [(0, *left, 0), (4, *left, 0), (9, -0.20, 0.20, 6, -20, 14, 0.0, 0.14), (14, -0.24, 0.34, 12, 0, 18, 0), (28, -0.24, 0.34, 12, 0, 18, 0), (41, *left, 0.03)],
        "r": [(0, *right, 0), (4, *right, 0), (9, 0.20, -0.20, -20, -40, 14, 0.0, 0.16), (14, 0.21, -0.30, -14, -56, 10, 0), (26, 0.21, -0.30, -14, -56, 10, 0), (40, *right, 0.03)]}, weight=0.4)
    motion.struck(mover, rest, right, left, act)
    dodge(mm, mover, arm, body, guard)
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


ALL = {"fighter": fighter}
