"""How the warrior gets up from the field of the dead, held by the sword that is stuck beside him. One clip for the whole of it, on the time
of the opening (Opening.WAKE is its start), for every body with our bones, and the open gauntlet of art/gauntlet.py with the same clip.
Usage: blender -b --factory-startup --python art/awakening.py [-- [class] [look <folder> "<second:az,el,dist,x,y,z>;..."]]
Writes assets/models/awakening_<class>.glb. The warrior is what is written here; art/awakening_<class>.py changes it for another class. The sword stays where it is planted because its bone is moved against the hand until he holds it."""
import importlib
import math
import os
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import gauntlet
import library
import limbs
from limbs import Curve, turn

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
MODELS = os.path.join(os.path.dirname(HERE), "assets", "models")
BODIES = {"warrior": "set_eagle_male", "fighter": "fighter", "necromancer": "necromancer", "algoz": "algoz"}
WHO = ARGS[0] if ARGS and ARGS[0] in BODIES else "warrior"
OUT = os.path.join(MODELS, "awakening_%s.glb" % WHO)
V = Vector
FPS = 60
LONG = 29.4
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = FPS
bpy.ops.import_scene.gltf(filepath=os.path.join(MODELS, BODIES[WHO] + ".glb"))
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
if arm.animation_data:
    arm.animation_data_clear()
for bone in arm.pose.bones:
    bone.matrix_basis = Matrix.Identity(4)
arm.name = "Rig"
arm.matrix_world = Matrix.Identity(4)
for ob in [o for o in bpy.data.objects if o.name.startswith("Ico")]:
    bpy.data.objects.remove(ob)
suit = [o for o in bpy.data.objects if o.type == "MESH"]
REST = {b.name: b.head_local.copy() for b in arm.data.bones}



def basis(x, y, z):
    return Matrix((x, y, z)).transposed().to_quaternion()


def modelled(side):
    """How the hand was made: the warrior's hangs straight, the others open their arms a little."""
    if WHO == "warrior":
        return Quaternion()
    z = -(REST["grip_" + side] - REST["hand_" + side]).normalized()
    x = V((1, 0, 0))
    x = (x - z * x.dot(z)).normalized()
    return basis(x, z.cross(x), z)


MADE = {side: modelled(side) for side in "rl"}

# --- the fingers, on the same bones ----------------------------------------------------------------------------------------------------
glove = gauntlet.build()
glove.data.transform(Matrix.Translation(REST["hand_l"]) @ MADE["l"].to_matrix().to_4x4())
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
for name, (parent, head, tail) in gauntlet.joints().items():
    bone = arm.data.edit_bones.new(name)
    bone.head, bone.tail = MADE["l"] @ head + REST["hand_l"], MADE["l"] @ tail + REST["hand_l"]
    bone.parent = arm.data.edit_bones[parent]
bpy.ops.object.mode_set(mode="OBJECT")
glove.parent = arm
glove.modifiers.new("Rig", "ARMATURE").object = arm
rig = limbs.Body(arm, (0, 1, 0))
AT = rig.at


def hand(side, fingers, palm):
    """The turn of a hand from where its fingers and its palm look."""
    z = -fingers.normalized()
    x = palm.normalized() * (1 if side == "l" else -1)
    x = (x - z * x.dot(z)).normalized()
    return basis(x, z.cross(x), z) @ MADE[side].inverted()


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
# the places of the hips are where the legs begin, which some bodies have a little under the bone
SEAT = (AT["leg_l"] + AT["leg_r"]) / 2 if WHO != "warrior" else HIPS
UNDER = SEAT - HIPS


