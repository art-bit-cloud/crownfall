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
    """Low and quick, one blade after the other."""
    mover, arm, body = build(mm, "ninja")
    act = monsters.act
    ready = ((0.0, 0.02, 0.115), (0.018, 0.018), (-5, 0, 12, -16, 0, 6), (10, 0, -4, 5), {"r": (0.200, 0.150, -10, 16), "l": (-0.195, -0.220, 36, 26)})
    relaxed = ((0.030, -0.005, 0.026), (0.010, 0.004), (0, 3.0, 6, -1, -1.6, -3), (4, 0, 4, 15), {"r": (0.095, -0.08, -14, 8), "l": (-0.130, 0.045, 9, 8)})
    low = (-34, 0.42, 0.98, 16, 14, 0)
    guard = {"blade_r": low, "blade_l": (40, 0.32, 1.06, -34, 34, 0)}
    loose = {"arm_r": (-3, -10, 6), "fore_r": (16, 0, 0), "hand_r": STILL, "arm_l": (-3, 10, -6), "fore_l": (16, 0, 0), "hand_l": STILL}

    def walking(t):
        s = motion.wave(t, 0.06)
        return {"blade_r": (-40 - 4 * s, 0.36, 0.90 + 0.01 * s, 4, -16 + 3 * s, 0), "blade_l": (40 - 4 * s, 0.36, 0.90 - 0.01 * s, -4, -16 - 3 * s, 0)}

    def running(t):
        # both blades trail behind
        s = motion.wave(t, 0.1)
        return {"blade_r": (-118 - 10 * s, 0.36, 0.98 + 0.03 * s, -168, 8 + 5 * s, 0), "blade_l": (118 - 10 * s, 0.36, 0.98 - 0.03 * s, 168, 8 - 5 * s, 0)}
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
    right, left = (0.200, 0.150, -10, 0, 16), (-0.195, -0.220, 36, 0, 26)
    tucked = (44, 0.30, 1.12, -40, 44, 0)
    # Right blade down to the left.
    after = {"base": (0.02, 0.06, 0.13), "hips": (-3, 0, 18), "spine": (-14, 0, 34), "head": (8, 0, -42), "blade_r": (58, 0.40, 0.92, 118, -14, 90), "blade_l": (62, 0.34, 1.16, 96, 26, 60)}
    act(mover, "attack_1", {
        0: rest,
        2: {"base": (-0.02, -0.02, 0.13), "hips": (0, 0, -16), "spine": (-6, 0, -36), "head": (4, 0, 44), "blade_r": (-68, 0.40, 1.46, -112, 42, 50), "blade_l": tucked},
        5: {"base": (0.0, 0.08, 0.13), "hips": (-5, 0, 6), "spine": (-14, 4, -4), "head": (8, 0, 4), "blade_r": (-18, 0.56, 1.28, -26, 12, 70), "blade_l": tucked},
        7: {"base": (0.03, 0.12, 0.15), "hips": (-6, 0, 24), "spine": (-18, 4, 36), "head": (12, 0, -46), "blade_r": (36, 0.52, 1.02, 66, -12, 84), "blade_l": (58, 0.34, 1.14, 40, 30, 30)},
        11: after, 17: rest}, lunge(right, left, "r", (1, 6, 11, 17)), advance=(0.4, 5))
    # Left blade down to the right.
    after_left = {"base": (-0.02, 0.06, 0.13), "hips": (-3, 0, -18), "spine": (-14, 0, -34), "head": (8, 0, 42), "blade_l": (-58, 0.40, 0.92, -118, -14, -90), "blade_r": (-62, 0.36, 1.10, -96, 16, 0)}
    act(mover, "attack_2", {
        0: after,
        2: {"base": (0.02, -0.01, 0.13), "hips": (0, 0, 18), "spine": (-6, 0, 38), "head": (4, 0, -46), "blade_l": (68, 0.40, 1.46, 112, 42, -50), "blade_r": (30, 0.36, 1.0, 60, 6, 60)},
        5: {"base": (0.0, 0.08, 0.13), "hips": (-5, 0, -6), "spine": (-14, -4, 4), "head": (8, 0, -4), "blade_l": (18, 0.56, 1.28, 26, 12, -70), "blade_r": (-30, 0.36, 1.0, -20, 10, 20)},
        7: {"base": (-0.03, 0.12, 0.15), "hips": (-6, 0, -24), "spine": (-18, -4, -36), "head": (12, 0, 46), "blade_l": (-36, 0.52, 1.02, -66, -12, -84), "blade_r": (-58, 0.36, 1.08, -70, 14, 0)},
        11: after_left, 17: rest}, {
        "l": [(0, -0.195, -0.340, 30, -8, 18, 0), (1, -0.195, -0.340, 30, -14, 18, 0), (6, -0.150, 0.640, 6, 0, 6, 0.08), (11, -0.150, 0.640, 10, 0, 8, 0), (17, -0.195, 0.180, 36, 0, 26, 0.05)],
        "r": [(0, 0.150, 0.240, -4, 0, 6, 0), (9, 0.165, 0.240, -30, -26, 12, 0), (11, 0.165, 0.240, -30, -12, 14, 0), (17, 0.200, 0.550, -10, 0, 16, 0.05)]}, advance=(0.4, 5))
    # Right blade rises back from the left, with a whole turn of the trunk.
    act(mover, "attack_3", {
        0: after_left,
        3: {"base": (0.0, 0.0, 0.20), "hips": (-4, 0, 14), "spine": (-20, 0, 34), "head": (14, 0, -44), "blade_r": (52, 0.40, 0.88, 120, -22, -70), "blade_l": (40, 0.30, 1.10, 70, 20, -40)},
        6: {"base": (0.0, 0.08, 0.13), "hips": (-3, 0, -4), "spine": (-8, 0, 4), "head": (6, 0, 0), "blade_r": (4, 0.56, 1.16, 14, 8, -70), "blade_l": (50, 0.34, 1.10, 40, 24, -20)},
        8: {"base": (-0.02, 0.11, 0.08), "hips": (0, 0, -22), "spine": (2, -4, -32), "head": (-2, 0, 44), "blade_r": (-50, 0.54, 1.52, -76, 38, -80), "blade_l": (62, 0.36, 1.06, 50, 16, 0)},
        12: {"base": (-0.02, 0.10, 0.09), "hips": (0, 0, -22), "spine": (0, -4, -40), "head": (0, 0, 52), "blade_r": (-72, 0.46, 1.56, -124, 44, -84), "blade_l": (64, 0.36, 1.06, 54, 14, 0)},
        18: rest}, lunge(right, left, "r", (1, 7, 12, 18)), advance=(0.4, 6))
    # Both blades high and down in a cross.
    act(mover, "attack_4", {
        0: {"base": (-0.02, 0.08, 0.10), "hips": (0, 0, -18), "spine": (0, -4, -34), "head": (0, 0, 46), "blade_r": (-70, 0.44, 1.50, -110, 44, -60), "blade_l": (60, 0.36, 1.06, 50, 14, 0)},
        5: {"base": (0.0, 0.02, 0.06), "hips": (6, 0, 0), "spine": (14, 0, 0), "head": (-10, 0, 0), **pair((-34, 0.26, 1.84, -26, 122, 0))},
        8: {"base": (0.0, 0.12, 0.10), "hips": (-6, 0, 0), "spine": (-16, 0, 0), "head": (10, 0, 0), **pair((-14, 0.52, 1.42, -14, 26, 24))},
        11: {"base": (0.0, 0.17, 0.22), "hips": (-14, 0, 0), "spine": (-34, 0, 0), "head": (34, 0, 0), **pair((26, 0.50, 0.98, 46, -24, 50))},
        17: {"base": (0.0, 0.16, 0.21), "hips": (-13, 0, 0), "spine": (-32, 0, 0), "head": (32, 0, 0), **pair((40, 0.44, 0.94, 78, -20, 60))},
        26: rest}, lunge(right, left, "r", (2, 10, 18, 26)), advance=(0.4, 8))
    twirl(mover, rest, right, left, 26, {"blade_r": (-82, 0.56, 1.22, -100, 2, 90), "blade_l": (82, 0.56, 1.16, 60, 2, 90)})
    motion.struck(mover, plain, right, left, act)
    dodge(mm, mover, arm, body, fists)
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
    """Wide and slow: the two scythes go around him in the same way."""
    mover, arm, body = build(mm, "reaper")
    act = monsters.act
    ready = ((0.0, 0.010, 0.070), (0.020, 0.012), (-3, 0, 10, -10, 0, 4), (6, 0, -2, 8), {"r": (0.210, 0.130, -10, 14), "l": (-0.215, -0.190, 34, 24)})
    relaxed = motion.RELAXED
    guard = {"blade_r": (-52, 0.42, 1.00, -8, 10, 20), "blade_l": (52, 0.42, 1.06, 8, 30, -20)}
    loose = {"arm_r": (-4, -13, 8), "fore_r": (16, 0, 0), "hand_r": STILL, "arm_l": (-4, 13, -8), "fore_l": (16, 0, 0), "hand_l": STILL}

    def walking(t):
        s = motion.wave(t, 0.06)
        return {"blade_r": (-62 - 4 * s, 0.38, 0.92 + 0.01 * s, -12, 2 + 4 * s, 10), "blade_l": (62 - 4 * s, 0.38, 0.92 - 0.01 * s, 12, 2 - 4 * s, -10)}

    def running(t):
        s = motion.wave(t, 0.1)
        return {"blade_r": (-106 - 12 * s, 0.42, 1.00 + 0.03 * s, -150, 4 + 6 * s, 30), "blade_l": (106 - 12 * s, 0.42, 1.00 - 0.03 * s, 150, 4 - 6 * s, -30)}
    steps(mover, guard, loose, ready, relaxed, walking, running)
    rest = motion.first(ready, guard, 2.0, 0.3)
    plain = mover.settled(rest)
    fists = {bone: value for bone, value in plain.items() if bone[:3] in ("arm", "for", "han", "gri")}
    back = reached(mover, (-4, 0, 0), **pair((-66, 0.30, 1.66, -10, 96, 0)))
    wide = reached(mover, (0, 0, 0), **pair((-64, 0.50, 1.30, -40, 26, 0)))
    change(mover, "draw", 22, relaxed, ready, {0: {**loose, **FLAT}, 9: {**back, "head": STILL}, 15: {**wide, "head": STILL}, 22: {**fists, **FLAT}}, {"r": (1, 11), "l": (9, 20)})
    change(mover, "sheathe", 26, ready, relaxed, {0: {**fists, **FLAT}, 8: {**wide, "head": STILL}, 15: {**back, "head": STILL}, 26: {**loose, **FLAT}}, {"l": (2, 13), "r": (12, 24)})
    motion.brake(mover, "stop", *braked(mover, ready, plain))
    motion.brake(mover, "stop_relax", *braked(mover, relaxed, motion.first(relaxed, loose, 1.3, 0.8)))
    right, left = (0.210, 0.130, -10, 0, 14), (-0.215, -0.190, 34, 0, 24)
    # Both go around to the left: the right one cuts and the left one opens the way.
    after = {"base": (0.03, 0.05, 0.10), "hips": (-3, 0, 20), "spine": (-12, 0, 44), "head": (6, 0, -50), "blade_r": (66, 0.42, 1.10, 132, 0, 90), "blade_l": (88, 0.46, 1.22, 150, 12, 90)}
    act(mover, "attack_1", {
        0: rest,
        6: {"base": (-0.03, -0.04, 0.12), "hips": (2, 0, -22), "spine": (0, -5, -46), "head": (0, 0, 56), "blade_r": (-92, 0.50, 1.28, -138, 16, 80), "blade_l": (-4, 0.38, 1.16, -50, 6, 90)},
        10: {"base": (0.0, 0.05, 0.11), "hips": (-3, 0, 0), "spine": (-10, 0, -18), "head": (4, 0, 20), "blade_r": (-52, 0.58, 1.22, -72, 4, 90), "blade_l": (34, 0.50, 1.20, 20, 4, 90)},
        13: {"base": (0.03, 0.10, 0.13), "hips": (-6, 0, 24), "spine": (-16, 5, 32), "head": (10, 0, -40), "blade_r": (22, 0.60, 1.14, 44, -4, 90), "blade_l": (78, 0.56, 1.20, 104, 4, 90)},
        17: {"base": (0.03, 0.10, 0.13), "hips": (-5, 0, 28), "spine": (-15, 4, 52), "head": (9, 0, -60), "blade_r": (60, 0.48, 1.12, 112, -2, 90), "blade_l": (92, 0.50, 1.24, 146, 8, 90)},
        23: after, 31: rest}, lunge(right, left, "r", (2, 11, 23, 31)), advance=(0.4, 10))
    after_left = {key: mirrored(after["blade_l" if key == "blade_r" else "blade_r"]) if key.startswith("blade") else ((-value[0], *value[1:]) if key == "base" else (value[0], -value[1], -value[2])) for key, value in after.items()}
    flip = lambda pose: {("blade_l" if key == "blade_r" else "blade_r" if key == "blade_l" else key): mirrored(value) if key.startswith("blade") else ((-value[0], *value[1:]) if key == "base" else (value[0], -value[1], -value[2])) for key, value in pose.items()}
    act(mover, "attack_2", {
        0: after,
        6: flip({"base": (-0.03, -0.02, 0.12), "hips": (2, 0, -22), "spine": (0, -5, -46), "head": (0, 0, 56), "blade_r": (-92, 0.50, 1.28, -138, 16, 80), "blade_l": (-4, 0.38, 1.16, -50, 6, 90)}),
        10: flip({"base": (0.0, 0.05, 0.11), "hips": (-3, 0, 0), "spine": (-10, 0, -18), "head": (4, 0, 20), "blade_r": (-52, 0.58, 1.22, -72, 4, 90), "blade_l": (34, 0.50, 1.20, 20, 4, 90)}),
        13: flip({"base": (0.03, 0.10, 0.13), "hips": (-6, 0, 24), "spine": (-16, 5, 32), "head": (10, 0, -40), "blade_r": (22, 0.60, 1.14, 44, -4, 90), "blade_l": (78, 0.56, 1.20, 104, 4, 90)}),
        17: flip({"base": (0.03, 0.10, 0.13), "hips": (-5, 0, 28), "spine": (-15, 4, 52), "head": (9, 0, -60), "blade_r": (60, 0.48, 1.12, 112, -2, 90), "blade_l": (92, 0.50, 1.24, 146, 8, 90)}),
        23: after_left, 31: rest}, {
        "l": [(0, -0.215, -0.340, 30, -8, 18, 0), (2, -0.215, -0.340, 30, -14, 18, 0), (11, -0.150, 0.640, 6, 0, 6, 0.09), (23, -0.150, 0.640, 10, 0, 8, 0), (31, -0.215, 0.210, 34, 0, 24, 0.05)],
        "r": [(0, 0.150, 0.240, -4, 0, 6, 0), (13, 0.165, 0.240, -30, -26, 12, 0), (23, 0.165, 0.240, -30, -12, 14, 0), (31, 0.210, 0.530, -10, 0, 14, 0.05)]}, advance=(0.4, 10))
    # The harvest: arms wide open, and both points close ahead.
    act(mover, "attack_3", {
        0: after_left,
        9: {"base": (0.0, -0.02, 0.06), "hips": (6, 0, 0), "spine": (14, 0, 0), "head": (-6, 0, 0), **pair((-96, 0.52, 1.50, -128, 30, 70))},
        12: {"base": (0.0, 0.08, 0.10), "hips": (-2, 0, 0), "spine": (-6, 0, 0), "head": (4, 0, 0), **pair((-60, 0.58, 1.36, -76, 12, 84))},
        16: {"base": (0.0, 0.17, 0.20), "hips": (-12, 0, 0), "spine": (-30, 0, 0), "head": (30, 0, 0), **pair((6, 0.54, 1.06, 26, -8, 90))},
        24: {"base": (0.0, 0.16, 0.19), "hips": (-11, 0, 0), "spine": (-28, 0, 0), "head": (28, 0, 0), **pair((26, 0.44, 1.02, 64, -4, 90))},
        38: rest}, lunge(right, left, "r", (3, 14, 25, 38)), advance=(0.4, 12))
    twirl(mover, rest, right, left, 38, {"blade_r": (-84, 0.60, 1.26, -92, 4, 90), "blade_l": (84, 0.60, 1.18, 76, 0, 90)}, lost=0.13)
    motion.struck(mover, plain, right, left, act)
    dodge(mm, mover, arm, body, fists)
    return arm


