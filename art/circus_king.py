"""Takes the king of the circus to the game: the body and the ten clips of Meshy in one skeleton with our names, the fists closed around
two daggers made of tent stakes, every clip in the time of its blow and standing in its place. What he walks goes to jester_clips.gd.
Usage: blender -b --factory-startup --python art/circus_king.py -- [picture.png [clip ...]]
Result: assets/models/bosses/jester_king.glb and scenes/enemies/bosses/jester_clips.gd
The clips as they came are in art/meshy/circus/king_moves.glb (one file, made by the first run from king_*.glb)."""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SOURCE = os.path.join(HERE, "meshy", "circus", "king_moves.glb")
M_ = "mixamorig:"
FPS, OF_MESHY, SCALE = 60, 24, 1.42
DAGGER = 1.0 / SCALE
NAMES = {"Hips": "hips", "Spine": "belly", "Spine1": "spine", "Spine2": "chest", "Neck": "neck", "Head": "head"}
for side, s in (("Left", "l"), ("Right", "r")):
    NAMES.update({side + "Shoulder": "shoulder_" + s, side + "Arm": "arm_" + s, side + "ForeArm": "fore_" + s, side + "Hand": "hand_" + s,
                  side + "UpLeg": "leg_" + s, side + "Leg": "shin_" + s, side + "Foot": "foot_" + s, side + "ToeBase": "toe_" + s})
NAMES = {M_ + a: b for a, b in NAMES.items()}
# What hangs: the two points of the hat and the tails of the coat. The game moves them (jester_king.gd).
CHAINS = {"hatr": ("Bone_037", "Bone_036", "Bone_035", "Bone_034", "Bone_033", "Bone_032"), "hatl": ("Bone_042", "Bone_041", "Bone_040", "Bone_039", "Bone_038"),
          "tailr": ("Bone_010", "Bone_009", "Bone_008"), "taill": ("Bone_013", "Bone_012", "Bone_011"), "tailb": ("Bone_014", "Bone_026"), "tailc": ("Bone_027",)}
for chain, bones in CHAINS.items():
    NAMES.update({bone: f"{chain}_{i}" for i, bone in enumerate(bones)})
# Ours: (clip, does it loop, [(tick of the game, frame of Meshy)]). Between two of them the time runs evenly.
CLIPS = {
    # two turns of the clip of Meshy: he would look asleep with only one
    "idle": ("idle", True, [(0, 0), (264, 88)]),
    "walk": ("walk", True, [(0, 0), (52, 24.8)]),
    "run": ("run", True, [(0, 0), (38, 15.2)]),
    "slash": ("slash", False, [(0, 0), (22, 8), (38, 13), (46, 17), (60, 24), (78, 33), (92, 40), (112, 48), (170, 72)]),
    "leap": ("leap", False, [(0, 39), (30, 45), (44, 51), (66, 64), (100, 73), (138, 84)]),
    "stab": ("leap", False, [(0, 0), (28, 11), (36, 17), (52, 24), (60, 30), (70, 38), (110, 45)]),
    "spin": ("spin", False, [(0, 4), (36, 15), (48, 20), (78, 38), (86, 43), (116, 60), (152, 125)]),
    "bow": ("bow", False, [(0, 6), (22, 28), (54, 62), (72, 74)]),
    "hello": ("bow", False, [(0, 0), (48, 32), (96, 62), (140, 92), (200, 150), (230, 174)]),
    "box": ("box", False, [(0, 14), (24, 30), (46, 52), (70, 74), (88, 86), (100, 99), (136, 105)]),
    "laugh": ("box", False, [(0, 72), (26, 86), (46, 99), (60, 104), (74, 99), (88, 104), (102, 99), (116, 104), (130, 99), (170, 88)]),
    # the whole fan leaves the hand at 60
    "throw": ("slash", False, [(0, 0), (18, 14), (34, 24), (52, 31), (60, 39), (72, 46), (92, 52), (116, 72)]),
    # three runs, at 40, 80 and 120. He turns in the smoke
    "rush": ("leap", False, [(0, 0), (26, 11), (40, 15), (54, 30), (72, 38), (80, 15), (94, 30), (112, 38), (120, 15), (134, 30), (156, 38), (190, 45)]),
    # each raised arm is a ball in the air
    "juggle": ("box", False, [(0, 64), (22, 76), (40, 88), (52, 99), (64, 104), (76, 99), (88, 104), (100, 99), (112, 104), (130, 88)]),
    # out of the cannon, head first
    "fly": ("leap", True, [(0, 54), (40, 54)]),
    "broken": ("spin", True, [(0, 118), (44, 133), (88, 118)]),
    "hurt": ("hurt", False, [(0, 1), (50, 28.8)]),
    "death": ("death", False, [(0, 5), (110, 52.8)]),
}
# In these the body really goes, so the clip stays and the physics walks.
WALKS = {"slash", "stab", "leap", "spin", "throw", "rush"}
# Cut from the end of a clip that had walked away: brought back to the middle.
STILL = {"broken", "fly"}
# One turn of the idle clip.
ROUND = {"idle": 44}