def hips(x, y, z):
    return V((x, y, z)) - SEAT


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
    left=[(0, V((-0.330, 0.130, 0.034))), (5.35, V((-0.330, 0.130, 0.034))), (5.62, V((-0.345, 0.040, 0.085))), (5.90, V((-0.350, -0.060, 0.034))), (7.35, V((-0.350, -0.060, 0.034))), (7.75, V((-0.335, 0.000, 0.170))), (8.3, V((-0.300, 0.060, 0.480))), (9.2, V((-0.185, 0.105, 0.655))), (10.1, V((-0.180, 0.110, 0.640))), (11.4, V((-0.180, 0.110, 0.640))), (12.0, V((-0.190, 0.100, 0.680))), (12.7, V((-0.260, 0.050, 0.800))),
          (13.4, V((-0.360, 0.060, 0.860))), (14.3, V((-0.330, 0.050, 0.860))), (15.0, V((-0.300, 0.120, 0.930))), (16.0, V((-0.215, 0.330, 1.200))), (17.7, V((-0.210, 0.335, 1.210))), (19.5, V((-0.215, 0.330, 1.200))), (20.7, V((-0.280, 0.150, 0.980))), (21.8, V((-0.335, -0.030, 0.890))), (26.5, V((-0.335, -0.030, 0.890))),
          (27.3, V((-0.370, 0.040, 0.910))), (28.05, V((-0.380, -0.100, 0.930))), (28.8, V((-0.345, -0.030, 0.905))), (29.4, V((-0.340, -0.030, 0.905)))],
    left_turn=[(0, FLAT), (7.15, FLAT), (9.0, KNEE), (11.8, KNEE), (13.4, SIDE_L), (14.5, SIDE_L), (16.0, READ), (19.5, READ), (21.5, SIDE_L), (29.4, SIDE_L)],
    left_bend=[(0, V((-1, -0.3, 0.45))), (7.4, V((-1, -0.7, 0.5))), (9.2, V((-0.8, -0.5, -0.2))), (13.4, V((-0.6, -1, 0))), (16.0, V((-0.85, -0.25, -0.75))), (19.5, V((-0.85, -0.25, -0.75))), (21.6, V((-0.35, -1, 0))), (29.4, V((-0.35, -1, 0)))],
    right=[(0, V((0.400, 0.020, 0.070))), (5.55, V((0.400, 0.020, 0.070))), (5.80, V((0.395, -0.030, 0.105))), (6.05, V((0.385, -0.070, 0.060))), (7.45, V((0.385, -0.070, 0.060))), (7.74, V((0.430, 0.060, 0.330))), (8.04, V((0.420, 0.220, 0.850))), (8.25, fist_on(STAFF_HIGH, STAFF)), (22.5, fist_on(STAFF_HIGH, STAFF))],
    right_turn=[(0, FIST_DOWN), (7.4, FIST_DOWN), (7.74, hand("r", V((-0.15, 1, 0.45)), V((-0.7, 0, -0.7)))), (8.08, STAFF), (22.5, STAFF)],
    right_bend=[(0, V((1, -0.4, 0.35))), (7.2, V((1, -0.6, 0.5))), (7.8, V((1, -0.3, -0.3))), (9.0, V((0.75, -0.25, -0.75))), (12.7, V((0.85, -0.5, 0.1))), (14.4, V((0.65, -0.6, -0.6))), (22.5, V((0.65, -0.6, -0.6)))],
    foot_l=[(0, V((-0.150, -1.500, 0.115))), (5.6, V((-0.150, -1.500, 0.115))), (6.1, V((-0.155, -1.470, 0.175))), (6.95, V((-0.155, -1.470, 0.180))), (7.3, V((-0.160, -1.400, 0.195))), (7.65, V((-0.175, -1.080, 0.230))), (8.2, V((-0.200, -0.450, 0.240))), (8.8, V((-0.160, -0.040, 0.150))), (9.0, V((-0.155, -0.030, 0.130))), (29.4, V((-0.155, -0.030, 0.130)))],
    foot_l_turn=[(0, foot(V((-0.10, -0.90, -0.42)), V((0, -0.42, 0.90)))), (5.6, foot(V((-0.10, -0.90, -0.42)), V((0, -0.42, 0.90)))), (6.1, foot(V((-0.05, -0.22, -1)), V((0, -1, 0.22)))), (7.2, foot(V((-0.05, -0.22, -1)), V((0, -1, 0.22)))), (7.6, foot(V((-0.05, -0.05, -1)), V((0, -1, 0)))), (8.3, foot(V((-0.08, 0.9, -0.42)))), (8.9, foot(V((-0.12, 1, 0.0)))), (29.4, foot(V((-0.12, 1, 0))))],
    foot_r=[(0, V((0.150, -1.480, 0.115))), (5.7, V((0.150, -1.480, 0.115))), (6.2, V((0.155, -1.460, 0.175))), (6.95, V((0.155, -1.460, 0.175))), (7.45, V((0.155, -1.130, 0.170))), (8.1, V((0.160, -0.980, 0.160))), (8.8, V((0.165, -0.800, 0.140))), (11.0, V((0.165, -0.800, 0.140))), (11.45, V((0.190, -0.560, 0.220))), (11.90, V((0.170, -0.195, 0.145))), (12.0, V((0.165, -0.180, 0.130))), (29.4, V((0.165, -0.180, 0.130)))],
    foot_r_turn=[(0, foot(V((0.10, -0.90, -0.42)), V((0, -0.42, 0.90)))), (5.7, foot(V((0.10, -0.90, -0.42)), V((0, -0.42, 0.90)))), (6.2, foot(V((0.05, -0.22, -1)), V((0, -1, 0.22)))), (7.5, foot(V((0.05, -0.22, -1)), V((0, -1, 0.22)))), (8.1, foot(V((0.04, 0.35, -0.94)), V((0, -0.94, -0.35)))), (8.8, foot(V((0.04, 0.42, -0.91)), V((0, -0.91, -0.42)))), (11.0, foot(V((0.04, 0.42, -0.91)), V((0, -0.91, -0.42)))), (11.45, foot(V((0.08, 0.85, -0.50)))), (11.95, foot(V((0.16, 1, 0)))), (29.4, foot(V((0.16, 1, 0))))],
    knees=[(0, V((0, 0.25, -1))), (6.6, V((0, 0.3, -1))), (8.2, V((0, 1, -0.3))), (9.0, V((0, 1, 0.1))), (29.4, V((0, 1, 0)))],
    # the pulled sword: its grip and its turn after TAKE
    sword=[(0, PLANT), (27.25, PLANT), (27.45, PLANT + V((0, 0, 0.03))), (28.05, PLANT + V((0.02, -0.10, 0.62))), (28.45, V((0.430, 0.200, 1.42))), (28.85, V((0.360, 0.150, 0.98))), (29.4, V((0.340, 0.060, 0.905)))],
    sword_turn=[(0, PLANTED), (27.6, PLANTED), (28.05, (Quaternion((1, 0, 0), math.radians(14)) @ PLANTED)), (28.5, basis(V((0.3, 0.75, -0.6)).normalized().cross(V((0.2, 0.55, 0.8)).normalized()).normalized(), V((0.3, 0.75, -0.6)).normalized(), V((0, 0, 1))).slerp(AWAY, 0.75)), (28.9, AWAY), (29.4, AWAY)],
    pull_bend=[(26.0, V((0.9, -0.7, -0.5))), (28.05, V((1, -0.6, -0.3))), (28.6, V((0.7, -1, 0))), (29.4, V((0.35, -1, 0)))],
)
TRACKS = {k: Curve(v) for k, v in T.items()}

