"""blender -b --python video.py -- OUT boss first last : the frames of the film of one boss. Then: -- OUT join name boss boss ..."""
import math
import os
import sys
import importlib
import numpy as np
import bpy
from mathutils import Matrix, Vector
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
a = sys.argv[sys.argv.index("--") + 1:]
OUT = a[0]
FPS = 30
# clip, times, azimuth from..to, elevation, height looked at, size, where the camera follows
FILM = {
    "bishop": [("idle", 1, (-35, 5), 6, 1.75, 4.4), ("walk", 2, (35, 60), 5, 1.7, 4.4), ("slam", 1, (-40, -30), 6, 1.6, 4.8), ("slam", 1, (62, 72), 5, 1.6, 4.8)],
    "duelist": [("idle", 1, (-35, 5), 4, 1.3, 3.3), ("walk", 3, (35, 60), 4, 1.3, 3.3), ("lunge", 1, (-55, -45), 5, 1.15, 4.2), ("lunge", 1, (75, 85), 4, 1.15, 4.2)]}


def bell_swing(points, n):
    """Direction of the bell for each frame, a pendulum under its ring."""
    size = .42; x = points[0] - [0, 0, size]; v = np.zeros(3); out = []
    for f in range(-60, n):
        p = points[max(f, 0)]
        for _ in range(4):
            v = (v + np.array([0, 0, -9.8]) / 240 * 1.0) * .985
            y = x + v / 120 * 1.0
            y = p + (y - p) / np.linalg.norm(y - p) * size
            side = np.linalg.norm((y - p)[:2]) / size; most = .72  # the ring stops it at 46 degrees
            if side > most or y[2] > p[2]:
                y = p + np.array([*((y - p)[:2] / max(side, 1e-6) * most), -size * math.sqrt(1 - most * most)])
            v = (y - x) * 120; x = y
        if f >= 0:
            out.append((x - p) / size)
    return np.array(out)


def light(kind, name, energy, color, place, size, at):
    l = bpy.data.lights.new(name, kind); l.energy = energy; l.color = color
    if kind == "AREA":
        l.size = size
    else:
        l.shadow_soft_size = size
    o = bpy.data.objects.new(name, l); o.location = place; bpy.context.scene.collection.objects.link(o)
    o.rotation_euler = (Vector(at) - Vector(place)).to_track_quat("-Z", "Y").to_euler()
    return o


def paint(name, color, rough, glow=0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*color, 1); b.inputs["Roughness"].default_value = rough
    if glow:
        b.inputs["Emission Color"].default_value = (*color, 1); b.inputs["Emission Strength"].default_value = glow
    return m


