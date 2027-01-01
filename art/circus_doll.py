"""The doll of the audience, from the seated model of Meshy to an enemy of the game.
stand: unfolds it, because the skeleton of Meshy asks for a body on its feet with open arms (it gave dummy_stand.glb, already rigged there).
build: the body and its clips in one skeleton with our names, in the time of the game. The textures stay in assets/models/circus/dummy_*.
Usage: blender -b --factory-startup --python art/circus_doll.py -- stand <out.glb>
       blender -b --factory-startup --python art/circus_doll.py -- build [picture.png]
Result: assets/models/circus_doll.glb. The clips as they came are in art/meshy/circus/doll_moves.glb."""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.kdtree import KDTree

SEATED = "art/meshy/circus/dummy_v1.glb"
# The joints of the +X side in the seated body; the face looks at -Y.
PELVIS, WAIST, NECK, CROWN = (0, .17, -.12), (0, .17, .02), (0, .13, .27), (0, .11, .5)
SHOULDER, ELBOW, WRIST, FINGERS = (.135, .165, .2), (.2, .11, .01), (.165, -.07, -.045), (.125, -.19, -.125)
HIP, KNEE, ANKLE, TOE = (.085, .17, -.14), (.118, -.13, -.15), (.125, -.115, -.4), (.12, -.285, -.46)


def mirror(p):
    return (-p[0], p[1], p[2])


def bones():
    out = {"pelvis": (PELVIS, WAIST), "chest": (WAIST, NECK), "head": (NECK, CROWN)}
    for side, f in (("L", lambda p: p), ("R", mirror)):
        out["arm" + side] = (f(SHOULDER), f(ELBOW))
        out["fore" + side] = (f(ELBOW), f(WRIST))
        out["hand" + side] = (f(WRIST), f(FINGERS))
        out["thigh" + side] = (f(HIP), f(KNEE))
        out["shin" + side] = (f(KNEE), f(ANKLE))
        out["foot" + side] = (f(ANKLE), f(TOE))
    return out


RADIUS = {"pelvis": .15, "chest": .13, "head": .13, "arm": .055, "fore": .05, "hand": .05,
          "thigh": .075, "shin": .06, "foot": .05}


def load():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=SEATED)
    body = next(o for o in bpy.context.scene.objects if o.type == "MESH")
    body.data.transform(body.matrix_world)
    body.parent = None
    body.matrix_world.identity()
    return body


def islands(mesh):
    """The points welded by their place, and to which loose piece each one belongs."""
    seen, weld = {}, []
    for v in mesh.vertices:
        weld.append(seen.setdefault(tuple(round(c, 5) for c in v.co), len(seen)))
    up = list(range(len(seen)))

    def root(i):
        while up[i] != i:
            up[i] = up[up[i]]
            i = up[i]
        return i
    edges = {(weld[a], weld[b]) for a, b in (e.vertices for e in mesh.edges) if weld[a] != weld[b]}
    for a, b in edges:
        up[root(a)] = root(b)
    return np.array(weld), np.array([root(i) for i in range(len(seen))]), np.array(list(edges)), np.array(list(seen))