def wave(t, period, late=0.0):
    return math.sin(math.tau * (t / period + late))


def bump(t, a, b, soft=10.0):
    """0 outside of a..b and 1 inside, without corners."""
    step = lambda x: min(max(x, 0.0), 1.0) ** 2 * (3 - 2 * min(max(x, 0.0), 1.0))
    return step((t - a) / soft) * (1 - step((t - b) / soft))


def manner(name, t, last):
    """What is his own over a clip that anybody could have made: (bone, axis in his space, degrees). X+ brings what hangs to the front, X- bends the trunk."""
    if name == "idle":
        # low, always swaying, the head falls to one side and then to the other; near the end he holds a laugh
        side, laugh = bump(t, 30, 120, 9) - bump(t, 150, 236, 9), bump(t, 176, 222, 8)
        shake = laugh * wave(t, 11)
        return [("belly", "X", -9 - 2 * wave(t, 66)), ("spine", "Y", 6 * wave(t, 132)), ("chest", "X", -8 - 2.5 * shake), ("chest", "Z", 11 * wave(t, 132, 0.1)),
                ("neck", "X", 7), ("head", "Y", 19 * side), ("head", "X", 8 + 5 * shake), ("arm_r", "X", 12 + 9 * wave(t, 88)), ("fore_r", "X", 24 + 16 * wave(t, 88, 0.12)),
                ("arm_l", "X", 10 + 8 * wave(t, 132, 0.4)), ("fore_l", "X", 26 + 14 * wave(t, 66, 0.3))]
    if name == "walk":
        # like somebody who does not want to be heard
        return [("belly", "X", -12), ("chest", "X", -12 - 4 * wave(t, last / 2)), ("chest", "Z", 9 * wave(t, last)), ("neck", "X", 10), ("head", "X", 12), ("head", "Y", 12 * wave(t, last, 0.15)),
                ("arm_r", "X", -8), ("fore_r", "X", 62 + 10 * wave(t, last)), ("arm_l", "X", -8), ("fore_l", "X", 62 - 10 * wave(t, last))]
    if name == "run":
        return [("belly", "X", -10), ("chest", "X", -10), ("head", "X", 14)]
    if name == "rush":
        return [("chest", "X", -10 * bump(t, 10, 40, 14)), ("head", "X", 8 * bump(t, 10, 40, 14))]
    if name == "fly":
        return [("hips", "Y", 360 * t / last), ("hips", "X", -72)]
    return []


AXES = {"X": Vector((1, 0, 0)), "Y": Vector((0, 1, 0)), "Z": Vector((0, 0, 1))}


def turn_bone(bone, axis, degrees):
    bpy.context.view_layer.update()
    middle = Matrix.Translation(bone.head)
    bone.matrix = middle @ Matrix.Rotation(math.radians(degrees), 4, AXES[axis]) @ middle.inverted() @ bone.matrix




def fetch(path):
    before, acts = set(bpy.data.objects), set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=path)
    new = set(bpy.data.objects) - before
    return new, next((o for o in new if o.type == "ARMATURE"), None), list(set(bpy.data.actions) - acts)


def drop(objects):
    for ob in objects:
        bpy.data.objects.remove(ob, do_unlink=True)


def wear(arm, action):
    arm.animation_data_create()
    arm.animation_data.action = action
    if action is not None and action.slots:
        arm.animation_data.action_slot = action.slots[0]


def tracks(arm, clips):
    arm.animation_data_create()
    arm.animation_data.action = None
    for name, action in clips.items():
        track = arm.animation_data.nla_tracks.new()
        track.name = name
        strip = track.strips.new(name, 0, action)
        if action.slots:
            strip.action_slot = action.slots[0]
        track.mute = True


bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = OF_MESHY
if not os.path.exists(SOURCE):
    folder = os.path.dirname(SOURCE)
    new, arm, _ = fetch(os.path.join(folder, "king_body.glb"))
    body = next(o for o in new if o.name.startswith("Mesh_0"))
    drop(new - {arm, body})
    moves = {}
    for name in ("idle", "walk", "run", "slash", "leap", "spin", "bow", "box", "hurt", "death"):
        new, _, made = fetch(os.path.join(folder, f"king_{name}.glb"))
        made[0].name, made[0].use_fake_user = name, True
        moves[name] = made[0]
        drop(new)
    tracks(arm, moves)
    bpy.ops.export_scene.gltf(filepath=SOURCE, export_format="GLB", export_animation_mode="NLA_TRACKS", export_force_sampling=True, export_optimize_animation_size=False)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = OF_MESHY

new, src, made = fetch(SOURCE)
body = max((o for o in new if o.type == "MESH"), key=lambda o: len(o.data.polygons))
drop(new - {src, body})
moves = {a.name.split(".")[0]: a for a in made}
for track in list(src.animation_data.nla_tracks):
    src.animation_data.nla_tracks.remove(track)
wear(src, None)
for bone in src.pose.bones:
    bone.matrix_basis = Matrix()
    bone.rotation_mode = "QUATERNION"
bpy.context.view_layer.update()
world = src.matrix_world.copy()
at = lambda name: world @ src.data.bones[M_ + name].head_local

# The fists: closed for good in the mesh, with the grip across the palm.
grips = {}
for side, s in (("Right", "r"), ("Left", "l")):
    along = (at(side + "HandMiddle2") - at(side + "Hand")).normalized()
    across = at(side + "HandIndex2") - at(side + "HandPinky2")
    across = (across - along * across.dot(along)).normalized()
    # the thumb is always on the side of the palm
    palm = along.cross(across).normalized()
    if palm.dot(at(side + "HandThumb3") - at(side + "Hand")) < 0:
        palm = -palm
    for finger, bends in {"Index": (12, 78, 80), "Middle": (12, 82, 82), "Ring": (12, 84, 82), "Pinky": (12, 84, 82), "Thumb": (12, 30, 40)}.items():
        axis = across.cross(palm) if finger == "Thumb" else along.cross(palm)
        for i, bend in enumerate(bends):
            bone = src.pose.bones[f"{M_}{side}Hand{finger}{i + 1}"]
            bone.rotation_quaternion = Quaternion((world.to_3x3() @ bone.bone.matrix_local.to_3x3()).normalized().inverted() @ axis, math.radians(bend))
    grips[s] = (at(side + "Hand").lerp(at(side + "HandMiddle2"), 0.88) + palm * 0.030, across, palm)
bpy.context.view_layer.update()
bpy.context.view_layer.objects.active = body
bpy.ops.object.modifier_apply(modifier=next(m.name for m in body.modifiers if m.type == "ARMATURE"))
for bone in src.pose.bones:
    bone.matrix_basis = Matrix()

# The same bones with our names, as big as in the game and looking to its side. The turns of the clips are the same.
TURN = Matrix.Rotation(math.pi, 4, "Z") @ Matrix.Scale(SCALE, 4)
rig = bpy.data.objects.new("Rig", src.data.copy())
rig.data.name = "Rig"
scene.collection.objects.link(rig)
rig.data.transform(TURN @ world)
bpy.context.view_layer.objects.active = rig
heir = {}
for bone in src.data.bones:
    who = bone
    while who.name not in NAMES:
        who = who.parent
    heir[bone.name] = NAMES[who.name]
bpy.ops.object.mode_set(mode="EDIT")
for bone in list(rig.data.edit_bones):
    if bone.name in NAMES:
        bone.name = NAMES[bone.name]
    else:
        rig.data.edit_bones.remove(bone)
bpy.ops.object.mode_set(mode="OBJECT")
table = [b.name for b in rig.data.bones]
old = [g.name for g in body.vertex_groups]
w = np.zeros((len(body.data.vertices), len(table)))
for v in body.data.vertices:
    for g in v.groups:
        w[v.index, table.index(heir[old[g.group]])] += g.weight
