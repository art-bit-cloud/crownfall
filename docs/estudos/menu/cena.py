"""The two pictures of the menu sketch: the hero coming out of the dark and the sword alone, with no background.
Usage: blender -b --factory-startup -P docs/estudos/menu/cena.py -- <folder of assets> <sword, or a model of assets/models such as hero, ninja_v2> <out.png> [scale %] [samples] [move right, m] [move down, m]"""
import bpy, sys
from mathutils import Vector
a = sys.argv[sys.argv.index('--') + 1:]
assets, what, out = a[:3]
scale = int(a[3]) if len(a) > 3 else 100
samples = int(a[4]) if len(a) > 4 else 128
right, down = (float(a[5]), float(a[6])) if len(a) > 6 else (0, 0)
bpy.ops.wm.read_factory_settings(use_empty=True)
s = bpy.context.scene
bpy.ops.import_scene.gltf(filepath=assets + ('/gear/ruin.glb' if what == 'sword' else f'/models/{what}.glb'))
for o in list(s.objects):
    if o.name.startswith('Icosphere'):
        bpy.data.objects.remove(o)
s.render.engine = 'CYCLES'
try:
    p = bpy.context.preferences.addons['cycles'].preferences
    p.compute_device_type = 'OPTIX'
    p.get_devices()
    for d in p.devices:
        d.use = d.type == 'OPTIX'
    s.cycles.device = 'GPU'
except Exception as e:
    print('CPU', e)
s.cycles.samples = samples
s.cycles.use_denoising = True
s.render.resolution_x, s.render.resolution_y = (2200, 520) if what == 'sword' else (1920, 1080)
s.render.resolution_percentage = scale
s.render.film_transparent = True
s.render.image_settings.file_format = 'PNG'
s.render.image_settings.color_mode = 'RGBA'
s.view_settings.view_transform = 'AgX'
s.view_settings.look = next((i.identifier for i in s.view_settings.bl_rna.properties['look'].enum_items if 'Medium High' in i.identifier), 'None')
w = bpy.data.worlds.new('w')
s.world = w
w.use_nodes = True
b = next(n for n in w.node_tree.nodes if n.type == 'BACKGROUND')
b.inputs[0].default_value = (.10, .14, .2, 1)
b.inputs[1].default_value = .12


def light(at, to, size, power, color, size_y=None):
    d = bpy.data.lights.new('l', 'AREA')
    d.energy, d.color, d.size = power, color, size
    if size_y:
        d.shape, d.size_y = 'RECTANGLE', size_y
    o = bpy.data.objects.new('l', d)
    s.collection.objects.link(o)
    o.location = at
    o.rotation_euler = (Vector(to) - Vector(at)).to_track_quat('-Z', 'Y').to_euler()


cam = bpy.data.objects.new('c', bpy.data.cameras.new('c'))
s.collection.objects.link(cam)
s.camera = cam
FIRE, COLD = (1, .33, .08), (.45, .65, 1)
if what != 'sword':
    rig = next(o for o in s.objects if o.type == 'ARMATURE')
    rig.animation_data_create()
    rig.animation_data.action = next(x for n in ('relax', 'idle') for x in bpy.data.actions if x.name.startswith(n))
    if hasattr(rig.animation_data, 'action_slot') and not rig.animation_data.action_slot:
        rig.animation_data.action_slot = rig.animation_data.action_suitable_slots[0]
    for t in rig.animation_data.nla_tracks:
        t.mute = True
    s.frame_set(20)
    head = Vector((0, 0, 1.45))
    cam.location = (.115 + right, 3.3, 1.2 + down)
    cam.data.lens = 84
    cam.rotation_euler = (Vector((.115 + right, 0, 1.52 + down)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    light((1.5, -1.3, 2.3), head, .7, 330, FIRE, 2)
    light((-1.6, -1.2, 2.0), head, .6, 230, COLD, 2)
    light((.1, -1.2, 3.0), head, .8, 90, (1, .75, .5))
    light((.3, 1.5, .25), (0, 0, 1.3), 1.6, 9, FIRE, .25)
    light((-1.3, 2.2, 2.3), head, .7, 3.5, (.8, .88, 1))
else:
    o = next(o for o in s.objects if o.type == 'MESH')
    mid = Vector((0, .65, 0))
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = 2.3
    cam.location = mid + Vector((5, 0, 0))
    cam.rotation_euler = Vector((-1, 0, 0)).to_track_quat('-Z', 'Y').to_euler()
    light((1.0, .5, 1.5), mid, 2.4, 34, (.75, .86, 1), .3)
    light((.8, -1.2, .5), (0, .3, 0), .5, 20, FIRE)
    light((.9, 2.3, -.5), (0, 1.2, 0), .5, 22, FIRE)
    light((3, .7, -.6), mid, 2.5, 16, (1, .85, .7), .5)
s.render.filepath = out
bpy.ops.render.render(write_still=True)
