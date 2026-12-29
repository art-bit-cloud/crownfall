"""Takes the two bosses to the game: blender -b --factory-startup --python art/bosses/make.py -- bishop duelist
Writes assets/models/bosses/*.glb and scenes/enemies/bosses/boss_clips.gd."""
import importlib
import json
import math
import os
import sys
import bpy
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
ROOT = os.path.dirname(os.path.dirname(HERE)); OUT = os.path.join(ROOT, "assets", "models", "bosses")
CLIPS = {
    "bishop": ("idle", "walk", "slam", "toll", "grab", "sweep", "pray", "hurt", "fall", "low_idle", "low_grab", "low_toll", "death"),
    "duelist": ("idle", "walk", "lunge", "slash", "riposte", "guard", "cast", "hurt", "broken", "death"),
}
TEXTURE = 2048


def export(name, objects, animated=False):
    # reading a model changes the pace of the scene
    print('PACE', bpy.context.scene.render.fps, bpy.context.scene.render.fps_base); bpy.context.scene.render.fps = 60; bpy.context.scene.render.fps_base = 1
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
        for s in o.material_slots:
            for n in s.material.node_tree.nodes if s.material and s.material.use_nodes else ():
                if n.type == "TEX_IMAGE" and n.image and max(n.image.size) > TEXTURE:
                    n.image.scale(TEXTURE, TEXTURE)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", export_yup=True, use_selection=True, export_animations=animated, export_animation_mode="ACTIONS",
                              export_force_sampling=True, export_optimize_animation_size=True, export_skins=animated, export_image_format="JPEG", export_jpeg_quality=90, export_def_bones=False)


def yup(v):
    return [round(float(v[0]), 4), round(float(v[2]), 4), round(float(-v[1]), 4)]


def wax_hand(r):
    """His left hand alone, with the fingers up, for the hands that come out of the wax."""
    o = r.parts[0].copy(); o.data = r.parts[0].data.copy(); bpy.context.scene.collection.objects.link(o)
    o.modifiers.clear(); o.parent = None; o.name = "wax_hand"
    ids = {g.index for g in o.vertex_groups if g.name in ("hand_l",) or (g.name.startswith(("fa_", "fb_", "ta_", "tb_")) and g.name.endswith("_l"))}
    arm = {g.index for g in o.vertex_groups if g.name == "fore_l"}
    a, b = r.head["fore_l"], r.head["hand_l"]; way = Vector((b - a) / np.linalg.norm(b - a))
    drop = [v.index for v in o.data.vertices if sum(g.weight for g in v.groups if g.group in ids or (g.group in arm and (v.co - Vector(b)).dot(way) > -.22)) < .5]
    import bmesh
    bm = bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.verts[i] for i in drop], context="VERTS")
    # only the biggest piece
    left = set(bm.verts); best = []
    while left:
        stack = [left.pop()]; piece = [stack[0]]
        while stack:
            for e in stack.pop().link_edges:
                for v in e.verts:
                    if v in left:
                        left.discard(v); stack.append(v); piece.append(v)
        best = max(best, piece, key=len)
    keep = set(best); bmesh.ops.delete(bm, geom=[v for v in bm.verts if v not in keep], context="VERTS")
    bm.to_mesh(o.data); bm.free(); o.vertex_groups.clear()
    o.data.transform(way.rotation_difference(Vector((0, 0, 1))).to_matrix().to_4x4() @ Matrix.Translation(-Vector(b - .2 * np.array(way))))
    print("HAND", len(o.data.vertices), [round(x, 2) for x in o.dimensions])
    return o


