"""How the warrior gets up from the field of the dead, held by the sword that is stuck beside him. One clip for the whole of it, on the time
of the opening (Opening.WAKE is its start), for every body with our bones, and the open gauntlet of art/gauntlet.py with the same clip.
Usage: blender -b --factory-startup --python art/awakening.py [-- look <folder> "<second:az,el,dist,x,y,z>;..."]
Writes assets/models/awakening_warrior.glb. The sword stays where it is planted because its bone is moved against the hand until he holds it."""
import math
import os
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import gauntlet
import limbs
from limbs import Curve, turn

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
MODELS = os.path.join(os.path.dirname(HERE), "assets", "models")
OUT = os.path.join(MODELS, "awakening_warrior.glb")
V = Vector
FPS = 60
LONG = 29.4
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = FPS
bpy.ops.import_scene.gltf(filepath=os.path.join(MODELS, "set_eagle_male.glb"))
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
arm.name = "Rig"
arm.matrix_world = Matrix.Identity(4)
suit = [o for o in bpy.data.objects if o.type == "MESH"]
REST = {b.name: b.head_local.copy() for b in arm.data.bones}

# --- the fingers, on the same bones ----------------------------------------------------------------------------------------------------
glove = gauntlet.build()
glove.data.transform(Matrix.Translation(REST["hand_l"]))
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
for name, (parent, head, tail) in gauntlet.joints().items():
    bone = arm.data.edit_bones.new(name)
    bone.head, bone.tail = head + REST["hand_l"], tail + REST["hand_l"]
    bone.parent = arm.data.edit_bones[parent]
bpy.ops.object.mode_set(mode="OBJECT")
glove.parent = arm
glove.modifiers.new("Rig", "ARMATURE").object = arm
rig = limbs.Body(arm, (0, 1, 0))
AT = rig.at


def basis(x, y, z):
    return Matrix((x, y, z)).transposed().to_quaternion()


def hand(side, fingers, palm):
    """The turn of a hand from where its fingers and its palm look."""
    z = -fingers.normalized()
    x = palm.normalized() * (1 if side == "l" else -1)
    x = (x - z * x.dot(z)).normalized()
    return basis(x, z.cross(x), z)


def foot(toes, sole=V((0, 0, -1))):
    y = toes.normalized()
    z = -(sole - y * sole.dot(y)).normalized()
    return basis(y.cross(z), y, z)


# --- the sword -----------------------------------------------------------------------------------------------------------------------------
PLANT = V((0.300, 0.400, 1.250))
BLADE = V((-0.05, 0.16, -0.985)).normalized()
# where the guard points; diagonal, so that the fist that pulls it out can come from the side
GUARD = V((0.70, -0.70, 0.0))
GUARD = (GUARD - BLADE * GUARD.dot(BLADE)).normalized()
PLANTED = basis(BLADE.cross(GUARD), BLADE, GUARD)
HOLD = REST["grip_r"] - REST["hand_r"]


def fist_on(place, facing):
    """Where the wrist is when the fist closes on this place."""
    return place - facing @ HOLD


# like a staff: thumb up, the fingers around it from the right
STAFF = basis((-BLADE).cross(V((0.25, -0.93, 0.10)).normalized()).normalized(), -BLADE, V((0, 0, 1)))
_f = V((-0.30, 0.95, 0.0))
_f = (_f - BLADE * _f.dot(BLADE)).normalized()
STAFF = basis((-BLADE).cross(-_f), -BLADE, -_f)
STAFF_HIGH = PLANT - BLADE * 0.035
TAKE = 27.05

# --- the poses. Seconds of the clip -----------------------------------------------------------------------------------------------------------
HIPS = AT["hips"]


def hips(x, y, z):
    return V((x, y, z)) - HIPS


FLAT = hand("l", V((0.10, 1, -0.075)), V((0, 0, -1)))
FIST_DOWN = hand("r", V((-0.25, 1, -0.05)), V((-0.35, 0, -1)))
KNEE = hand("l", V((0.42, 0.80, -0.45)), V((0.15, -0.35, -1)))
SIDE_L = hand("l", V((0.05, 0.10, -1)), V((1, 0.15, 0)))
READ = hand("l", V((0.42, 0.66, 0.50)), V((-0.28, -0.45, 0.85)))
PULL = PLANTED
AWAY = hand("r", V((0.05, 0.62, -0.75)), V((-1, 0.0, 0.05)))

