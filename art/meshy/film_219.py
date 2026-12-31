"""Film of the test: the movement as it came, and beside the blow of today, both with the light sword and the time of the game.
blender -b <slash.blend> --python art/meshy/film_219.py -- <folder for the frames> <out.mp4> [still,still,...]"""
import bpy, math, os, sys
from mathutils import Matrix, Vector
args = sys.argv[sys.argv.index("--") + 1:]
folder, film = args[:2]
s = bpy.context.scene
A = bpy.data.actions
hero = bpy.data.objects["Hero"]
hero.animation_data_clear()
twin = hero.copy(); s.collection.objects.link(twin)
for o in [o for o in bpy.data.objects if o.parent == hero]:
    c = o.copy(); s.collection.objects.link(c); c.parent = twin
    c.matrix_parent_inverse = o.matrix_parent_inverse
    # the blow of today stays as it is in the game
    for k in list(c.constraints): c.constraints.remove(k)
    for m in c.modifiers:
        if m.type == "ARMATURE": m.object = twin
today = A["attack_1"]; L = today.frame_range[1]; HIT = 0.419 * L


def now_at(t):
    """The clock of the game: 10 ticks to the blow and 17 after it, 1.2 times faster with the light sword."""
    t *= 1.2
    return t * HIT / 10 if t < 10 else min(HIT + (t - 10) * (L - HIT) / 17, L)


w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True
next(n for n in w.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (0.16, 0.18, 0.22, 1)
for e, r, size in ((4.5, (50, 0, 145), 0.1), (3, (60, 0, -50), 0.3), (1.5, (70, 0, 60), 0.3)):
    l = bpy.data.objects.new("l", bpy.data.lights.new("l", "SUN")); l.data.energy = e; l.data.angle = size
    l.rotation_euler = [math.radians(x) for x in r]; s.collection.objects.link(l)
bpy.ops.mesh.primitive_plane_add(size=60); g = bpy.context.object; m = bpy.data.materials.new("floor"); m.use_nodes = True
t = m.node_tree; b = next(n for n in t.nodes if n.type == "BSDF_PRINCIPLED"); k = t.nodes.new("ShaderNodeTexChecker"); k.inputs["Scale"].default_value = 60
k.inputs["Color1"].default_value = (0.055, 0.057, 0.062, 1); k.inputs["Color2"].default_value = (0.085, 0.088, 0.095, 1)
co = t.nodes.new("ShaderNodeTexCoord"); t.links.new(co.outputs["Generated"], k.inputs["Vector"]); t.links.new(k.outputs["Color"], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = 0.9
g.data.materials.append(m)
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); s.collection.objects.link(cam); s.camera = cam; cam.data.lens = 50
ink = bpy.data.materials.new("ink"); ink.use_nodes = True
b = next(n for n in ink.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); b.inputs["Emission Color"].default_value = (1, 1, 1, 1); b.inputs["Emission Strength"].default_value = 1


def label(size, x, y):
    o = bpy.data.objects.new("t", bpy.data.curves.new("t", "FONT")); s.collection.objects.link(o); o.parent = cam
    o.data.align_x = "CENTER"; o.data.size = size; o.location = (x, y, -2); o.data.materials.append(ink); return o


title, left, right = label(0.055, 0, 0.32), label(0.05, -0.36, -0.36), label(0.05, 0.36, -0.36)
s.render.engine = next(e for e in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT") if e in [i.identifier for i in s.render.bl_rna.properties["engine"].enum_items] or e == "BLENDER_EEVEE")
s.eevee.taa_render_samples = 12
s.render.resolution_x, s.render.resolution_y = 1280, 720
s.view_settings.view_transform = "AgX"; s.view_settings.exposure = 0.6

# (frames, title, two heroes, angle of the camera, frame of the movement at each frame)
RAW, GAME = A["slash_219_raw"], A["slash_219_game"]
shots = [(90, "Movimento 219, como veio do Meshy", False, 35, lambda f: f), (90, "Movimento 219, visto do outro lado", False, -60, lambda f: f)]
shots += [(60, "Na velocidade do jogo", True, 25, lambda f: f)] * 3
shots += [(150, "4 vezes mais lento", True, 25, lambda f: f / 4)]
plan = [(shot, f) for shot in shots for f in range(shot[0])]
only = [int(x) for x in args[2].split(",")] if len(args) > 2 else range(len(plan))
os.makedirs(folder, exist_ok=True)


def show(o, yes):
    for c in o.children: c.hide_render = not yes


for n in only:
    # a frame that is already in the folder is not made again
    if len(args) < 3 and os.path.exists(os.path.join(folder, "%04d.png" % n)): continue
    (length, words, two, angle, clock), f = plan[n]
    title.data.body = words
    left.data.body, right.data.body = ("Hoje: Lâmina Leve", "Teste: 219") if two else ("", "")
    show(twin, two)
    # she who watches is in front of him: his +Y comes to the camera, and the first one stays at the left of the picture
    d = math.radians(angle); way = Vector((math.sin(d), math.cos(d), 0.22)).normalized(); side = Vector((-math.cos(d), math.sin(d), 0))
    t = clock(f)
    if two:
        hero.location, twin.location = side * 1.25, side * -1.25
        twin.pose.apply_pose_from_action(today, evaluation_time=now_at(t))
        hero.pose.apply_pose_from_action(GAME, evaluation_time=min(t, 36))
    else:
        hero.location = (0, 0, 0); hero.pose.apply_pose_from_action(RAW, evaluation_time=t)
    at = Vector((0, 0.1, 1.05)); cam.location = at + way * (8.6 if two else 6.6); cam.rotation_euler = (-way).to_track_quat("-Z", "Y").to_euler()
    s.render.filepath = os.path.join(folder, "%04d.png" % n); bpy.ops.render.render(write_still=True)
if len(args) > 2: sys.exit()
v = bpy.data.scenes.new("film"); v.render.fps = 60; v.render.resolution_x, v.render.resolution_y = 1280, 720
v.view_settings.view_transform = "Standard"
v.sequence_editor_create()
strips = v.sequence_editor.strips
i = strips.new_image("i", os.path.join(folder, "0000.png"), 1, 1)
for n in range(1, len(plan)): i.elements.append("%04d.png" % n)
i.frame_final_duration = len(plan); v.frame_start, v.frame_end = 1, len(plan)
if hasattr(v.render.image_settings, "media_type"): v.render.image_settings.media_type = "VIDEO"
v.render.image_settings.file_format = "FFMPEG"; v.render.ffmpeg.format = "MPEG4"; v.render.ffmpeg.codec = "H264"; v.render.ffmpeg.constant_rate_factor = "HIGH"
v.render.filepath = film
bpy.ops.render.render(animation=True, scene="film")
