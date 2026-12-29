"""Simulates a real fire (Mantaflow) and renders it frame by frame, for the sheet of the flames of the game.
Usage: blender --background --factory-startup --python art/props/fire.py -- <working folder> [test]
Then art/props/fire_sheet.py joins the frames.
"""
import math
import os
import sys
import bpy

args = sys.argv[sys.argv.index("--") + 1:]
WORK = os.path.abspath(args[0])
TEST = "test" in args
FIRST, COUNT, BLEND = 50, 64, 16
RES = 96 if TEST else 160
# for the trials: name=value after the folder
KNOB = {"vorticity": 0.08, "burn": 1.1, "swirl": 0.45, "air": 0.14, "heat": 3.4, "rise": 0.35, "fuel": 1.0}
for arg in args:
    if "=" in arg:
        KNOB[arg.split("=")[0]] = float(arg.split("=")[1])

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = 30
scene.frame_start, scene.frame_end = 1, 72 if TEST else FIRST + COUNT + BLEND

bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, 1.25))
domain = bpy.context.object
domain.scale = (1.5, 1.5, 2.7)
bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
m = domain.modifiers.new("Fluid", "FLUID")
m.fluid_type = "DOMAIN"
d = m.domain_settings
d.domain_type = "GAS"
d.resolution_max = RES
d.cache_directory = os.path.join(WORK, "cache_%d" % RES)
d.cache_frame_start, d.cache_frame_end = 1, scene.frame_end
d.cache_type = "ALL"
d.use_adaptive_domain = False
d.alpha, d.beta = 0.6, KNOB["heat"]
d.vorticity = KNOB["vorticity"]
d.burning_rate = KNOB["burn"]
d.flame_smoke = 0.6
d.flame_vorticity = KNOB["swirl"]
d.flame_ignition, d.flame_max_temp = 1.4, 2.6
d.use_dissolve_smoke = True
d.dissolve_speed = 22
d.use_noise = False
if d.use_noise:
    d.noise_scale = 2
    d.noise_strength = 0.8

# several uneven beds of coal, each with a breath of its own
beds = [(0, 0, 0.27, 1.0), (0.25, 0.10, 0.10, 0.7), (-0.25, 0.10, 0.11, 0.8), (-0.10, -0.26, 0.10, 0.7), (0.16, -0.22, 0.09, 0.7)]
for i, (x, y, r, fuel) in enumerate(beds):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=(x, y, 0.06), segments=24, ring_count=12)
    bed = bpy.context.object
    bed.scale.z = 0.25
    f = bed.modifiers.new("Fluid", "FLUID")
    f.fluid_type = "FLOW"
    s = f.flow_settings
    s.flow_type = "FIRE"
    s.flow_behavior = "INFLOW"
    s.use_initial_velocity = True
    s.velocity_coord = (0, 0, KNOB["rise"])
    s.surface_distance = 0.6
    for frame in range(1, scene.frame_end + 4, 4):
        s.fuel_amount = fuel * KNOB["fuel"] * (0.8 + 0.75 * math.sin(frame * (0.33 + i * 0.07) + i * 2.1) * math.sin(frame * 0.19 + i))
        s.keyframe_insert("fuel_amount", frame=frame)
    bed.hide_render = True

# the air pulls the tongues apart
for size, force, seed in [(0.45, 5.0, 3), (0.16, 3.0, 8)]:
    bpy.ops.object.effector_add(type="TURBULENCE", location=(0, 0, 1))
    air = bpy.context.object.field
    air.size, air.strength, air.seed, air.flow = size, force * KNOB["air"], seed, 0.0
    where = bpy.context.object
    where.location.z = 0
    where.keyframe_insert("location", frame=1)
    where.location.z = 5
    where.keyframe_insert("location", frame=scene.frame_end)

material = bpy.data.materials.new("fire")
material.use_nodes = True
tree = material.node_tree
tree.nodes.clear()
out = tree.nodes.new("ShaderNodeOutputMaterial")
flame = tree.nodes.new("ShaderNodeAttribute")
flame.attribute_name = "flame"
smoke = tree.nodes.new("ShaderNodeAttribute")
smoke.attribute_name = "density"
ramp = tree.nodes.new("ShaderNodeValToRGB")
ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[0].color = 0.03, (0, 0, 0, 1)
ramp.color_ramp.elements[1].position, ramp.color_ramp.elements[1].color = 0.95, (0.10, 0.10, 0.10, 1)
# a flame shines in its skin, where the fuel meets the air, and is thin inside: that is what draws the tongues
for place, light in [(0.16, 0.25), (0.34, 1.0), (0.55, 0.45)]:
    ramp.color_ramp.elements.new(place).color = (light, light, light, 1)
glow = tree.nodes.new("ShaderNodeEmission")
strength = tree.nodes.new("ShaderNodeMath")
strength.operation = "MULTIPLY"
strength.inputs[1].default_value = 2.2
tree.links.new(flame.outputs["Fac"], ramp.inputs[0])
tree.links.new(ramp.outputs["Color"], strength.inputs[0])
tree.links.new(strength.outputs[0], glow.inputs["Strength"])
tree.links.new(glow.outputs[0], out.inputs["Volume"])
domain.data.materials.append(material)

camera = bpy.data.cameras.new("eye")
camera.type = "ORTHO"
camera.ortho_scale = 2.4
eye = bpy.data.objects.new("eye", camera)
eye.location, eye.rotation_euler = (0, -8, 1.17), (math.radians(90), 0, 0)
scene.collection.objects.link(eye)
scene.camera = eye
scene.render.engine = "CYCLES"
scene.cycles.samples = 24 if TEST else 64
scene.cycles.use_denoising = False
scene.cycles.volume_bounces = 0
try:
    p = bpy.context.preferences.addons["cycles"].preferences
    p.compute_device_type = "OPTIX"
    p.get_devices()
    for device in p.devices:
        device.use = device.type != "CPU"
    scene.cycles.device = "GPU"
except Exception as problem:
    print("NO GPU", problem)
scene.render.resolution_x, scene.render.resolution_y = 256, 512
scene.render.film_transparent = False
scene.view_settings.view_transform = "Raw"
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "BW"
scene.render.image_settings.color_depth = "16"

bpy.ops.wm.save_as_mainfile(filepath=os.path.join(WORK, "fire.blend"))
with bpy.context.temp_override(object=domain, active_object=domain, selected_objects=[domain]):
    print("BAKE", bpy.ops.fluid.bake_all())
frames = [48, 56, 64, 72] if TEST else range(FIRST, FIRST + COUNT + BLEND)
for frame in frames:
    scene.frame_set(frame)
    scene.render.filepath = os.path.join(WORK, "raw_%03d.png" % frame)
    bpy.ops.render.render(write_still=True)
print("FIRE_DONE")