T = dict(
    hips=[(0, hips(-0.01, -0.640, 0.185)), (4.8, hips(-0.01, -0.640, 0.185)), (5.6, hips(-0.01, -0.640, 0.190)), (6.2, hips(0.0, -0.640, 0.195)), (7.2, hips(0.02, -0.560, 0.300)), (8.2, hips(0.05, -0.430, 0.500)),
          (9.0, hips(0.035, -0.300, 0.545)), (10.1, hips(0.030, -0.285, 0.530)), (11.0, hips(0.030, -0.290, 0.525)), (11.8, hips(0.030, -0.170, 0.590)), (12.7, hips(0.035, -0.080, 0.780)), (13.3, hips(0.045, -0.070, 0.800)), (14.3, hips(0.030, -0.070, 0.930)),
          (15.0, hips(0.022, -0.075, 0.955)), (17.5, hips(0.020, -0.078, 0.948)), (20.0, hips(0.020, -0.075, 0.955)), (22.0, hips(0.012, -0.070, 0.975)), (26.5, hips(0.012, -0.070, 0.975)), (27.3, hips(0.000, -0.130, 0.945)), (28.05, hips(0.010, -0.075, 0.990)), (28.8, hips(0, -0.065, 0.985)), (29.4, hips(0, -0.062, 0.990))],
    hips_turn=[(0, turn(-90, 0, 0)), (5.0, turn(-90, 0, 0)), (6.2, turn(-87, 0, 0)), (7.2, turn(-77, 0, 3)), (8.2, turn(-50, 0, 8)), (9.0, turn(-22, 0, 8)), (10.1, turn(-17, 0, 6)), (11.0, turn(-18, 0, 6)), (11.8, turn(-34, 0, 5)), (12.7, turn(-36, 0, 3)),
               (13.3, turn(-32, 0, 3)), (14.3, turn(-15, 0, 2)), (15.0, turn(-10, 0, 2)), (20.0, turn(-9, 0, 2)), (22.0, turn(-5, 0, 0)), (26.5, turn(-5, 0, 0)), (27.3, turn(-9, 0, -4)), (28.05, turn(2, 0, 4)), (28.8, turn(-3, 0, 0)), (29.4, turn(-3, 0, 0))],
    spine=[(0, turn(0, 0, 0)), (4.7, turn(0, 0, 0)), (5.15, turn(11, 0, 0)), (5.7, turn(5, 0, 0)), (6.3, turn(14, 0, 0)), (7.2, turn(24, 0, 0)), (8.2, turn(16, 0, -6)), (9.0, turn(-12, 0, -8)), (10.1, turn(-24, 0, -6)), (10.55, turn(-19, 0, -6)), (11.0, turn(-24, 0, -6)), (11.8, turn(-18, 0, -6)),
           (12.7, turn(-12, 0, -4)), (13.3, turn(-16, 0, -4)), (14.3, turn(-13, 0, -3)), (15.0, turn(-14, 0, -2)), (17.5, turn(-11, 0, 4)), (20.0, turn(-12, 0, 2)), (22.0, turn(-5, 0, 0)), (26.5, turn(-5, 0, 0)), (27.3, turn(-9, 0, -6)), (28.05, turn(6, 0, 8)), (28.8, turn(-4, 0, 0)), (29.4, turn(-4, 0, 0))],
    head=[(0, turn(16, 34, 30)), (4.7, turn(16, 34, 30)), (5.2, turn(30, 22, 18)), (5.8, turn(20, 20, 16)), (6.6, turn(30, 8, 4)), (7.4, turn(40, 0, -6)), (8.2, turn(38, 0, -14)), (9.0, turn(6, 0, -10)), (10.1, turn(-24, 0, 0)), (10.55, turn(-18, 0, 0)), (11.0, turn(-22, 0, 0)), (11.8, turn(20, 0, 0)),
          (12.7, turn(28, 0, 0)), (13.3, turn(10, 0, 0)), (14.3, turn(-6, 0, 0)), (15.0, turn(-12, 0, 6)), (16.0, turn(-24, 0, 20)), (19.4, turn(-22, 0, 19)), (20.4, turn(-10, 0, 8)), (21.6, turn(9, 0, -3)), (22.5, turn(8, 0, 0)), (26.5, turn(6, 0, 0)), (27.3, turn(-2, 0, -8)), (28.05, turn(2, 0, -2)), (28.8, turn(6, 0, 0)), (29.4, turn(6, 0, 0))],
    left=[(0, V((-0.330, 0.130, 0.034))), (7.15, V((-0.330, 0.130, 0.034))), (7.65, V((-0.325, 0.080, 0.150))), (8.3, V((-0.300, 0.060, 0.480))), (9.2, V((-0.185, 0.105, 0.655))), (10.1, V((-0.180, 0.110, 0.640))), (11.4, V((-0.180, 0.110, 0.640))), (12.0, V((-0.190, 0.100, 0.680))), (12.7, V((-0.260, 0.050, 0.800))),
          (13.4, V((-0.360, 0.060, 0.860))), (14.3, V((-0.330, 0.050, 0.860))), (15.0, V((-0.300, 0.120, 0.930))), (16.0, V((-0.215, 0.330, 1.200))), (17.7, V((-0.210, 0.335, 1.210))), (19.5, V((-0.215, 0.330, 1.200))), (20.7, V((-0.280, 0.150, 0.980))), (21.8, V((-0.335, -0.030, 0.890))), (26.5, V((-0.335, -0.030, 0.890))),
          (27.3, V((-0.370, 0.040, 0.910))), (28.05, V((-0.380, -0.100, 0.930))), (28.8, V((-0.345, -0.030, 0.905))), (29.4, V((-0.340, -0.030, 0.905)))],
    left_turn=[(0, FLAT), (7.15, FLAT), (9.0, KNEE), (11.8, KNEE), (13.4, SIDE_L), (14.5, SIDE_L), (16.0, READ), (19.5, READ), (21.5, SIDE_L), (29.4, SIDE_L)],
    left_bend=[(0, V((-1, -0.3, 0.45))), (7.4, V((-1, -0.7, 0.5))), (9.2, V((-0.8, -0.5, -0.2))), (13.4, V((-0.6, -1, 0))), (16.0, V((-0.85, -0.25, -0.75))), (19.5, V((-0.85, -0.25, -0.75))), (21.6, V((-0.35, -1, 0))), (29.4, V((-0.35, -1, 0)))],
    right=[(0, V((0.400, 0.020, 0.070))), (4.9, V((0.400, 0.020, 0.070))), (6.3, V((0.390, 0.060, 0.075))), (7.0, V((0.400, 0.170, 0.170))), (7.7, V((0.400, 0.240, 0.720))), (8.25, fist_on(STAFF_HIGH, STAFF)), (22.5, fist_on(STAFF_HIGH, STAFF))],
    right_turn=[(0, FIST_DOWN), (6.3, FIST_DOWN), (7.0, hand("r", V((-0.15, 1, 0.45)), V((-0.7, 0, -0.7)))), (7.8, STAFF), (22.5, STAFF)],
    right_bend=[(0, V((1, -0.4, 0.35))), (6.3, V((1, -0.6, 0.5))), (7.6, V((1, -0.3, -0.3))), (9.0, V((0.75, -0.25, -0.75))), (12.7, V((0.85, -0.5, 0.1))), (14.4, V((0.65, -0.6, -0.6))), (22.5, V((0.65, -0.6, -0.6)))],
    foot_l=[(0, V((-0.150, -1.500, 0.115))), (6.6, V((-0.150, -1.500, 0.115))), (7.4, V((-0.165, -1.150, 0.170))), (8.2, V((-0.200, -0.450, 0.240))), (8.8, V((-0.160, -0.040, 0.150))), (9.0, V((-0.155, -0.030, 0.130))), (29.4, V((-0.155, -0.030, 0.130)))],
    foot_l_turn=[(0, foot(V((-0.10, -0.90, -0.42)), V((0, -0.42, 0.90)))), (6.6, foot(V((-0.10, -0.90, -0.42)), V((0, -0.42, 0.90)))), (7.5, foot(V((-0.05, -0.05, -1)), V((0, -1, 0)))), (8.3, foot(V((-0.08, 0.9, -0.42)))), (8.9, foot(V((-0.12, 1, 0.0)))), (29.4, foot(V((-0.12, 1, 0))))],
    foot_r=[(0, V((0.150, -1.480, 0.115))), (6.9, V((0.150, -1.480, 0.115))), (7.9, V((0.160, -1.080, 0.150))), (8.8, V((0.165, -0.800, 0.140))), (11.6, V((0.165, -0.800, 0.140))), (12.2, V((0.165, -0.780, 0.150))), (12.75, V((0.170, -0.500, 0.235))), (13.25, V((0.165, -0.190, 0.140))), (13.35, V((0.165, -0.180, 0.130))), (29.4, V((0.165, -0.180, 0.130)))],
    foot_r_turn=[(0, foot(V((0.10, -0.90, -0.42)), V((0, -0.42, 0.90)))), (6.9, foot(V((0.10, -0.90, -0.42)), V((0, -0.42, 0.90)))), (8.0, foot(V((0.04, 0.35, -0.94)), V((0, -0.94, -0.35)))), (8.8, foot(V((0.04, 0.42, -0.91)), V((0, -0.91, -0.42)))), (11.6, foot(V((0.04, 0.42, -0.91)), V((0, -0.91, -0.42)))), (12.2, foot(V((0.05, 0.62, -0.78)))), (12.75, foot(V((0.08, 0.9, -0.40)))), (13.3, foot(V((0.16, 1, 0)))), (29.4, foot(V((0.16, 1, 0))))],
    knees=[(0, V((0, 0.25, -1))), (6.6, V((0, 0.3, -1))), (8.2, V((0, 1, -0.3))), (9.0, V((0, 1, 0.1))), (29.4, V((0, 1, 0)))],
    # the pulled sword: its grip and its turn after TAKE
    sword=[(0, PLANT), (27.25, PLANT), (27.45, PLANT + V((0, 0, 0.03))), (28.05, PLANT + V((0.02, -0.10, 0.62))), (28.45, V((0.430, 0.200, 1.42))), (28.85, V((0.360, 0.150, 0.98))), (29.4, V((0.340, 0.060, 0.905)))],
    sword_turn=[(0, PLANTED), (27.6, PLANTED), (28.05, (Quaternion((1, 0, 0), math.radians(14)) @ PLANTED)), (28.5, basis(V((0.3, 0.75, -0.6)).normalized().cross(V((0.2, 0.55, 0.8)).normalized()).normalized(), V((0.3, 0.75, -0.6)).normalized(), V((0, 0, 1))).slerp(AWAY, 0.75)), (28.9, AWAY), (29.4, AWAY)],
    pull_bend=[(26.0, V((0.9, -0.7, -0.5))), (28.05, V((1, -0.6, -0.3))), (28.6, V((0.7, -1, 0))), (29.4, V((0.35, -1, 0)))],
)
TRACKS = {k: Curve(v) for k, v in T.items()}

