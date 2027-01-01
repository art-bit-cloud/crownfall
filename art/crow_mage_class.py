"""Turns the Mago dos Corvos of Meshy into a class: the same body with the bones of our heroes, so that wings, hats, falls and the
potion work in him. The paid clips (idle, walk, run and the three spells) are read bone by bone in the world and written again in our
skeleton; the blows, the dodge, the pain and the fall come from the Necromante, whose bones are the same. The staff becomes a weapon apart.
Usage: blender -b --factory-startup --python art/crow_mage_class.py -- [picture.png]
Result: assets/models/crow_mage.glb and assets/gear/crow_staff.glb"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
M_ = "mixamorig:"
GRIP = 0.53
FPS = 60
# Ours: whose turn it follows in the skeleton of Meshy, and the joint where it begins.
BONES = {"hips": ("Hips", "Hips"), "spine": ("Spine2", "Spine"), "head": ("Head", "Neck"),
         "leg_l": ("LeftUpLeg",) * 2, "shin_l": ("LeftLeg",) * 2, "foot_l": ("LeftFoot",) * 2, "leg_r": ("RightUpLeg",) * 2, "shin_r": ("RightLeg",) * 2, "foot_r": ("RightFoot",) * 2,
         "arm_l": ("LeftArm",) * 2, "fore_l": ("LeftForeArm",) * 2, "hand_l": ("LeftHand",) * 2, "arm_r": ("RightArm",) * 2, "fore_r": ("RightForeArm",) * 2, "hand_r": ("RightHand",) * 2}
PARENT = {"hips": "root", "spine": "hips", "head": "spine", "leg_l": "hips", "shin_l": "leg_l", "foot_l": "shin_l", "leg_r": "hips", "shin_r": "leg_r", "foot_r": "shin_r",
          "arm_l": "spine", "fore_l": "arm_l", "hand_l": "fore_l", "grip_l": "hand_l", "arm_r": "spine", "fore_r": "arm_r", "hand_r": "fore_r", "grip_r": "hand_r"}
NEXT = {"arm": "fore", "fore": "hand", "hand": "grip", "leg": "shin", "shin": "foot"}
# The cloth: behind, and at both sides of the front. They hang alone in the game (scenes/components/hanging_cloth.gd).
CLOTH = {"cloth0": ("Bone_009", "Bone_008", "Bone_007", "Bone_006"), "cloth1": ("Bone_013", "Bone_012", "Bone_011", "Bone_010"), "cloth2": ("Bone_017", "Bone_016", "Bone_015", "Bone_014")}
# Whose weight goes to whom.
SHARE = {"Hips": {"hips": 1}, "Spine": {"hips": 0.45, "spine": 0.55}, "Spine1": {"spine": 1}, "Spine2": {"spine": 1}, "Neck": {"spine": 0.5, "head": 0.5}, "Head": {"head": 1}}
for side, s in (("Left", "l"), ("Right", "r")):
    SHARE.update({side + "Shoulder": {"spine": 1}, side + "Arm": {"arm_" + s: 1}, side + "ForeArm": {"fore_" + s: 1}, side + "Hand": {"hand_" + s: 1},
                  side + "UpLeg": {"leg_" + s: 1}, side + "Leg": {"shin_" + s: 1}, side + "Foot": {"foot_" + s: 1}, side + "ToeBase": {"foot_" + s: 1}})
SHARE.update({"Bone_027": {"leg_l": 1}, "Bone_035": {"shin_l": 1}, "Bone_025": {"leg_r": 1}, "Bone_032": {"shin_r": 1}, "Bone_037": {"fore_l": 1}, "Bone_039": {"fore_r": 1}})
for chain, bones in CLOTH.items():
    for i, bone in enumerate(bones):
        SHARE[bone] = {f"{chain}_{i}": 1}
# Of the Necromante: ours <- his.
LENT = {"attack_1": "attack_1", "attack_2": "attack_2", "attack_3": "attack_3", "spin": "attack_4", "dodge": "dodge", "hurt": "hurt", "death": "death", "draw": "draw", "sheathe": "sheathe",
        "stop": "stop", "stop_relax": "stop_relax", "relax": "relax", "walk_relax": "walk_relax", "run_relax": "run_relax"}
# Of Meshy: (tick of the game, frame of the clip at 24). Between two of them the time runs evenly.
SPELLS = {"skill_2": ("raise", [(0, 7), (10, 13), (22, 21), (30, 26), (58, 42)]),
          "skill_3": ("slam", [(0, 6), (12, 14), (30, 27), (40, 37), (46, 44), (66, 54), (96, 70)]),
          "skill_4": ("burst", [(0, 2), (12, 9), (26, 17), (52, 32), (64, 42), (72, 48), (92, 54), (116, 63)])}


def fetch(path):
    before, acts = set(bpy.data.objects), set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=path)
    new = set(bpy.data.objects) - before
    arm = next(o for o in new if o.type == "ARMATURE")
    for track in list(arm.animation_data.nla_tracks):
        arm.animation_data.nla_tracks.remove(track)
    clips = {a.name.split(".")[0]: a for a in set(bpy.data.actions) - acts}
    for a in clips.values():
        a.use_fake_user = True
    return arm, clips, new


def wear(arm, action):
    arm.animation_data_create()
    arm.animation_data.action = action
    if action is not None and action.slots:
        arm.animation_data.action_slot = action.slots[0]


bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = FPS
teacher, lent, new = fetch(os.path.join(ROOT, "assets", "models", "necromancer.glb"))
for ob in new - {teacher}:
    bpy.data.objects.remove(ob, do_unlink=True)
mage, paid, new = fetch(os.path.join(HERE, "meshy", "crow_mage_rigged.glb"))
body, staff = next(o for o in new if o.name.startswith("Body")), next(o for o in new if o.name.startswith("Staff"))
for ob in new - {mage, body, staff}:
    bpy.data.objects.remove(ob, do_unlink=True)
# Our heroes look to the other side.
TURN = Matrix.Rotation(math.pi, 4, "Z")
rest = {b.name: TURN @ mage.matrix_world @ b.matrix_local for b in mage.data.bones}
joint = lambda name: rest[M_ + name].translation.copy()

# The fist that holds the staff is closed for good: it goes into the mesh.
wear(mage, paid["idle"])
scene.frame_set(0)
fist = {b.name: b.rotation_quaternion.copy() for b in mage.pose.bones if "RightHand" in b.name and b.name[-1].isdigit()}
wear(mage, None)
for bone in mage.pose.bones:
    bone.matrix_basis = Matrix()
    if bone.name in fist:
        bone.rotation_mode, bone.rotation_quaternion = "QUATERNION", fist[bone.name]
bpy.context.view_layer.update()
bpy.context.view_layer.objects.active = body
bpy.ops.object.modifier_apply(modifier=next(m.name for m in body.modifiers if m.type == "ARMATURE"))
for bone in mage.pose.bones:
    bone.matrix_basis = Matrix()

# Where the staff goes through the hand.
along = (joint("RightHandMiddle1") - joint("RightHand")).normalized()
across = joint("RightHandIndex1") - joint("RightHandPinky1")
across = (across - along * across.dot(along)).normalized()
palm = -along.cross(across).normalized()
grips = {"grip_r": joint("RightHand").lerp(joint("RightHandMiddle1"), 0.85) + palm * 0.036, "grip_l": joint("LeftHandMiddle1")}

# Our skeleton in the pose in which the body came. The bones of the Necromante are all upright at rest, so each one of ours is his, turned
# as the limb is: the same turns then give the same pose.
old = {b.name: b.head_local.copy() for b in teacher.data.bones}
heads = {name: joint(at) for name, (_, at) in BONES.items()} | grips | {"root": Vector()}
turns = {}
for name in heads:
    kind, _, s = name.partition("_")
    if kind in NEXT:
        ours, his = heads[f"{NEXT[kind]}_{s}"] - heads[name], old[f"{NEXT[kind]}_{s}"] - old[name]
        turns[name] = his.rotation_difference(ours)
    else:
        turns[name] = Quaternion()
turns["grip_l"] = turns["hand_l"]
UPRIGHT = teacher.data.bones["hips"].matrix_local.to_quaternion()
# His fist closes around his staff, ours around ours: the hand turns about itself until both are the same.
held = Vector()
wear(teacher, lent["idle"])
for frame in range(0, 480, 40):
    scene.frame_set(frame)
    hand, grip = teacher.pose.bones["hand_r"].matrix.to_3x3(), teacher.pose.bones["grip_r"].matrix.to_3x3()
    held += hand.normalized().inverted() @ -grip.normalized().col[2]
held = (turns["hand_r"] @ UPRIGHT) @ held.normalized()
line = (heads["grip_r"] - heads["hand_r"]).normalized()
flat = lambda v: (v - line * v.dot(line)).normalized()
roll = flat(held).rotation_difference(flat(across))
if roll.axis.dot(line) < 0:
    roll = Quaternion(-roll.axis, -roll.angle)
print("ROLL of the right hand", round(math.degrees(roll.angle), 1), "axis", [round(v, 2) for v in roll.axis], "line", [round(v, 2) for v in line])
turns["hand_r"] = roll @ turns["hand_r"]
own = {name: (turns[name] @ UPRIGHT) for name in heads}
# In the grip the staff looks to -Z.
own["grip_r"] = Matrix((palm.cross(-across).normalized(), palm, -across)).transposed().to_quaternion()

data = bpy.data.armatures.new("Rig")
rig = bpy.data.objects.new("Rig", data)
scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
order = ["root", "hips", "leg_l", "shin_l", "foot_l", "leg_r", "shin_r", "foot_r", "spine", "arm_l", "fore_l", "hand_l", "grip_l", "arm_r", "fore_r", "hand_r", "grip_r", "head"]
for name in order:
    bone = data.edit_bones.new(name)
    bone.tail = (0, 0, 0.1)
    bone.matrix = Matrix.Translation(heads[name]) @ own[name].to_matrix().to_4x4()
    bone.length = 0.1
    if name in PARENT:
        bone.parent = data.edit_bones[PARENT[name]]
for chain, bones in CLOTH.items():
    for i, source in enumerate(bones):
        bone = data.edit_bones.new(f"{chain}_{i}")
        bone.tail = (0, 0, 0.1)
        bone.matrix = Matrix.Translation(rest[source].translation) @ rest[source].to_3x3().normalized().to_4x4()
        bone.length = 0.2
        bone.parent = data.edit_bones[f"{chain}_{i - 1}" if i else "hips"]
bpy.ops.object.mode_set(mode="OBJECT")

# The weights change hands, four at most in each point.
names = [g.name.replace(M_, "") for g in body.vertex_groups]
table = [b.name for b in data.bones]
w = np.zeros((len(body.data.vertices), len(table)))
for v in body.data.vertices:
    for g in v.groups:
        name = names[g.group]
        target = SHARE.get(name) or ({"hand_l": 1} if name.startswith("LeftHand") else {"hand_r": 1})
        for bone, part in target.items():
            w[v.index, table.index(bone)] += g.weight * part
w[w.sum(1) < 1e-4, table.index("spine")] = 1
least = np.sort(w, axis=1)[:, -4][:, None]
w = np.where((w >= least) & (w > 0.004), w, 0)
w /= w.sum(1, keepdims=True)
world = TURN @ body.matrix_world
body.parent = None
body.vertex_groups.clear()
body.data.transform(world)
body.matrix_world = Matrix()
for i, name in enumerate(table):
    group = body.vertex_groups.new(name=name)
    for v in np.nonzero(w[:, i])[0]:
        group.add([int(v)], float(w[v, i]), "REPLACE")
body.name = body.data.name = "Body"
body.parent = rig
body.modifiers.new("Armature", "ARMATURE").object = rig

for ob in (body, staff):
    ob.hide_viewport = True
P = rig.pose.bones
for bone in P:
    bone.rotation_mode = "QUATERNION"
local = {}
for bone in data.bones:
    m = bone.matrix_local
    local[bone.name] = (bone.parent.matrix_local.inverted() @ m) if bone.parent else m.copy()
size = heads["hips"].z / old["hips"].z


def write(name, count, pose):
    """pose(i) gives, in the world, the turn of each bone and the place of the ones that move by themselves."""
    action = bpy.data.actions.new(name)
    action.use_fake_user = True
    wear(rig, action)
    last = {}
    for i in range(count + 1):
        spun, placed = pose(i)
        there = {"root": local["root"]}
        for bone in order:
            if bone == "root":
                continue
            up = there[PARENT[bone]]
            base = up @ local[bone]
            at = placed.get(bone, base.translation)
            full = Matrix.Translation(at) @ spun[bone].to_matrix().to_4x4()
            there[bone] = full
            basis = base.inverted() @ full
            q = basis.to_quaternion()
            if bone in last and last[bone].dot(q) < 0:
                q.negate()
            last[bone] = q
            P[bone].rotation_quaternion = q
            P[bone].keyframe_insert("rotation_quaternion", frame=i)
            P[bone].location = basis.translation
            P[bone].keyframe_insert("location", frame=i)
    return action


def from_teacher(action):
    def pose(i):
        scene.frame_set(i)
        # All of his are upright at rest, so what he has in the world is the turn itself.
        spun = {name: teacher.pose.bones[name].matrix.to_quaternion() for name in order}
        return spun, {"hips": teacher.pose.bones["hips"].matrix.translation * size}
    wear(teacher, action)
    return pose


back = {b.name: (mage.matrix_world @ b.matrix_local).to_quaternion().inverted() for b in mage.data.bones}
SPIN = TURN.to_quaternion()


def from_mage(action, when):
    def pose(i):
        t = when(i)
        scene.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
        now = {b.name: mage.matrix_world @ b.matrix for b in mage.pose.bones}
        went = lambda bone: SPIN @ now[M_ + bone].to_quaternion() @ back[M_ + bone] @ SPIN.inverted()
        spun = {name: went(source) @ own[name] for name, (source, _) in BONES.items()}
        spun["grip_r"], spun["grip_l"] = went("RightHand") @ own["grip_r"], went("LeftHand") @ own["grip_l"]
        placed = {name: TURN @ now[M_ + at].translation for name, (_, at) in BONES.items() if name in ("hips", "spine", "head", "arm_l", "arm_r")}
        return spun, placed
    wear(mage, action)
    return pose


def pace_of(action):
    """How fast the ground goes by under the foot that stands, in metres per second."""
    wear(mage, action)
    first, last = action.frame_range
    toes = []
    for f in range(int(first), int(last)):
        scene.frame_set(f)
        toes.append([(mage.matrix_world @ mage.pose.bones[M_ + side + "ToeBase"].head) for side in ("Left", "Right")])
    speeds = []
    for a, b in zip(toes, toes[1:]):
        low = 0 if a[0].z < a[1].z else 1
        speeds.append((b[low].y - a[low].y) * FPS)
    return float(np.median(speeds))


def closed(pose, count):
    """The paid steps do not end where they begin: what is missing is given little by little along the whole turn."""
    a, b = pose(0), pose(count)
    gaps = {bone: a[0][bone] @ b[0][bone].inverted() for bone in a[0]}
    for q in gaps.values():
        if q.w < 0:
            q.negate()

    def whole(i):
        spun, placed = pose(i)
        share = i / count
        return ({bone: Quaternion().slerp(gaps[bone], share) @ q for bone, q in spun.items()},
                {bone: at + (a[1][bone] - b[1][bone]) * share for bone, at in placed.items()})
    return whole


def joints(spun, placed):
    """Where each bone is in the world, as write() puts it."""
    there = {"root": local["root"]}
    for bone in order[1:]:
        base = there[PARENT[bone]] @ local[bone]
        there[bone] = Matrix.Translation(placed.get(bone, base.translation)) @ spun[bone].to_matrix().to_4x4()
    return there


def planted(pose):
    """The feet of the paid guard wander about a centimetre: here they stay where the first tick has them."""
    spun, placed = pose(0)
    first = joints(spun, placed)
    goals = {side: (first["foot_" + side].translation.copy(), spun["foot_" + side].copy()) for side in "lr"}

    def still(i):
        spun, placed = pose(i)
        spun = dict(spun)
        for side, (goal, sole) in goals.items():
            leg, shin, foot = "leg_" + side, "shin_" + side, "foot_" + side
            there = joints(spun, placed)
            hip, knee, ankle = (there[bone].translation for bone in (leg, shin, foot))
            above, below = knee - hip, ankle - knee
            a, b = above.length, below.length
            far = min((goal - hip).length, (a + b) * 0.999)
            axis = above.cross(below).normalized()
            folds = math.pi - math.acos(max(-1.0, min(1.0, (a * a + b * b - far * far) / (2 * a * b))))
            spun[shin] = Quaternion(axis, folds - above.angle(below)) @ spun[shin]
            now = joints(spun, placed)[foot].translation - hip
            turn = now.rotation_difference(goal - hip)
            spun[leg], spun[shin], spun[foot] = turn @ spun[leg], turn @ spun[shin], sole
        return spun, placed
    return still


def lowered(pose, by):
    def low(i):
        spun, placed = pose(i)
        return spun, {bone: at - Vector((0, 0, by)) for bone, at in placed.items()}
    return low


def hovers(action, count):
    """How far from the ground the lowest foot is, from where it stands at rest."""
    wear(rig, action)
    least = 1.0
    for i in range(count + 1):
        scene.frame_set(i)
        least = min(least, *(P[foot].matrix.translation.z - heads[foot].z for foot in ("foot_l", "foot_r")))
    return least


def into(pose, count, end):
    """A lent stop ends in the stance of the Necromante, with the other foot ahead: here it goes into his own."""
    def blend(i):
        (spun, placed), (last, there) = pose(i), end
        t = i / count
        t = t * t * (3 - 2 * t)
        hips = placed["hips"].lerp(there["hips"], t)
        return {bone: q.slerp(last.get(bone, q), t) for bone, q in spun.items()}, {"hips": hips}
    return blend


made = {}
stance = from_mage(paid["idle"], lambda i: 0)(0)
for name, source in LENT.items():
    count = int(lent[source].frame_range[1])
    if name == "stop":
        made[name] = write(name, count, into(from_teacher(lent[source]), count, stance))
        continue
    made[name] = write(name, count, from_teacher(lent[source]))
made["idle"] = write("idle", int(paid["idle"].frame_range[1]), planted(from_mage(paid["idle"], lambda i: min(i, paid["idle"].frame_range[1]))))
for name, wanted in (("walk", 1.6), ("run", 6.0)):
    long, pace = paid[name].frame_range[1], pace_of(paid[name])
    # Never faster than a man can move the legs.
    rate = min(max(wanted / pace, 0.6), 1.45)
    count = round(long / rate)
    print("PACE", name, round(pace, 2), "rate", round(rate, 2), "ticks", count)
    steps = closed(from_mage(paid[name], lambda i: long * i / count), count)
    high = hovers(write(name + "_high", count, steps), count)
    print("HOVERS", name, round(high, 3))
    made[name] = write(name, count, lowered(steps, high))
for name, (source, beats) in SPELLS.items():
    ticks, frames = zip(*beats)
    made[name] = write(name, ticks[-1], from_mage(paid[source], lambda i: float(np.interp(i, ticks, frames)) * FPS / 24))
for bone in P:
    bone.matrix_basis = Matrix()

for ob in (body, staff):
    ob.hide_viewport = False
rig.animation_data.action = None
for name, action in made.items():
    track = rig.animation_data.nla_tracks.new()
    track.name = name
    strip = track.strips.new(name, 0, action)
    if action.slots:
        strip.action_slot = action.slots[0]
    track.mute = True

# The staff alone, as the other weapons: the hand at the origin and the point to +Y, which is -Z in the game.
frame = Matrix.Translation(heads["grip_r"]) @ own["grip_r"].to_matrix().to_4x4()
staff_world = TURN @ staff.matrix_world
staff.modifiers.clear()
staff.vertex_groups.clear()
staff.parent = None
staff.data.transform(Matrix.Rotation(math.pi / 2, 4, "X") @ frame.inverted() @ staff_world)
staff.matrix_world = Matrix()
staff.name = staff.data.name = "Right"
top = max(v.co.y for v in staff.data.vertices)
print("STAFF from", round(min(v.co.y for v in staff.data.vertices), 3), "to", round(top, 3))
for image in bpy.data.images:
    if image.name.startswith("crow_staff") and image.size[0] > 1024:
        image.scale(1024, 1024)
        image.pack()


def export(path, objects, **more):
    for ob in bpy.data.objects:
        ob.select_set(ob in objects)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_image_format="AUTO", **more)
    print("SAVED", os.path.basename(path), round(os.path.getsize(path) / 1e6, 1), "MB")


export(os.path.join(ROOT, "assets", "models", "crow_mage.glb"), {rig, body}, export_animation_mode="NLA_TRACKS", export_force_sampling=True, export_optimize_animation_size=False)
export(os.path.join(ROOT, "assets", "gear", "crow_staff.glb"), {staff}, export_animations=False)

if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1:
    rows = ["idle", "walk", "run", "attack_1", "attack_2", "attack_3", "spin", "skill_2", "skill_3", "skill_4", "dodge", "death"]
    for row, name in enumerate(rows):
        wear(rig, made[name])
        for column in range(8):
            scene.frame_set(int(made[name].frame_range[1] * column / 7.999))
            graph = bpy.context.evaluated_depsgraph_get()
            place = Matrix.Translation((column * 2.4 + (row % 2) * 20, 0, -(row // 2) * 3.0)) @ Matrix.Rotation(math.pi + 0.6, 4, "Z")
            shot = bpy.data.objects.new("shot", bpy.data.meshes.new_from_object(body.evaluated_get(graph), depsgraph=graph))
            shot.matrix_world = place
            rod = bpy.data.objects.new("rod", staff.data)
            rod.matrix_world = place @ P["grip_r"].matrix @ Matrix.Rotation(-math.pi / 2, 4, "X")
            for ob in (shot, rod):
                scene.collection.objects.link(ob)
    body.hide_render = staff.hide_render = True
    camera = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    camera.data.type, camera.data.ortho_scale = "ORTHO", 39.5
    camera.location, camera.rotation_euler = (18.4, -40, -6.4), (math.pi / 2, 0, 0)
    scene.collection.objects.link(camera)
    scene.camera = camera
    for spin, power in (((55, 0, -35), 4.5), ((60, 0, 50), 2.5)):
        sun = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN"))
        sun.data.energy, sun.rotation_euler = power, [math.radians(v) for v in spin]
        scene.collection.objects.link(sun)
    scene.world = bpy.data.worlds.new("w")
    scene.world.use_nodes = True
    sky = next(n for n in scene.world.node_tree.nodes if n.type == "BACKGROUND")
    sky.inputs[0].default_value, sky.inputs[1].default_value = (0.4, 0.42, 0.44, 1), 1.2
    scene.render.resolution_x, scene.render.resolution_y = 1970, 920
    scene.view_settings.view_transform = "Standard"
    scene.render.filepath = os.path.abspath(sys.argv[sys.argv.index("--") + 1])
    bpy.ops.render.render(write_still=True)
