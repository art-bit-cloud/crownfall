"""The movement 219 of Meshy (Right-hand Sword Slash) on the skeleton of the Guerreiro, with the light sword in the right hand.
Only a test: nothing here goes into the game.
blender -b --factory-startup --python art/meshy/slash_219.py -- <folder assets/models of the game> <out.blend>"""
import math, os, sys
import bpy
from mathutils import Matrix, Quaternion, Vector
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import library, motion

models, out = sys.argv[sys.argv.index("--") + 1:]
M = "mixamorig:"
library.SOURCES = HERE
library.SAME = {"hips": M + "Hips", "spine": M + "Spine2", "head": M + "Head"}
library.PLACES = {"hips": M + "Hips"}
for s, side in (("r", "Right"), ("l", "Left")):
    library.SAME.update({"arm_" + s: M + side + "Arm", "fore_" + s: M + side + "ForeArm", "hand_" + s: M + side + "Hand", "foot_" + s: M + side + "Foot"})
    library.PLACES.update({"foot_" + s: M + side + "Foot", "toe_" + s: M + side + "ToeBase", "knee_" + s: M + side + "Leg", "hip_" + s: M + side + "UpLeg",
                           "elbow_" + s: M + side + "ForeArm", "hand_" + s: M + side + "Hand", "shoulder_" + s: M + side + "Arm"})
# how much the blade leans from the thumb to the fingers, as a sword sits in a closed fist
LEAN = 40.0
# the middle of the closed fist, from grip_r: with one hand it shows that the handle of the game passes beside the palm
FIST = Vector((0.028, 0.0, 0.012))
# the crouch of the movement, a little less deep in our longer legs
RISE = 0.2
# frames there: guard, sword back, blow, end of the way, guard again
START, CONTACT, END = 0, 36, 84

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = 60
bpy.ops.import_scene.gltf(filepath=os.path.join(models, "hero.glb"))
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
arm.name = "Hero"
for b in arm.pose.bones:
    b.rotation_mode = "QUATERNION"
mover = motion.Mover(arm)
mover.natural = True
raw = library.read("hero_219", 1.916)
take = library.fit(next(iter(raw.values())), mover)
source = next(iter(raw.values()))
knees = library.knees_of(take, START, END)
centre = take.places["hips"][START].copy()
centre = Vector((centre.x - mover.at["hips"].x, centre.y - mover.at["hips"].y, 0))


def blade_of(at):
    """In the rest there the arm is open to the right: the fingers look to +X, the thumb to +Y and the palm to the floor."""
    hand = source.turn("hand_r", at).to_matrix()
    a = math.radians(LEAN)
    points = hand @ Vector((math.sin(a), math.cos(a), 0))
    edge = hand @ Vector((math.cos(a), -math.sin(a), 0))
    return points, edge


def poses(at):
    now = library.moment(take, at)
    now.base = now.base - centre
    now.base.z *= 1 - RISE
    feet = {}
    for s in "rl":
        ankle, foot = mover.at["foot_" + s] + now.feet[s][0] - centre, now.feet[s][1].to_matrix()
        ankle.z -= min(min(e.z for e in library.edges(ankle, foot, mover.high)), 0.0)
        feet[s] = (ankle, foot)
    base = mover.at["hips"] + now.base
    points, edge = blade_of(at)
    blade = library.aim(points, edge.cross(points) * -1)
    # our wrist, where our own arm takes it, and from there to the fist
    chest = now.chest.to_matrix()
    spine = base + now.hips.to_matrix() @ (mover.at["spine"] - mover.at["hips"])
    turn = {n: now.limbs[n].to_matrix() for n in ("arm_r", "fore_r")}
    wrist = spine + chest @ (mover.at["arm_r"] - mover.at["spine"]) + turn["arm_r"] @ (mover.at["fore_r"] - mover.at["arm_r"]) + turn["fore_r"] @ (mover.at["hand_r"] - mover.at["fore_r"])
    fist = wrist + turn["fore_r"] @ (mover.at["grip_r"] - mover.at["hand_r"])
    fist = library.within(mover, base, now, fist, blade, "r")
    return library.apply(mover, now, feet, knees, {"blade_r": library.held(mover, base, fist, blade)})


def game(frame):
    """The time of the light sword in the game: the blow at 8 ticks and the end at 23. The start and the way back are what gets faster."""
    return motion.through([(0, 17), (5, 29), (8, CONTACT), (11, 41), (16, 50), (24, 66), (36, 84)], frame)


mover.bake("slash_219_raw", 90, lambda f: poses(f), False)
mover.bake("slash_219_game", 36, lambda f: poses(game(f)), False)

before = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=os.path.join(models, "sword_light.glb"))
sword = next(o for o in bpy.data.objects if o not in before and o.name.startswith("sword"))
for o in [o for o in bpy.data.objects if o.name.startswith("Ico")]:
    bpy.data.objects.remove(o)
sword.parent = None
sword.matrix_world = Matrix()
sword.data.transform(Matrix.Identity(4))
# -Z ahead in the game is +Y here, and the importer already turned it
sword.parent, sword.parent_type, sword.parent_bone = arm, "BONE", "grip_r"
bone = arm.data.bones["grip_r"]
sword.matrix_parent_inverse = (bone.matrix_local @ Matrix.Translation((0, bone.length, 0))).inverted()
sword.matrix_basis = Matrix.Translation(bone.head_local)
# the edge turns inside the hand, so the place follows the hand and only the turn follows the grip
palm = bpy.data.objects.new("palm", None)
bpy.context.scene.collection.objects.link(palm)
hand = arm.data.bones["hand_r"]
palm.parent, palm.parent_type, palm.parent_bone = arm, "BONE", "hand_r"
palm.matrix_parent_inverse = (hand.matrix_local @ Matrix.Translation((0, hand.length, 0))).inverted()
palm.matrix_basis = Matrix.Translation(bone.head_local + FIST)
sword.constraints.new("COPY_LOCATION").target = palm

arm.animation_data.action = bpy.data.actions["slash_219_raw"]
arm.animation_data.action_slot = arm.animation_data.action.slots[0]
tip = None
for f in range(18, 52, 3):
    a, b = blade_of(f - 0.5), blade_of(f + 0.5)
    go = (source.place("hand_r", f + 0.5) + b[0]) - (source.place("hand_r", f - 0.5) + a[0])
    points, edge = blade_of(f)
    print("BLADE %d points %s cut %.2f speed %.1f" % (f, tuple(round(v, 2) for v in points), go.normalized().dot(edge), go.length * 60))
bpy.ops.wm.save_as_mainfile(filepath=out)