# the fingers of the left hand: seconds -> how closed (degrees at the three joints) for all, and what each one adds by itself
CLOSED = Curve([(0, 9.0), (1.15, 9.0), (1.45, 17.0), (1.7, 11.0), (2.15, 14.0), (2.7, 34.0), (3.4, 26.0), (4.2, 30.0), (4.9, 52.0), (5.6, 20.0), (6.3, 6.0), (8.0, 5.0), (8.5, 24.0), (9.2, 20.0), (11.5, 24.0), (12.6, 36.0), (14.8, 34.0), (15.9, 11.0), (17.2, 7.0), (18.4, 12.0), (19.3, 18.0), (20.0, 62.0), (21.5, 48.0), (29.4, 45.0)])
OWN = {
    "index": Curve([(0, 0.0), (1.05, 0.0), (1.25, 15.0), (1.5, 1.0), (2.05, 4.0), (2.3, 14.0), (2.8, 0.0), (29.4, 0.0)]),
    "middle": Curve([(0, 2.0), (1.6, 2.0), (1.82, 13.0), (2.1, 2.0), (2.9, 5.0), (29.4, 2.0)]),
    "ring": Curve([(0, 5.0), (1.85, 5.0), (2.05, 17.0), (2.35, 5.0), (29.4, 4.0)]),
    "little": Curve([(0, 8.0), (2.0, 8.0), (2.2, 20.0), (2.5, 7.0), (29.4, 7.0)]),
    "thumb": Curve([(0, 0.0), (1.4, 0.0), (1.65, 9.0), (2.0, 0.0), (29.4, 0.0)]),
}