def warrior(mm, arm, body, loose, reach, raised):
    """The first hero, now with a sword as long as himself: both hands on the handle, and the whole body behind each blow."""
    mover = motion.Mover(arm)
    mover.size = 1.0
    mover.handle = 0.24
    act = motion.act
    ready = ((0.0, 0.0, 0.085), (0.016, 0.010), (-4, 0, -8, -9, 0, -14), (6, 0, 8, 4), {"r": (0.200, -0.200, -34, 22), "l": (-0.185, 0.130, 8, 12)})
    relaxed = motion.RELAXED
    # the point low ahead, the handle beside the right hip
    guard = {"blade": (-18, 0.36, 1.05, 20, -17, 0)}

    def walking(t):
        s = motion.wave(t, 0.06)
        return {"blade": (-30 + 3 * s, 0.34, 1.02 + 0.012 * s, 14 + 3 * s, -14 + 1.5 * s, 0)}

    def running(t):
        # on the shoulder, held by one hand
        s = motion.wave(t, 0.1, 2)
        return {"blade_r": (-24, 0.36, 1.30 + 0.012 * s, 172, 34 + 2.5 * s, 180), **motion.run_arms(t, "l")}
    motion.stand(mover, "relax", 360, 2, relaxed, loose, 1.3, 0.8)
    motion.stand(mover, "idle", 200, 2, ready, guard, 1.8, 0.3)
    swing = lambda t: {**motion.walk_arms(t, "r"), **motion.walk_arms(t, "l")}
    pump = lambda t: {**motion.run_arms(t, "r"), **motion.run_arms(t, "l")}
    motion.travel(mover, "walk", motion.WALK_FRAMES, motion.WALK_SPEED, motion.WALK, walking, 0.38)
    motion.travel(mover, "walk_relax", motion.WALK_FRAMES, motion.WALK_SPEED, motion.WALK, swing, 0.38)
    motion.travel(mover, "run", motion.RUN_FRAMES, motion.RUN_SPEED, motion.RUN, running, 0.6)
    motion.travel(mover, "run_relax", motion.RUN_FRAMES, motion.RUN_SPEED, motion.RUN, pump, 0.6)
    rest = motion.first(ready, guard, 1.8, 0.3)
    plain = mover.settled(rest)
    fists = {bone: value for bone, value in plain.items() if bone[:3] in ("arm", "for", "han", "gri")}
    motion.change(mover, "draw", 22, relaxed, ready, {0: {**loose, **FLAT}, 8: reach, 13: raised, 22: {**fists, **FLAT}}, {"r": (1, 11), "l": (9, 20)})
    motion.change(mover, "sheathe", 26, ready, relaxed, {0: {**fists, **FLAT}, 9: raised, 15: reach, 26: {**loose, **FLAT}}, {"l": (2, 13), "r": (12, 24)})
    motion.brake(mover, "stop", ready, plain, True)
    motion.brake(mover, "stop_relax", relaxed, motion.first(relaxed, loose, 1.3, 0.8), False)
    right, left = (0.200, -0.200, -34, 0, 22), (-0.185, 0.130, 8, 0, 12)
    # The blade goes back, the hips start and the steel comes after them, from the right to the left.
    after = {"base": (-0.02, 0.05, 0.12), "hips": (-3, 0, 22), "spine": (-12, 0, 46), "head": (6, 0, -56), "blade": (64, 0.40, 1.16, 128, 10, 90)}
    act(mover, "attack_1", {
        0: rest,
        8: {"base": (0.05, -0.08, 0.13), "hips": (2, 0, -28), "spine": (2, -6, -46), "head": (0, 0, 66), "blade": (-76, 0.36, 1.22, -152, 14, 70)},
        11: {"base": (0.03, -0.03, 0.14), "hips": (-2, 0, -10), "spine": (-6, -3, -36), "head": (4, 0, 42), "blade": (-54, 0.42, 1.22, -112, 5, 86)},
        15: {"base": (-0.02, 0.12, 0.15), "hips": (-6, 0, 16), "spine": (-16, 4, 16), "head": (10, 0, -28), "blade": (4, 0.52, 1.16, 6, -3, 90)},
        18: {"base": (-0.03, 0.14, 0.17), "hips": (-6, 0, 26), "spine": (-18, 5, 40), "head": (12, 0, -56), "blade": (40, 0.46, 1.12, 82, -4, 90)},
        22: {"base": (-0.03, 0.12, 0.16), "hips": (-5, 0, 27), "spine": (-15, 3, 50), "head": (9, 0, -62), "blade": (62, 0.40, 1.14, 124, 4, 90)},
        27: after, 37: rest}, {
        "l": [(0, *left, 0), (7, *left, 0), (14, -0.180, 0.600, 8, 0, 10, 0.08), (27, -0.180, 0.600, 8, 0, 10, 0), (37, -0.185, 0.530, 8, 0, 12, 0.01)],
        "r": [(0, *right, 0), (10, *right, 0), (17, 0.190, -0.020, -8, -34, 10, 0.02), (27, 0.190, -0.020, -20, -16, 16, 0), (37, 0.200, 0.200, -34, 0, 22, 0.04)]}, (0.4, 13), 0.5)
    # Back from the left with the weight that stayed there: the right foot passes.
    after_left = {"base": (0.02, 0.05, 0.12), "hips": (-3, 0, -22), "spine": (-10, 0, -46), "head": (6, 0, 58), "blade": (-64, 0.38, 1.18, -128, 10, -90)}
    act(mover, "attack_2", {
        0: after,
        8: {"base": (-0.05, -0.05, 0.13), "hips": (2, 0, 28), "spine": (0, 6, 50), "head": (0, 0, -68), "blade": (78, 0.38, 1.26, 154, 16, -76)},
        11: {"base": (-0.03, 0.0, 0.14), "hips": (-2, 0, 10), "spine": (-6, 3, 38), "head": (4, 0, -44), "blade": (54, 0.42, 1.24, 112, 6, -86)},
        15: {"base": (0.02, 0.12, 0.15), "hips": (-6, 0, -16), "spine": (-16, -4, -14), "head": (10, 0, 28), "blade": (-4, 0.52, 1.16, -6, -3, -90)},
        18: {"base": (0.03, 0.14, 0.17), "hips": (-6, 0, -26), "spine": (-18, -5, -38), "head": (12, 0, 58), "blade": (-40, 0.45, 1.12, -82, -4, -90)},
        22: {"base": (0.03, 0.12, 0.16), "hips": (-5, 0, -27), "spine": (-14, -3, -50), "head": (9, 0, 66), "blade": (-62, 0.38, 1.15, -124, 4, -90)},
        27: after_left, 37: rest}, {
        "r": [(0, 0.190, -0.420, -20, -16, 16, 0), (6, 0.190, -0.420, -14, -30, 12, 0), (14, 0.170, 0.600, -8, 0, 8, 0.09), (27, 0.170, 0.600, -8, 0, 8, 0), (37, 0.200, 0.200, -34, 0, 22, 0.05)],
        "l": [(0, -0.180, 0.200, 8, 0, 10, 0), (12, -0.180, 0.200, 14, -8, 12, 0), (18, -0.180, 0.200, 30, -26, 14, 0), (27, -0.180, 0.200, 28, -10, 14, 0), (37, -0.185, 0.530, 8, 0, 12, 0.04)]}, (0.4, 13), 0.5)
    # Over the head and down on the ground with the knees under it.
    act(mover, "attack_3", {
        0: after_left,
        9: {"base": (0.02, -0.02, 0.06), "hips": (4, 0, -10), "spine": (10, 0, -16), "head": (-6, 0, 22), "blade": (-16, 0.30, 1.66, -40, 112, 0)},
        14: {"base": (0.0, -0.05, 0.05), "hips": (8, 0, -4), "spine": (18, 0, -4), "head": (-14, 0, 8), "blade": (-4, 0.24, 1.86, -4, 142, 0)},
        16: {"base": (0.0, 0.04, 0.06), "hips": (2, 0, 0), "spine": (6, 0, 0), "head": (-4, 0, 0), "blade": (0, 0.36, 1.84, 0, 106, 0)},
        19: {"base": (0.0, 0.15, 0.14), "hips": (-10, 0, 0), "spine": (-20, 0, 0), "head": (18, 0, 0), "blade": (0, 0.58, 1.46, 0, 22, 0)},
        21: {"base": (0.0, 0.18, 0.24), "hips": (-16, 0, 0), "spine": (-34, 0, 0), "head": (36, 0, 0), "blade": (0, 0.56, 1.02, 0, -20, 0)},
        24: {"base": (0.0, 0.17, 0.22), "hips": (-15, 0, 0), "spine": (-32, 0, 0), "head": (34, 0, 0), "blade": (0, 0.55, 1.03, 0, -17, 0)},
        34: {"base": (0.0, 0.16, 0.22), "hips": (-14, 0, 0), "spine": (-31, 0, 0), "head": (33, 0, 0), "blade": (0, 0.54, 1.02, 0, -18, 0)},
        49: rest}, {
        "l": [(0, -0.180, -0.200, 28, -10, 14, 0), (8, -0.180, -0.200, 24, -20, 12, 0), (19, -0.170, 0.640, 6, 0, 8, 0.16), (35, -0.170, 0.640, 6, 0, 8, 0), (49, -0.185, 0.530, 8, 0, 12, 0.03)],
        "r": [(0, 0.170, 0.200, -8, 0, 8, 0), (13, 0.170, 0.200, -12, -8, 10, 0), (20, 0.180, 0.060, -14, -46, 8, 0.03), (35, 0.180, 0.060, -16, -44, 8, 0), (47, 0.200, 0.200, -34, 0, 22, 0.05)]}, (0.4, 18), 0.4)
    twirl(mover, rest, right, left, 34, {"blade": (-46, 0.50, 1.18, -62, 0, 90)}, lost=0.13)
    motion.struck(mover, plain, right, left)
    mm.roll(arm, body, fists)


def glove(mm):
    """The two gloves of the Lutador, turned as his hands are in the skin and with the wrist at the origin."""
    mover, arm, body = build(mm, "fighter")
    turns = {s: motion.STRAIGHT["hand_" + s].transposed().to_4x4() for s in "rl"}
    import gear
    gear.weapon("fists", {"Right": turns["r"], "Left": turns["l"]})


ALL = {"fighter": fighter, "ninja": ninja, "reaper": reaper}