least = np.sort(w, axis=1)[:, -4][:, None]
w = np.where((w >= least) & (w > 0.004), w, 0)
w /= np.maximum(w.sum(1, keepdims=True), 1e-6)
place = body.matrix_world.copy()
body.parent = None
body.vertex_groups.clear()
body.data.transform(TURN @ place)
body.matrix_world = Matrix()
for i, name in enumerate(table):
    group = body.vertex_groups.new(name=name)
    for v in np.nonzero(w[:, i])[0]:
        group.add([int(v)], float(w[v, i]), "REPLACE")
body.name = body.data.name = "Body"
parts = [body]
for s in "rl":
    new, _, _ = fetch(os.path.join(HERE, "meshy", "circus", "dagger_v1.glb"))
    dagger = next(o for o in new if o.type == "MESH")
    drop(new - {dagger})
    middle, across, palm = grips[s]
    # its grip is between 0.12 and 0.36 of the length. The right one points up from the thumb, the left one down, as who stabs.
    point = across if s == "r" else -across
    turn = Matrix((palm.cross(point).normalized() if s == "r" else palm.cross(point).normalized(), -palm, point)).transposed().to_4x4()
    now = dagger.matrix_world.copy()
    dagger.parent = None
    dagger.data.transform(TURN @ Matrix.Translation(middle) @ turn @ Matrix.Scale(DAGGER, 4) @ Matrix.Translation((0, 0, 0.27)) @ now)
    dagger.matrix_world = Matrix()
    dagger.name = dagger.data.name = "Dagger" + s.upper()
    dagger.vertex_groups.new(name="hand_" + s).add(range(len(dagger.data.vertices)), 1.0, "REPLACE")
    if parts[1:]:
        dagger.data.materials[0] = parts[1].data.materials[0]
    parts.append(dagger)
for ob in parts:
    ob.parent = rig
    ob.modifiers.new("Armature", "ARMATURE").object = rig
for ob, name, size in ((body, "jester_king", 2048), (parts[1], "jester_dagger", 1024)):
    ob.data.materials[0].name = name
    tree = ob.data.materials[0].node_tree
    for node in tree.nodes:
        if node.type == "TEX_IMAGE" and node.image:
            links = {l.to_socket.name for l in tree.links if l.from_node == node}
            kind = "Color" if "Base Color" in links else "Normal" if any(l.to_node.type == "NORMAL_MAP" for l in tree.links if l.from_node == node) else "ORM" if any("SEPARATE" in l.to_node.type for l in tree.links if l.from_node == node) else "Glow"
            node.image.name = f"{name}_{kind}"
            if node.image.size[0] > size:
                node.image.scale(size, size)
                node.image.pack()

for ob in parts:
    ob.hide_viewport = True
P = rig.pose.bones
for bone in P:
    bone.rotation_mode = "QUATERNION"
back = {b: a for a, b in NAMES.items()}
moving = [b for b in table if not b.startswith(("hat", "tail"))]
hips = src.data.bones[M_ + "Hips"]
into = (world.to_3x3() @ hips.matrix_local.to_3x3()).inverted()
book, done = {}, {}
for name, (source, loops, beats) in CLIPS.items():
    ticks, frames = zip(*beats)
    wear(src, moves[source])
    action = bpy.data.actions.new(name + "_king")
    action.use_fake_user = True
    wear(rig, action)
    last, kept, walked, feet, begin = {}, {}, [], [], None
    for t in range(ticks[-1] + 1):
        f = float(np.interp(t, ticks, frames))
        if name in ROUND:
            f %= ROUND[name]
        scene.frame_set(int(f), subframe=f - int(f))
        for bone in moving:
            a, b = src.pose.bones[back[bone]], P[bone]
            q, loc = a.matrix_basis.to_quaternion(), a.matrix_basis.to_translation()
            if bone in last and last[bone].dot(q) < 0:
                q.negate()
            last[bone] = q
            b.rotation_quaternion = q
            if bone == "hips":
                gone = world @ a.head
                walked.append(-gone.y)
                if name in WALKS:
                    side = gone.x if name == "spin" else 0.0
                    loc = loc - into @ Vector((side, gone.y, 0))
                elif name in STILL:
                    begin = begin or (gone.x, gone.y)
                    loc = loc - into @ Vector((begin[0], begin[1], 0))
                if name == "fly":
                    # at the height of a chest
                    loc = loc - into @ Vector((0, 0, 0.36))
                b.location = loc * SCALE * world.to_scale().x
                b.keyframe_insert("location", frame=t)
        # the turn of the whole body first, in the order of the list
        for bone, axis, degrees in reversed(manner(name, t, ticks[-1])) if name == "fly" else manner(name, t, ticks[-1]):
            turn_bone(P[bone], axis, degrees)
        for bone in moving:
            if bone in kept and kept[bone].dot(P[bone].rotation_quaternion) < 0:
                P[bone].rotation_quaternion.negate()
            kept[bone] = P[bone].rotation_quaternion.copy()
            P[bone].keyframe_insert("rotation_quaternion", frame=t)
        feet.append([(world @ src.pose.bones[M_ + s + "ToeBase"].head) for s in ("Left", "Right")])
    done[name] = action
    speed = 0.0
    if name in ("walk", "run"):
        speeds = []
        for a, b in zip(feet, feet[1:]):
            low = 0 if a[0].z < a[1].z else 1
            speeds.append((b[low].y - a[low].y) * FPS * SCALE)
        speed = float(np.median(speeds))
    path = [round((b - a) * SCALE, 4) for a, b in zip(walked, walked[1:])] if name in WALKS else []
    book[name] = (ticks[-1], loops, round(speed, 3), path)
    print("CLIP", name, ticks[-1], "speed", round(speed, 2), "walks", round(sum(path), 2))