def shiver(t, t0, t1, force):
    """What a weak body does under its weight."""
    if t < t0 or t > t1:
        return 0.0
    fade = min((t - t0) / 0.4, (t1 - t) / 0.4, 1.0)
    return force * fade * (math.sin(t * 41.0) * 0.6 + math.sin(t * 67.0 + 1.3) * 0.4)


def pose_at(t):
    get = {k: c.at(t) for k, c in TRACKS.items()}
    hips_at = get["hips"].copy()
    hips_at.z += shiver(t, 6.3, 7.6, 0.0022) + shiver(t, 11.8, 14.0, 0.0028)
    breath = math.sin((t - 5.0) * 2.4) * (1.6 if 5.6 < t < 15 else 0.9) * min(max((t - 5.6) / 1.5, 0), 1)
    spine = get["spine"].normalized() @ turn(x=breath + shiver(t, 6.3, 7.6, 0.5) + shiver(t, 11.8, 14.0, 0.5))
    palm = get["left_turn"].normalized()
    left = get["left"] + V((shiver(t, 15.6, 19.6, 0.0018), 0, shiver(t + 0.3, 15.9, 19.9, 0.0016)))
    if t < TAKE:
        sword_at, sword_turn = PLANT, PLANTED
        fist, fist_at, bend = get["right_turn"].normalized(), get["right"], get["right_bend"]
    else:
        sword_at, sword_turn = get["sword"], get["sword_turn"].normalized()
        fist, bend = sword_turn, get["pull_bend"]
        fist_at = fist_on(sword_at, fist)
    hands = {"r": (fist_at, fist, bend, 0.5), "l": (left, palm, get["left_bend"], 0.5)}
    feet = {s: (get["foot_" + s], get["foot_%s_turn" % s].normalized(), get["knees"] + V((0.16 if s == "r" else -0.16, 0, 0)), 0.0) for s in "rl"}
    extra = {"grip_r": Matrix.Translation(sword_at) @ sword_turn.to_matrix().to_4x4() @ Matrix.Translation(-REST["grip_r"])}
    close = CLOSED.at(t)
    for name in OWN:
        more = OWN[name].at(t)
        axis = gauntlet.hinge(name)
        for i, share in enumerate((0.85, 1.15, 0.85) if name != "thumb" else (0.25, 0.55, 0.7)):
            extra["%s_%d" % (name, i)] = Quaternion(axis, math.radians((close + more) * share))
    if t < 6.2:
        # on the ground they lie on it: the first joint gives back what the others close
        for name in OWN:
            if name != "thumb":
                extra[name + "_0"] = Quaternion(gauntlet.hinge(name), math.radians(-(close + OWN[name].at(t)) * 0.62))
    made = rig.pose(hips_at, get["hips_turn"].normalized(), spine, get["head"].normalized(), hands, feet, extra)
    cloth(made)
    return made


