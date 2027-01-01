"""The bellows camera of the merchant, as the picture of the shop. Usage: blender -b --factory-startup -P art/photo_camera.py -- <png>"""
import math
import sys

import bpy
from mathutils import Vector

OUT = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def material(name, color, metal, rough, worn=0.35, grain=18.0, bump=0.25, dark=0.35):
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    nodes, links = made.node_tree.nodes, made.node_tree.links
    skin = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
    skin.inputs["Metallic"].default_value = metal
    place = nodes.new("ShaderNodeTexCoord")
    noise = nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = grain
    noise.inputs["Detail"].default_value = 8.0
    links.new(place.outputs["Object"], noise.inputs["Vector"])
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.32
    ramp.color_ramp.elements[1].position = 0.68
    ramp.color_ramp.elements[0].color = (*[c * dark for c in color], 1)
    ramp.color_ramp.elements[1].color = (*color, 1)
    links.new(noise.outputs["Fac"], ramp.inputs["Fac"])
    links.new(ramp.outputs["Color"], skin.inputs["Base Color"])
    spread = nodes.new("ShaderNodeMapRange")
    spread.inputs["To Min"].default_value = rough + worn * 0.5
    spread.inputs["To Max"].default_value = rough
    links.new(noise.outputs["Fac"], spread.inputs["Value"])
    links.new(spread.outputs["Result"], skin.inputs["Roughness"])
    relief = nodes.new("ShaderNodeBump")
    relief.inputs["Strength"].default_value = bump
    relief.inputs["Distance"].default_value = 0.03
    links.new(noise.outputs["Fac"], relief.inputs["Height"])
    links.new(relief.outputs["Normal"], skin.inputs["Normal"])
    return made


GOLD = material("gold", (0.80, 0.50, 0.17), 1.0, 0.24, 0.3, 7.0, 0.12, 0.45)
STEEL = material("steel", (0.30, 0.28, 0.27), 1.0, 0.3, 0.3, 9.0, 0.2, 0.4)
LEATHER = material("leather", (0.085, 0.035, 0.022), 0.0, 0.42, 0.3, 26.0, 0.6, 0.4)
RED = material("red", (0.32, 0.02, 0.018), 0.0, 0.5, 0.3, 14.0, 0.3, 0.45)
GLASS = material("glass", (0.02, 0.07, 0.16), 0.0, 0.03, 0.0, 2.0, 0.0, 0.3)
GEM = material("gem", (0.75, 0.03, 0.02), 0.0, 0.06, 0.0, 3.0, 0.0, 0.5)


def done(thing, skin, bevel=0.0, steps=3):
    thing.data.materials.append(skin)
    if bevel:
        soft = thing.modifiers.new("bevel", "BEVEL")
        soft.width, soft.segments, soft.limit_method = bevel, steps, "ANGLE"
    for face in thing.data.polygons:
        face.use_smooth = True
    return thing


def box(at, size, skin, bevel=0.03):
    bpy.ops.mesh.primitive_cube_add(size=1, location=at)
    thing = bpy.context.object
    thing.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return done(thing, skin, bevel)


def tube(at, radius, deep, skin, bevel=0.02, along="Y", sides=64):
    turn = {"Y": (math.pi / 2, 0, 0), "Z": (0, 0, 0), "X": (0, math.pi / 2, 0)}[along]
    bpy.ops.mesh.primitive_cylinder_add(vertices=sides, radius=radius, depth=deep, location=at, rotation=turn)
    return done(bpy.context.object, skin, bevel)


def ring(at, radius, thick, skin):
    bpy.ops.mesh.primitive_torus_add(location=at, rotation=(math.pi / 2, 0, 0), major_radius=radius, minor_radius=thick, major_segments=72, minor_segments=16)
    return done(bpy.context.object, skin)


# The lens looks to -Y. The body behind, with gold on its edges.
box((0, 0.62, 0), (2.3, 0.62, 1.9), LEATHER, 0.06)
for z in (-0.95, 0.95):
    box((0, 0.62, z), (2.42, 0.72, 0.13), GOLD)
for x in (-1.15, 1.15):
    box((x, 0.62, 0), (0.13, 0.72, 1.9), GOLD)
for x in (-1.15, 1.15):
    for z in (-0.95, 0.95):
        box((x, 0.62, z), (0.34, 0.8, 0.34), STEEL, 0.05)
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.07, location=(x, 0.2, z))
        done(bpy.context.object, GOLD)

# The bellows, folds that go down to the plate of the lens.
points, faces, folds = [], [], 12
for i in range(folds + 1):
    share = i / folds
    half = (0.86 - 0.2 * share) - (0.085 if i % 2 else 0.0)
    y = 0.3 - 1.0 * share
    points += [(-half, y, -half), (half, y, -half), (half, y, half), (-half, y, half)]
    if i:
        a = (i - 1) * 4
        faces += [(a + k, a + (k + 1) % 4, a + 4 + (k + 1) % 4, a + 4 + k) for k in range(4)]