def film(boss):
    body = importlib.import_module(boss); M = importlib.import_module(boss + "_moves")
    r = body.build(); w = body.weapon() if hasattr(body, "weapon") else body.rapier()
    m = M.Maker(r)
    for c in dict.fromkeys(x[0] for x in FILM[boss]):
        getattr(m, c)()
    sc = bpy.context.scene; sc.render.engine = next(e for e in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT") if e in [i.identifier for i in type(sc.render).bl_rna.properties["engine"].enum_items] or e == "BLENDER_EEVEE_NEXT")
    sc.eevee.taa_render_samples = 24; sc.eevee.use_raytracing = True
    sc.render.resolution_x, sc.render.resolution_y = 1280, 720; sc.render.image_settings.file_format = "PNG"
    sc.view_settings.view_transform = "AgX"
    wd = bpy.data.worlds.new("w"); sc.world = wd; wd.use_nodes = True
    b = next(x for x in wd.node_tree.nodes if x.type == "BACKGROUND"); b.inputs[0].default_value = (.10, .11, .15, 1); b.inputs[1].default_value = 1
    # the camera sees a dark hall, the metal still gets its light
    wt = wd.node_tree; lp = wt.nodes.new("ShaderNodeLightPath"); mx = wt.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"
    c4 = [i for i in mx.inputs if i.type == "RGBA"]; c4[0].default_value = (.10, .11, .15, 1); c4[1].default_value = (.006, .006, .009, 1)
    wt.links.new(lp.outputs["Is Camera Ray"], mx.inputs[0]); wt.links.new(next(o for o in mx.outputs if o.type == "RGBA"), b.inputs[0])
    bpy.ops.mesh.primitive_plane_add(size=600); floor = bpy.context.object
    fm = paint("floor", (.055, .052, .05), .55); floor.data.materials.append(fm)
    nt = fm.node_tree; br = nt.nodes.new("ShaderNodeTexBrick"); br.inputs["Scale"].default_value = 1; co = nt.nodes.new("ShaderNodeTexCoord")
    nt.links.new(co.outputs["Object"], br.inputs["Vector"]); br.inputs["Color1"].default_value = (.075, .07, .066, 1); br.inputs["Color2"].default_value = (.05, .047, .045, 1); br.inputs["Mortar"].default_value = (.015, .014, .014, 1)
    br.inputs["Mortar Size"].default_value = .012
    nt.links.new(br.outputs["Color"], next(x for x in nt.nodes if x.type == "BSDF_PRINCIPLED").inputs["Base Color"])
    warm = boss == "bishop"
    rig = [light("AREA", "key", 900 if warm else 750, (1, .86, .68) if warm else (.86, .92, 1), (-4, -6, 5.5), 2.5, (0, 0, 1.5)),
           light("AREA", "back", 900, (.55, .68, 1), (3.5, 5, 5), 2, (0, 0, 1.7)), light("AREA", "fill", 260, (1, .8, .6) if warm else (.7, .8, 1), (6, -5, 2.5), 4, (0, 0, 1.4))]
    homes = [o.location.copy() for o in rig]
    fire = []
    if hasattr(r, "wicks"):
        fm = paint("flame", (1, .50, .14), .5, 14)
        for q in r.wicks:
            bpy.ops.mesh.primitive_uv_sphere_add(radius=.022, segments=12, ring_count=8); o = bpy.context.object; o.data.materials.append(fm)
            v = o.data.vertices
            for k in v:
                k.co.z = k.co.z * (2.6 if k.co.z > 0 else 1)
            fire.append((o, q, "head" if q[1] < -.09 * body.SIZE else "chest"))
        glow = light("POINT", "candles", 45, (1, .58, .25), (0, 0, 3), .15, (0, 0, 0))
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 60
    bell = next((o for o in w.children), None)
    k = 0; rng = np.random.default_rng(3)
    first, last = (int(a[2]), int(a[3])) if len(a) > 3 else (0, 10 ** 6)
    for clip, times, az, el, high, size in FILM[boss]:
        act = bpy.data.actions[clip]; r.arm.animation_data.action = act; r.arm.animation_data.action_slot = act.slots[0]
        n = len(m.done[clip][1]["hips"]) - 1; speed = r.clips[clip]["speed"]; total = n * times // 2
        spots = []
        for f in range(total):
            t = f * 2; s = -speed * t / 60; sc.frame_set(t % n if times > 1 or r.clips[clip]["loop"] else t); r.arm.location = (0, s, 0)
            pr = r.arm.pose.bones["prop_r"]; R = np.array(pr.matrix.to_3x3()) @ r.rest["prop_r"].T
            spots.append((Matrix.Translation(pr.head + Vector((0, s, 0))) @ Matrix(R).to_4x4()))
        if bell:
            hang = [np.array(x @ Vector(w["bell"])) for x in spots]; down = bell_swing(np.array(hang), total)
        for f in range(total):
            k += 1; name = os.path.join(OUT, "%s_%04d.png" % (boss, k))
            if not first <= k <= last or os.path.exists(name):
                continue
            t = f * 2; s = -speed * t / 60; sc.frame_set(t % n if r.clips[clip]["loop"] else t); r.arm.location = (0, s, 0); w.matrix_world = spots[f]
            if bell:
                up = Vector(-down[f]); fwd = spots[f].to_3x3() @ Vector((1, 0, 0)); x = (fwd - up * fwd.dot(up)).normalized(); y = up.cross(x)
                bell.matrix_world = Matrix.Translation(hang[f]) @ Matrix((x, y, up)).transposed().to_4x4()
            for o, q, b in fire:
                pb = r.arm.pose.bones[b]; R = Matrix(np.array(pb.matrix.to_3x3()) @ r.rest[b].T)
                o.location = pb.head + R @ (Vector(q) - Vector(r.head[b])) + Vector((0, s, .018)); o.scale = (1, 1, .85 + .3 * rng.random())
            if fire:
                glow.location = np.mean([list(o.location) for o, _, b in fire if b == "head"], 0) + [0, -.1, .15]; glow.data.energy = 40 + 12 * rng.random()
            for o, h in zip(rig, homes):
                o.location = h + Vector((0, s, 0))
            u = f / max(total - 1, 1); g = math.radians(az[0] + (az[1] - az[0]) * u); e = math.radians(el); at = Vector((0, s - (.45 if clip == "lunge" else .15), high))
            d = Vector((math.sin(g) * math.cos(e), -math.cos(g) * math.cos(e), math.sin(e))); cam.location = at + d * size * 60 / 36 * 16 / 9 * .88
            cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
            sc.render.filepath = name; bpy.ops.render.render(write_still=True)
    print("FRAMES", boss, k)


def join(name, bosses):
    files = [f for b in bosses for f in sorted(x for x in os.listdir(OUT) if x.startswith(b + "_0") and x.endswith(".png"))]
    sc = bpy.context.scene; ed = sc.sequence_editor_create(); strips = ed.strips
    s = strips.new_image("f", os.path.join(OUT, files[0]), 1, 1)
    for f in files[1:]:
        s.elements.append(f)
    s.frame_final_duration = len(files); sc.frame_start, sc.frame_end = 1, len(files)
    sc.render.resolution_x, sc.render.resolution_y = 1280, 720; sc.render.fps = FPS; sc.view_settings.view_transform = "Standard"
    i = sc.render.image_settings
    if hasattr(i, "media_type"):
        i.media_type = "VIDEO"
    i.file_format = "FFMPEG"; g = sc.render.ffmpeg; g.format = "MPEG4"; g.codec = "H264"; g.constant_rate_factor = "HIGH"; g.gopsize = 15
    sc.render.filepath = os.path.join(OUT, name); sc.render.use_file_extension = False
    bpy.ops.render.render(animation=True); print("VIDEO", len(files))


join(a[2], a[3:]) if a[1] == "join" else film(a[1])