wear(rig, None)
for bone in P:
    bone.matrix_basis = Matrix()
for ob in parts:
    ob.hide_viewport = False
drop([src])
scene.render.fps = FPS
for name, action in done.items():
    for old_one in [a for a in bpy.data.actions if a.name == name]:
        old_one.name = name + "_meshy"
    action.name = name
tracks(rig, done)
for ob in bpy.data.objects:
    ob.select_set(ob in [rig] + parts)
OUT = os.path.join(ROOT, "assets", "models", "bosses", "jester_king.glb")
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_animation_mode="NLA_TRACKS", export_force_sampling=True, export_optimize_animation_size=True)
print("SAVED", round(os.path.getsize(OUT) / 1e6, 1), "MB")
with open(os.path.join(ROOT, "scenes", "enemies", "bosses", "jester_clips.gd"), "w", newline="\n") as f:
    f.write("class_name JesterClips\nextends RefCounted\n## Written by art/circus_king.py. Length in ticks, ground speed, and the metres ahead in each tick of the blows that walk.\n\nconst ALL: Dictionary[StringName, Dictionary] = {\n")
    for name, (ticks, loops, speed, path) in book.items():
        f.write(f'\t&"{name}": {{"ticks": {ticks}, "loop": {str(loops).lower()}, "speed": {speed}, "path": {path}}},\n')
    f.write("}\n")

words = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if words:
    rows, wide = words[1:] or list(CLIPS), 12
    less = body.modifiers.new("Less", "DECIMATE")
    less.ratio = 1.0 if len(rows) < 4 else 0.3
    for row, name in enumerate(rows):
        rig.animation_data.action = None
        wear(rig, done[name])
        for column in range(wide):
            scene.frame_set(int(book[name][0] * column / (wide - 1)))
            graph = bpy.context.evaluated_depsgraph_get()
            for ob in parts:
                shot = bpy.data.objects.new("shot", bpy.data.meshes.new_from_object(ob.evaluated_get(graph), depsgraph=graph))
                shot.matrix_world = Matrix.Translation((column * 3.0, 0, -row * 3.6)) @ Matrix.Rotation(math.pi + 0.5, 4, "Z")
                scene.collection.objects.link(shot)
    for ob in parts:
        ob.hide_render = True
    camera = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    high = len(rows) * 3.6
    camera.data.type, camera.data.ortho_scale, camera.data.clip_end = "ORTHO", max(wide * 3.0, high), 200
    camera.location, camera.rotation_euler = (wide * 1.5 - 1.5, -60, 1.6 - high / 2 + 1.8 - 0.2), (math.pi / 2, 0, 0)
    scene.collection.objects.link(camera)
    scene.camera = camera
    for spin, power in (((55, 0, -35), 4.5), ((60, 0, 50), 2.5)):
        sun = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN"))
        sun.data.energy, sun.rotation_euler = power, [math.radians(v) for v in spin]
        scene.collection.objects.link(sun)
    scene.world = bpy.data.worlds.new("w")
    scene.world.color = (0.4, 0.42, 0.44)
    scene.render.resolution_x, scene.render.resolution_y = 1900, int(1900 * high / (wide * 3.0))
    scene.view_settings.view_transform = "Standard"
    scene.render.filepath = os.path.abspath(words[0])
    bpy.ops.render.render(write_still=True)