mesh = bpy.data.meshes.new("bellows")
mesh.from_pydata(points, [], faces)
bellows = bpy.data.objects.new("bellows", mesh)
scene.collection.objects.link(bellows)
mesh.materials.append(RED)
wall = bellows.modifiers.new("wall", "SOLIDIFY")
wall.thickness = 0.02

# The plate, the rails and the lens.
box((0, -0.78, 0), (1.62, 0.14, 1.62), STEEL, 0.05)
box((0, -0.85, 0), (1.42, 0.06, 1.42), LEATHER, 0.03)
box((0, -0.1, -0.98), (1.3, 1.7, 0.1), LEATHER, 0.03)
for x in (-0.55, 0.55):
    box((x, -0.12, -0.9), (0.1, 1.75, 0.09), GOLD, 0.02)
for x in (-0.62, 0.62):
    for z in (-0.62, 0.62):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.06, location=(x, -0.89, z))
        done(bpy.context.object, GOLD)
tube((0, -1.0, 0), 0.6, 0.3, GOLD, 0.04)
for i in range(28):
    a = i / 28 * math.tau
    knob = box((math.cos(a) * 0.6, -1.0, math.sin(a) * 0.6), (0.06, 0.2, 0.05), GOLD, 0.012)
    knob.rotation_euler = (0, -a, 0)
tube((0, -1.18, 0), 0.52, 0.26, STEEL, 0.03)
ring((0, -1.31, 0), 0.47, 0.055, GOLD)
tube((0, -1.29, 0), 0.43, 0.06, LEATHER, 0.0)
bpy.ops.mesh.primitive_uv_sphere_add(radius=0.4, location=(0, -1.27, 0), segments=64, ring_count=32)
lens = done(bpy.context.object, GLASS)
lens.scale = (1, 0.38, 1)

# The finder over the body, with a red stone in a diamond, as on the flasks, and the button.
box((0, 0.55, 1.2), (0.78, 0.6, 0.42), STEEL, 0.06)
box((0, 0.55, 1.44), (0.9, 0.7, 0.09), GOLD, 0.03)
frame = box((0, 0.22, 1.2), (0.34, 0.08, 0.34), GOLD, 0.02)
frame.rotation_euler = (0, math.pi / 4, 0)
stone = box((0, 0.17, 1.2), (0.2, 0.1, 0.2), GEM, 0.04)
stone.rotation_euler = (0, math.pi / 4, 0)
tube((-0.82, 0.62, 1.1), 0.15, 0.2, GOLD, 0.03, "Z")
tube((0.82, 0.62, 1.08), 0.2, 0.14, STEEL, 0.03, "Z")
tube((0.82, 0.62, 1.17), 0.14, 0.1, GOLD, 0.02, "Z")

bpy.ops.object.light_add(type="AREA", location=(-3.4, -4.6, 4.8))
key = bpy.context.object
key.data.energy, key.data.size, key.data.color = 620, 2.6, (1.0, 0.9, 0.78)
bpy.ops.object.light_add(type="AREA", location=(4.6, -2.0, 1.0))
fill = bpy.context.object
fill.data.energy, fill.data.size, fill.data.color = 170, 3.0, (0.6, 0.75, 1.0)
bpy.ops.object.light_add(type="AREA", location=(1.5, 4.5, 4.5))
rim = bpy.context.object
rim.data.energy, rim.data.size = 520, 2.0
for lamp in (key, fill, rim):
    lamp.rotation_euler = (Vector((0, 0, 0)) - lamp.location).to_track_quat("-Z", "Y").to_euler()
world = bpy.data.worlds.new("world")
world.use_nodes = True
back = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
back.inputs["Color"].default_value = (0.5, 0.45, 0.42, 1)
back.inputs["Strength"].default_value = 0.35
scene.world = world

bpy.ops.object.camera_add(location=(-3.9, -7.2, 2.7))
eye = bpy.context.object
eye.data.lens = 85
eye.rotation_euler = (Vector((0, -0.1, 0.12)) - eye.location).to_track_quat("-Z", "Y").to_euler()
eye.data.type = "ORTHO"
eye.data.ortho_scale = 3.2
eye.data.shift_x, eye.data.shift_y = -0.097, 0.03
scene.camera = eye
scene.render.engine = "CYCLES"
scene.cycles.samples = 160
scene.render.film_transparent = True
scene.render.resolution_x = scene.render.resolution_y = 313
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
scene.view_settings.view_transform = "Standard"
scene.render.filepath = OUT
bpy.ops.render.render(write_still=True)