# --- the library of Tripo carries the body where his weight is moved (art/tripo/rise_moves.glb, classes_moves.glb) ----------------------------
# "press-up": off the ground; "lift_heavy": from the deep crouch to his feet; "wait": how a standing body is never quite still.
_rise = library.read("rise", 1.8)
PRESS, LIFT = library.fit(_rise["press-up"], rig), library.fit(_rise["lift_heavy"], rig)
# made by Tripo from words ("on hands and knees gets up slowly"): from the ground to all fours, and a foot under him
FOURS = library.fit(next(iter(library.read("knee", 1.8).values())), rig)
WAIT = library.fit(library.read("classes", 1.8)["wait"], rig)
# second of our clip: second there. Each push fails once before it holds.
PRESS_AT = Curve([(5.2, 0.05), (5.9, 0.22), (6.45, 0.62), (6.72, 0.50), (7.30, 0.75), (8.2, 0.90)])
PRESS_ON = Curve([(5.2, 0.0), (6.1, 1.0), (7.25, 1.0), (8.15, 0.0)])
FOURS_AT = Curve([(6.6, 0.62), (7.10, 0.92), (7.55, 1.22), (8.2, 1.62), (8.8, 1.9)])
FOURS_ON = Curve([(6.75, 0.0), (7.30, 1.0), (7.60, 1.0), (8.95, 0.0)])
LIFT_AT = Curve([(11.0, 3.55), (11.9, 3.95), (12.6, 4.30), (12.95, 4.24), (13.6, 4.56), (14.3, 4.84), (15.2, 5.25)])
LIFT_ON = Curve([(11.05, 0.0), (11.95, 1.0), (14.2, 1.0), (15.3, 0.0)])
ALIVE = Curve([(14.6, 0.0), (16.0, 1.0), (25.6, 1.0), (26.8, 0.0)])
ON_KNEE = Curve([(10.9, 0.0), (11.5, 1.0), (13.1, 1.0), (13.9, 0.0)])


def parts(take, f, yaw=0.0):
    """Hips, spine and head of a movement, the last two inside of their parent."""
    a, b, c = (turn(z=yaw) @ take.turn(n, f) for n in ("hips", "spine", "head"))
    return a, a.inverted() @ b, b.inverted() @ c


def on_all_fours(t, own):
    """His hips go up over his knees. The chest stays higher than there, for the arms are thicker with armour, and he looks for the sword."""
    f = FOURS_AT.at(t) * FPS
    a, b, c = parts(FOURS, f)
    return V((own[0].x, own[0].y, FOURS.place("hips", f).z + 0.05 - HIPS.z)), turn(x=13.0) @ a, b, c.slerp(own[3], 0.55)


def off_ground(t):
    f = PRESS_AT.at(t) * FPS
    a, b, c = parts(PRESS, f)
    at = PRESS.place("hips", f)
    # our armour is thicker than the body there
    high = at.z + 0.105 - 0.065 * min(max((at.z - 0.08) / 0.37, 0.0), 1.0)
    return V((at.x, at.y - 0.605, high + UNDER.z)) - SEAT, a, b, c