def cloth(made):
    """The panels of the skirt go with the thighs that push them, and hang from the belt in the rest."""
    down = made["hips"].to_3x3().transposed() @ V((0, 0, -1))
    legs = {s: made["hips"].to_3x3().transposed() @ (made["leg_" + s].to_3x3() @ (AT["shin_" + s] - AT["leg_" + s]).normalized()) for s in "rl"}
    for name in rig.order:
        if not (name.startswith("skirt") or name == "tabard"):
            continue
        if name.endswith("_1"):
            made[name] = made[rig.parent[name]] @ Matrix.Translation(AT[name]) @ Matrix.Identity(4) @ Matrix.Translation(-AT[name])
            continue
        at = AT[name] - HIPS
        out = V((at.x, at.y, 0)).normalized()
        way = V((0, 0, -1))
        right = min(max(out.x * 1.6 + 0.5, 0.0), 1.0)
        thigh = (legs["r"] * right + legs["l"] * (1 - right)).normalized()
        # how far the thigh, and the weight, push this panel out
        push = max(thigh.dot(out), 0.0) / max(math.sqrt(max(1 - thigh.dot(out) ** 2, 0.02)), 0.2) if thigh.z < 0 else 2.0 * max(thigh.dot(out), 0.0)
        hang = max(min(down.dot(out), 0.75), 0.0) * 0.55
        angle = min(max(math.atan(push) * 0.92, hang), 1.5)
        axis = way.cross(out).normalized()
        made[name] = made["hips"] @ Matrix.Translation(AT[name]) @ Quaternion(axis, angle).to_matrix().to_4x4() @ Matrix.Translation(-AT[name])


if "look" in ARGS:
    import look_at
    look_at.stand(globals(), ARGS[ARGS.index("look") + 1], ARGS[ARGS.index("look") + 2])
    sys.exit()

if arm.animation_data:
    arm.animation_data_clear()
for action in list(bpy.data.actions):
    bpy.data.actions.remove(action)
limbs.new_action(arm, "awaken")
worst = {}
for f in range(0, round(LONG * FPS) + 1, 2):
    rig.write(pose_at(f / FPS), f, ("hips", "grip_r"))
    for name, much in rig.strain:
        if much > worst.get(name, (0, 0))[0]:
            worst[name] = (much, f / FPS)
print("CLIP awaken out of reach:", worst)
for ob in suit:
    bpy.data.objects.remove(ob)
arm.animation_data.action = bpy.data.actions["awaken"]
bpy.ops.object.select_all(action="DESELECT")
arm.select_set(True)
glove.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT, use_selection=True, export_animations=True, export_animation_mode="ACTIONS", export_force_sampling=False, export_optimize_animation_size=False, export_yup=True, export_def_bones=False, export_materials="EXPORT")
print("AWAKENING_DONE", os.path.getsize(OUT))