def distance(points, a, b):
    a, b = np.array(a), np.array(b)
    t = np.clip(((points - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
    return np.linalg.norm(points - (a + t[:, None] * (b - a)), axis=1)


def weigh(mesh):
    weld, island, edges, points = islands(mesh)
    names, count = list(bones()), len(points)
    weight = np.zeros((count, len(names)))
    ids, sizes = np.unique(island, return_counts=True)
    top, legs = ids[np.argsort(-sizes)[:2]]
    for part, allowed in ((top, ("pelvis", "chest", "head", "arm", "fore", "hand")), (legs, ("pelvis", "thigh", "shin", "foot"))):
        mine = np.where(island == part)[0]
        best, who = np.full(len(mine), 1e9), np.zeros(len(mine), int)
        for i, n in enumerate(names):
            kind = n.rstrip("LR")
            if kind not in allowed:
                continue
            d = distance(points[mine], *bones()[n]) / RADIUS[kind]
            if n[-1] in "LR":
                d[points[mine][:, 0] * (1 if n[-1] == "L" else -1) < 0] = 1e9
            who[d < best] = i
            best = np.minimum(best, d)
        weight[mine, who] = 1
    a, b = edges.T
    for _ in range(7):
        total, n = weight.copy(), np.ones(count)
        np.add.at(total, a, weight[b])
        np.add.at(total, b, weight[a])
        np.add.at(n, a, 1)
        np.add.at(n, b, 1)
        weight = total / n[:, None]
    # Bows and knots go whole with the nearest cloth.
    big = np.where((island == top) | (island == legs))[0]
    tree = KDTree(len(big))
    for i in big:
        tree.insert(points[i], i)
    tree.balance()
    for part in ids:
        if part in (top, legs):
            continue
        mine = np.where(island == part)[0]
        weight[mine] = np.mean([weight[tree.find(points[i])[1]] for i in mine], axis=0)
    return names, (weight / weight.sum(1, keepdims=True))[weld]


def turn(a, b, way):
    """Turns the stretch a-b around a until it points to way."""
    spin = (Vector(b) - Vector(a)).rotation_difference(Vector(way)).to_matrix().to_4x4()
    return Matrix.Translation(a) @ spin @ Matrix.Translation(-Vector(a))


def stand(body):
    names, weight = weigh(body.data)
    pose = {n: Matrix.Identity(4) for n in ("pelvis", "chest", "head")}
    for s, f, x in (("L", lambda p: p, 1), ("R", mirror, -1)):
        def chain(parent, a, b, way):
            here = parent @ Vector(a)
            step = turn(a, b, way)
            return Matrix.Translation(here - Vector(a)) @ step
        out = (x * .8, 0, -.6)
        pose["arm" + s] = chain(Matrix.Identity(4), f(SHOULDER), f(ELBOW), out)
        pose["fore" + s] = chain(pose["arm" + s], f(ELBOW), f(WRIST), out)
        pose["hand" + s] = chain(pose["fore" + s], f(WRIST), f(FINGERS), out)
        pose["thigh" + s] = chain(Matrix.Identity(4), f(HIP), f(KNEE), (x * .06, 0, -1))
        pose["shin" + s] = chain(pose["thigh" + s], f(KNEE), f(ANKLE), (0, .03, -1))
        pose["foot" + s] = chain(pose["shin" + s], f(ANKLE), f(TOE), Vector(f(TOE)) - Vector(f(ANKLE)))
    co = np.array([v.co[:] + (1,) for v in body.data.vertices])
    new = np.zeros((len(co), 3))
    for i, n in enumerate(names):
        new += weight[:, i:i + 1] * (co @ np.array(pose[n]).T)[:, :3]
    new -= [0, new[:, 1].mean(), new[:, 2].min()]
    body.data.vertices.foreach_set("co", new.ravel())
    # The written normals were of the seated body.
    if body.data.has_custom_normals:
        bpy.context.view_layer.objects.active = body
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    body.data.polygons.foreach_set("use_smooth", [True] * len(body.data.polygons))
    body.data.update()



FPS, OF_MESHY = 60, 24
MOVES = "art/meshy/circus/doll_moves.glb"
OUT = "assets/models/circus_doll.glb"
# As large as the dolls on the benches: 0.70 m wide, seated (CircusPlace._doll).
WIDE = 0.70
M_ = "mixamorig:"
NAMES = {"Hips": "hips", "Spine": "belly", "Spine1": "spine", "Spine2": "chest", "Neck": "neck", "Head": "head"}
for one, s in (("Left", "l"), ("Right", "r")):
    NAMES.update({one + "Shoulder": "shoulder_" + s, one + "Arm": "arm_" + s, one + "ForeArm": "fore_" + s, one + "Hand": "hand_" + s,
                  one + "UpLeg": "leg_" + s, one + "Leg": "shin_" + s, one + "Foot": "foot_" + s, one + "ToeBase": "toe_" + s})
NAMES = {M_ + a: b for a, b in NAMES.items()}
# Ours: (clip of Meshy, does it stay in the middle, [(tick of the game, frame of Meshy)]).
CLIPS = {
    "sit": ("wake", False, [(0, 0), (60, 0)]),
    "wake": ("wake", False, [(0, 22), (46, 60), (60, 74)]),
    "idle": ("wake", False, [(0, 100), (90, 130), (180, 100)]),
    "walk": ("walk", True, None),
    "attack_smash": ("smash", False, [(0, 2), (34, 18), (44, 22), (54, 29), (72, 37), (120, 62)]),
    "attack_swing": ("swing", False, [(0, 4), (34, 22), (42, 27), (50, 35), (68, 48), (112, 78)]),
    "hurt": ("hurt", False, [(0, 0), (30, 28.8)]),
    "death": ("hurt", False, [(0, 1), (12, 9), (30, 11)]),
}


def fetch(path):
    before, acts = set(bpy.data.objects), set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=path)
    new = set(bpy.data.objects) - before
    return new, next(o for o in new if o.type == "ARMATURE"), list(set(bpy.data.actions) - acts)


def drop(objects):
    for ob in objects:
        bpy.data.objects.remove(ob, do_unlink=True)


def wear(arm, action):
    arm.animation_data_create()
    arm.animation_data.action = action
    if action is not None and action.slots:
        arm.animation_data.action_slot = action.slots[0]


def tracks(arm, clips):
    wear(arm, None)
    for name, action in clips.items():
        track = arm.animation_data.nla_tracks.new()
        track.name = name
        strip = track.strips.new(name, 0, action)
        if action.slots:
            strip.action_slot = action.slots[0]
        track.mute = True


def fresh(fps):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = fps
    return bpy.context.scene


def gather(folder):
    """Six files of Meshy, each one with the whole body, in one."""
    fresh(OF_MESHY)
    new, arm, _ = fetch(os.path.join(folder, "body.glb"))
    body = next(o for o in new if o.name.startswith("Mesh_0"))
    drop(new - {arm, body})
    # the pictures are the ones that the game already has
    body.data.materials.clear()
    moves = {}
    for name in ("wake", "walk", "smash", "swing", "hurt"):
        new, _, made = fetch(os.path.join(folder, name + ".glb"))
        made[0].name, made[0].use_fake_user = name, True
        moves[name] = made[0]
        drop(new)
    tracks(arm, moves)
    for ob in bpy.data.objects:
        ob.select_set(ob in (arm, body))
    bpy.ops.export_scene.gltf(filepath=MOVES, export_format="GLB", use_selection=True, export_animation_mode="NLA_TRACKS", export_force_sampling=True, export_optimize_animation_size=False)


def build(picture):
    scene = fresh(OF_MESHY)
    seated = load()
    xs = [v.co.x for v in seated.data.vertices]
    zoom = WIDE / (max(xs) - min(xs))
    stand(seated)
    tall = max(v.co.z for v in seated.data.vertices) * zoom
    scene = fresh(OF_MESHY)
    new, src, made = fetch(MOVES)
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
    size = tall / max((body.matrix_world @ v.co).z for v in body.data.vertices)
    turn_ = Matrix.Rotation(math.pi, 4, "Z") @ Matrix.Scale(size, 4)
    rig = bpy.data.objects.new("Rig", src.data.copy())
    rig.data.name = "Rig"
    scene.collection.objects.link(rig)
    rig.data.transform(turn_ @ world)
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
    body.data.transform(turn_ @ place)
    body.matrix_world = Matrix()
    for i, name in enumerate(table):
        group = body.vertex_groups.new(name=name)
        for v in np.nonzero(w[:, i])[0]:
            group.add([int(v)], float(w[v, i]), "REPLACE")
    body.name = body.data.name = "Body"
    body.data.materials.clear()
    body.data.materials.append(bpy.data.materials.new("circus_doll"))
    body.parent = rig
    body.modifiers.new("Armature", "ARMATURE").object = rig
    body.hide_viewport = True
    back = {b: a for a, b in NAMES.items()}
    for bone in rig.pose.bones:
        bone.rotation_mode = "QUATERNION"
    into = (world.to_3x3() @ src.data.bones[M_ + "Hips"].matrix_local.to_3x3()).inverted()

    def hips(frame):
        scene.frame_set(int(frame), subframe=frame - int(frame))
        return world @ src.pose.bones[M_ + "Hips"].head

    def stride():
        """The stretch of the walk that ends as it began."""
        wear(src, moves["walk"])
        poses = []
        for f in range(62):
            scene.frame_set(f)
            poses.append([b.matrix_basis.to_quaternion() for n, b in src.pose.bones.items() if n in NAMES])
        gap = lambda a, b: sum(p.rotation_difference(q).angle for p, q in zip(poses[a], poses[b]))
        a, b = min(((a, b) for a in range(34) for b in range(a + 26, 62)), key=lambda x: gap(*x) + gap(min(x[0] + 1, 61), min(x[1] + 1, 61)))
        print("STRIDE", a, b, round(gap(a, b), 2))
        return a, b

    done, long = {}, {}
    for name, (source, walks, beats) in CLIPS.items():
        if beats is None:
            a, b = stride()
            beats = [(0, a), (round((b - a) * FPS / OF_MESHY), b)]
        ticks, frames = zip(*beats)
        wear(src, moves[source])
        # each clip stands over its place: who sat down got up there, and the blows begin there
        home = hips(100 if source == "wake" else frames[0])
        first, end = hips(frames[0]), hips(frames[-1])
        action = bpy.data.actions.new(name + "_doll")
        action.use_fake_user = True
        wear(rig, action)
        last, feet, gone = {}, [], []
        for t in range(ticks[-1] + 1):
            f = float(np.interp(t, ticks, frames))
            scene.frame_set(int(f), subframe=f - int(f))
            for bone in table:
                a, b = src.pose.bones[back[bone]], rig.pose.bones[bone]
                q, loc = a.matrix_basis.to_quaternion(), a.matrix_basis.to_translation()
                if bone in last and last[bone].dot(q) < 0:
                    q.negate()
                last[bone] = q
                b.rotation_quaternion = q
                b.keyframe_insert("rotation_quaternion", frame=t)
                if bone == "hips":
                    here = world @ a.head
                    share = (f - frames[0]) / max(frames[-1] - frames[0], 1e-6)
                    off = first.lerp(end, share) if walks else home
                    gone.append((here - home) * size)
                    b.location = (loc - into @ Vector((off.x, off.y, 0))) * size * world.to_scale().x
                    b.keyframe_insert("location", frame=t)
            feet.append([(world @ src.pose.bones[M_ + s + "ToeBase"].head) for s in ("Left", "Right")])
        done[name], long[name] = action, ticks[-1]
        way = [min(g.y for g in gone), max(g.y for g in gone)]
        print("CLIP", name, ticks[-1], "speed", round((first.y - end.y) * size * FPS / ticks[-1], 2) if walks else 0, "goes", [round(v, 2) for v in way], "aside", round(max(abs(g.x) for g in gone), 2))
    wear(rig, None)
    for bone in rig.pose.bones:
        bone.matrix_basis = Matrix()
    body.hide_viewport = False
    drop([src])
    scene.render.fps = FPS
    for name, action in done.items():
        for old_one in [a for a in bpy.data.actions if a.name == name]:
            old_one.name = name + "_meshy"
        action.name = name
    tracks(rig, done)
    for ob in bpy.data.objects:
        ob.select_set(ob in (rig, body))
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_animation_mode="NLA_TRACKS", export_force_sampling=True, export_optimize_animation_size=True)
    print("SAVED", round(os.path.getsize(OUT) / 1e6, 1), "MB, tall", round(tall, 2))
    if picture:
        draw(scene, rig, body, done, long, picture)


def draw(scene, rig, body, done, long, picture, wide=12):
    for row, name in enumerate(done):
        wear(rig, done[name])
        for column in range(wide):
            scene.frame_set(int(long[name] * column / (wide - 1)))
            graph = bpy.context.evaluated_depsgraph_get()
            shot = bpy.data.objects.new("shot", bpy.data.meshes.new_from_object(body.evaluated_get(graph), depsgraph=graph))
            shot.matrix_world = Matrix.Translation((column * 2.2, 0, -row * 2.5)) @ Matrix.Rotation(math.pi + 0.7, 4, "Z")
            scene.collection.objects.link(shot)
    body.hide_render = True
    high = len(done) * 2.5
    camera = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    camera.data.type, camera.data.ortho_scale, camera.data.clip_end = "ORTHO", max(wide * 2.2, high), 200
    camera.location, camera.rotation_euler = (wide * 1.1 - 1.1, -60, 2.3 - high / 2), (math.pi / 2, 0, 0)
    scene.collection.objects.link(camera)
    scene.camera = camera
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.render.resolution_x, scene.render.resolution_y = 1800, int(1800 * high / (wide * 2.2))
    scene.render.filepath = os.path.abspath(picture)
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    what, *rest = sys.argv[sys.argv.index("--") + 1:]
    if what == "stand":
        doll = load()
        stand(doll)
        doll.select_set(True)
        bpy.ops.export_scene.gltf(filepath=rest[0], export_format="GLB", use_selection=True, export_image_format="AUTO")
    elif what == "gather":
        gather(rest[0])
    else:
        build(rest[0] if rest else "")