def candle():
    """A thick candle, as tall as a man, with the wax that ran down its sides."""
    import bmesh
    rng = np.random.default_rng(5); n, m = 48, 40; bm = bmesh.new(); ring = []
    runs = [(rng.uniform(0, 2 * math.pi), rng.uniform(.25, 1.3), rng.uniform(.10, .22), rng.uniform(.02, .05)) for _ in range(15)]
    for j in range(m + 1):
        z = 1.55 * j / m; row = []
        for i in range(n):
            g = 2 * math.pi * i / n; r = .20 + .012 * math.sin(3 * g + z * 2)
            for a, low, wide, fat in runs:
                d = abs((g - a + math.pi) % (2 * math.pi) - math.pi)
                if z > low - .06:
                    r += fat * math.exp(-(d / wide) ** 2) * (1.35 if z < low + .06 else 1) * min(1, (z - low + .06) / .06)
            r += .20 * max(0, 1 - z / .16) ** 2 * (1 + .25 * math.sin(5 * g)); r -= .05 * max(0, (z - 1.48) / .07)
            row.append(bm.verts.new((r * math.cos(g), r * math.sin(g), z + (.03 * math.sin(2 * g) if j == m else 0))))
        ring.append(row)
    for j in range(m):
        for i in range(n):
            bm.faces.new((ring[j][i], ring[j][(i + 1) % n], ring[j + 1][(i + 1) % n], ring[j + 1][i]))
    c = bm.verts.new((0, 0, 1.47))
    for i in range(n):
        bm.faces.new((ring[m][i], ring[m][(i + 1) % n], c))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new("candle"); bm.to_mesh(me); bm.free()
    for f in me.polygons:
        f.use_smooth = True
    o = bpy.data.objects.new("candle", me); bpy.context.scene.collection.objects.link(o)
    w = bpy.data.materials.new("wax"); w.use_nodes = True; b = next(x for x in w.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (.62, .50, .33, 1); b.inputs["Roughness"].default_value = .42; me.materials.append(w)
    return o


def main():
    words = sys.argv[sys.argv.index("--") + 1:]; os.makedirs(OUT, exist_ok=True)
    known = os.path.join(HERE, "clips.json"); clips = json.load(open(known)) if os.path.exists(known) else {}
    for boss in ("bishop", "duelist"):
        if boss not in words:
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True); bpy.context.scene.render.fps = 60
        body = importlib.import_module(boss); r = body.build(); m = importlib.import_module(boss + "_moves").Maker(r)
        for c in CLIPS[boss]:
            getattr(m, c)()
        mine = {}
        for c in CLIPS[boss]:
            i = r.clips[c]; P = m.done[c][1]["hips"]
            mine[c] = {"ticks": i["ticks"], "loop": i["loop"], "speed": i["speed"], "ends": yup(P[-1] - P[0])}
        clips[boss] = {"clips": mine}
        hand = None
        if boss == "bishop":
            hand = wax_hand(r)
            clips[boss]["wicks"] = [["head" if q[1] < -.09 * body.SIZE else "chest", yup(np.array(q) - r.head["head" if q[1] < -.09 * body.SIZE else "chest"])] for q in r.wicks]
        for b in r.arm.pose.bones:
            b.rotation_quaternion, b.location, b.scale = (1, 0, 0, 0), (0, 0, 0), (1, 1, 1)
        # the game looks to the other side
        turn = bpy.data.objects.new("turn", None); bpy.context.scene.collection.objects.link(turn); turn.rotation_euler = (0, 0, math.pi)
        r.arm.parent = turn; r.arm.animation_data.action = None
        for a in list(bpy.data.actions):
            if a.name not in CLIPS[boss]:
                bpy.data.actions.remove(a)
        export(boss, [turn, r.arm] + r.parts, True)
        if hand:
            export("wax_hand", [hand]); export("candle", [candle()])
        w = body.weapon() if boss == "bishop" else body.rapier()
        if boss == "bishop":
            clips[boss]["bell"] = yup(w["bell"]); bell = w.children[0]; bell.parent = None; bell.matrix_world = Matrix(); export("bell", [bell]); export("staff", [w])
        else:
            export("rapier", [w])
    json.dump(clips, open(known, "w"), indent=1)
    made = os.path.join(ROOT, "scenes", "enemies", "bosses"); os.makedirs(made, exist_ok=True)
    with open(os.path.join(made, "boss_clips.gd"), "w", newline="\n") as f:
        f.write("class_name BossClips\nextends RefCounted\n## Written by art/bosses/make.py. Length in ticks and ground speed of each clip, and the places of the lights.\n\nconst ALL: Dictionary[StringName, Dictionary] = {\n")
        for boss, d in clips.items():
            f.write('\t&"%s": {\n' % boss)
            for c, i in d["clips"].items():
                f.write('\t\t&"%s": %s,\n' % (c, json.dumps(i)))
            f.write("\t},\n")
        f.write("}\n\n## Bone and place from the bone, in the space of the body.\nconst WICKS: Array[Array] = [\n")
        for b, q in clips.get("bishop", {}).get("wicks", []):
            f.write('\t[&"%s", Vector3(%s, %s, %s)],\n' % (b, *q))
        f.write("]\nconst BELL: Vector3 = Vector3(%s, %s, %s)\n" % tuple(clips.get("bishop", {}).get("bell", [0, 0, 0])))
    print("BOSSES DONE")


main()