def to_his_feet(t):
    f = LIFT_AT.at(t) * FPS
    a, b, c = parts(LIFT, f, -87.0)
    at = LIFT.place("hips", f)
    deep = min(max((0.94 - at.z) / 0.5, 0.0), 1.0)
    # the sword stands in the way of the head: he goes down more upright than there, and behind the line of his feet
    a = Quaternion().slerp(a, 0.80)
    b = Quaternion().slerp(b, 0.55)
    look = turn(x=min(math.degrees(c.to_euler().x), 60.0) * 0.72)
    return V((-0.01 - 0.02 * deep, -0.085 - 0.10 * deep, at.z + 0.02 + UNDER.z)) - SEAT, a, b, look


def _mean(take, name):
    turns = take.turns[name]
    total = [sum(q[i] for q in turns) for i in range(4)]
    return Quaternion(total).normalized()


WAIT_TURN = {n: _mean(WAIT, n) for n in ("hips", "spine")}
WAIT_HIPS = sum(WAIT.places["hips"], V((0, 0, 0))) / len(WAIT.places["hips"])


def alive(t):
    """How far the standing body is from its middle now. It goes there and back, so it has no seam."""
    f = WAIT.frames * (0.5 - 0.5 * math.cos(math.pi * (t - 14.6) / (WAIT.frames / FPS)))
    a, b = (WAIT_TURN[n].inverted() @ WAIT.turn(n, f) for n in ("hips", "spine"))
    return WAIT.place("hips", f) - WAIT_HIPS, a, a.inverted() @ b


def mix(one, other, s):
    return tuple(a.lerp(b, s) if isinstance(a, V) else a.slerp(b, s) for a, b in zip(one, other))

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


# what a class does with its hands after the body is known: (second, hands, pose)
REACH = []


def pose_at(t):
    get = {k: c.at(t) for k, c in TRACKS.items()}
    body = (get["hips"], get["hips_turn"].normalized(), get["spine"].normalized(), get["head"].normalized())
    own = body
    for much, where in ((PRESS_ON.at(t), off_ground), (FOURS_ON.at(t), lambda t: on_all_fours(t, own)), (LIFT_ON.at(t), to_his_feet)):
        if much > 0:
            body = mix(body, where(t), much)
    if ALIVE.at(t) > 0:
        move, one, two = alive(t)
        much = ALIVE.at(t)
        body = (body[0] + move * much, body[1] @ Quaternion().slerp(one, much), body[2] @ Quaternion().slerp(two, much), body[3])
    hips_at = body[0].copy()
    hips_at += UNDER - body[1] @ UNDER
    hips_at.z += shiver(t, 6.2, 7.4, 0.0022) + shiver(t, 12.0, 14.2, 0.0026)
    breath = math.sin((t - 5.0) * 2.4) * (1.6 if 5.6 < t < 15 else 0.9) * min(max((t - 5.6) / 1.5, 0), 1)
    spine = body[2] @ turn(x=breath + shiver(t, 6.3, 7.6, 0.5) + shiver(t, 11.8, 14.0, 0.5))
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
        axis = MADE["l"] @ gauntlet.hinge(name)
        for i, share in enumerate((0.85, 1.15, 0.85) if name != "thumb" else (0.25, 0.55, 0.7)):
            extra["%s_%d" % (name, i)] = Quaternion(axis, math.radians((close + more) * share))
    if t < 6.2:
        # on the ground they lie on it: the first joint gives back what the others close
        for name in OWN:
            if name != "thumb":
                extra[name + "_0"] = Quaternion(MADE["l"] @ gauntlet.hinge(name), math.radians(-(close + OWN[name].at(t)) * 0.62))
    made = rig.pose(hips_at, body[1], spine, body[3], hands, feet, extra)
    if ON_KNEE.at(t) > 0:
        # he pushes himself up on his own knee
        knee = made["shin_l"] @ AT["shin_l"]
        hands["l"] = (left.lerp(knee + V((0.01, -0.085, 0.125)), ON_KNEE.at(t)), *hands["l"][1:])
        made = rig.pose(hips_at, body[1], spine, body[3], hands, feet, extra)
    if REACH:
        for reach in REACH:
            reach(t, hands, made)
        made = rig.pose(hips_at, body[1], spine, body[3], hands, feet, extra)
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


if WHO != "warrior":
    importlib.import_module("awakening_" + WHO).change(globals())
    TRACKS = {k: Curve(v) for k, v in T.items()}

if "look" in ARGS:
    import look_at
    look_at.stand(globals(), ARGS[ARGS.index("look") + 1], ARGS[ARGS.index("look") + 2])
    sys.exit()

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
