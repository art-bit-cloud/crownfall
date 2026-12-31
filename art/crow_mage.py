"""Puts the Mago dos Corvos together: the body and the six clips from Meshy in one skeleton, with the staff held in the right hand.
The library moves with empty hands, so the fingers close here, the wrist turns until the staff points where it should, and in the
idle and in the walk the arm that carries the staff is placed by hand.
Usage: blender -b --factory-startup --python art/crow_mage.py -- [picture.png]     Result: art/meshy/crow_mage_rigged.glb, which art/crow_mage_class.py turns into the class"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
SOURCE = os.path.join(HERE, "meshy")
OUT = os.path.join(SOURCE, "crow_mage_rigged.glb")
CLIPS = ("idle", "walk", "run", "raise", "slam", "burst")
FACES, STAFF, GRIP = 60000, 2.08, 0.53
R = "mixamorig:Right"
UP = Vector((0, 0, 1))
# Where the staff points in each clip, how much of it wins over the hand of the library, and how far the wrist may turn.
POINTS = {"idle": ((-0.05, -0.04, 1), 1.0, 180), "walk": ((-0.05, -0.10, 1), 1.0, 180), "run": ((-0.18, -0.62, 0.75), 1.0, 110),
          "raise": ((-0.10, -0.25, 1), 0.75, 85), "slam": ((-0.10, -0.35, 1), 0.7, 85), "burst": ((-0.12, -0.25, 1), 0.75, 85)}


def load(name):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SOURCE, name + ".glb"))
    new = set(bpy.data.objects) - before
    meshes = [o for o in new if o.type == "MESH"]
    return new, next((o for o in new if o.type == "ARMATURE"), None), max(meshes, key=lambda o: len(o.data.polygons), default=None)


def wear(arm, action):
    arm.animation_data_create()
    arm.animation_data.action = action
    if action.slots:
        arm.animation_data.action_slot = action.slots[0]


def ember(ob):
    """The stone gives its own light: an image with only what is red in the color."""
    tree = ob.data.materials[0].node_tree
    skin = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")
    link = next(l for l in tree.links if l.to_node == skin and l.to_socket.identifier == "Base Color")
    node = link.from_node
    while node.type != "TEX_IMAGE":
        node = next(l.from_node for l in tree.links if l.to_node == node and l.from_socket.type == "RGBA")
    wide, high = node.image.size
    p = np.empty(wide * high * 4, np.float32)
    node.image.pixels.foreach_get(p)
    p = p.reshape(-1, 4)
    red = np.clip((p[:, 0] - 2.2 * np.maximum(p[:, 1], p[:, 2])) * 4, 0, 1)
    glow = np.ones_like(p)
    glow[:, :3] = p[:, :3] * red[:, None]
    made = bpy.data.images.new("crow_staff_glow", wide, high)
    made.pixels.foreach_set(glow.ravel())
    made.pack()
    lamp = tree.nodes.new("ShaderNodeTexImage")
    lamp.image = made
    tree.links.new(lamp.outputs[0], next(s for s in skin.inputs if s.identifier == "Emission Color"))
    next(s for s in skin.inputs if s.identifier == "Emission Strength").default_value = 4.0


bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = 24
actions, body, arm = {}, None, None
for name in CLIPS:
    new, a, m = load("crow_mage_" + name + ("" if name == "idle" else "_bones"))
    action = a.animation_data.action
    action.name, action.use_fake_user = name, True
    actions[name] = action
    keep = {a, m} if name == "idle" else set()
    if keep:
        arm, body = a, m
        world = m.matrix_world.copy()
    for ob in new - keep:
        bpy.data.objects.remove(ob, do_unlink=True)
for track in list(arm.animation_data.nla_tracks):
    arm.animation_data.nla_tracks.remove(track)
arm.name, body.name = "CrowMage", "Body"
bpy.context.view_layer.objects.active = body
less = body.modifiers.new("Less", "DECIMATE")
less.ratio = FACES / len(body.data.polygons)
body.modifiers.move(len(body.modifiers) - 1, 0)
bpy.ops.object.modifier_apply(modifier="Less")

# The hand at rest: along the fingers, across the knuckles, and out of the palm.
spot = lambda bone: arm.data.bones[R + bone].head_local.copy()
along = (spot("HandMiddle1") - spot("Hand")).normalized()
across = (spot("HandIndex1") - spot("HandPinky1"))
across = (across - along * across.dot(along)).normalized()
palm = -along.cross(across).normalized()
grip = spot("Hand").lerp(spot("HandMiddle1"), 0.85) + palm * 0.036

new, _, staff = load("crow_staff_v1")
staff.parent = None
staff.name = "Staff"
points = [staff.matrix_world @ v.co for v in staff.data.vertices]
low, high = min(p.z for p in points), max(p.z for p in points)
scale = STAFF / (high - low)
near = [p for p in points if abs(p.z - low - GRIP * (high - low)) < 0.03 * (high - low)]
middle = sum(near, Vector()) / len(near)
turn = Vector((0, 0, 1)).rotation_difference(across).to_matrix().to_4x4()
staff.data.transform(arm.matrix_world @ Matrix.Translation(grip) @ turn @ Matrix.Scale(scale, 4) @ Matrix.Translation(-middle) @ staff.matrix_world)
staff.matrix_world = Matrix()
ember(staff)
for ob in new - {staff}:
    bpy.data.objects.remove(ob, do_unlink=True)
staff.vertex_groups.new(name=R + "Hand").add(range(len(staff.data.vertices)), 1.0, "REPLACE")
staff.parent = arm
staff.matrix_parent_inverse = arm.matrix_world.inverted()
staff.modifiers.new("Armature", "ARMATURE").object = arm

# Only the bones matter from here on, and it is much faster without the bodies.
for ob in (body, staff):
    ob.hide_viewport = True
P = arm.pose.bones
for bone in P:
    bone.rotation_mode = "QUATERNION"


def turned(bone, spin):
    """Turns a bone in the space of the skeleton, about its own head."""
    at = Matrix.Translation(bone.head)
    bone.matrix = at @ spin.to_matrix().to_4x4() @ at.inverted() @ bone.matrix
    bpy.context.view_layer.update()


def reach(target, elbow):
    """Two bones that take the wrist to a point, with the elbow to that side."""
    upper, fore, hand = P[R + "Arm"], P[R + "ForeArm"], P[R + "Hand"]
    a, b = (fore.head - upper.head).length, (hand.head - fore.head).length
    line = target - upper.head
    far = min(line.length, (a + b) * 0.985)
    line.normalize()
    side = (elbow - line * elbow.dot(line)).normalized()
    c = (a * a + far * far - b * b) / (2 * a * far)
    joint = upper.head + line * a * c + side * a * math.sqrt(max(0.0, 1 - c * c))
    turned(upper, (fore.head - upper.head).rotation_difference(joint - upper.head))
    turned(fore, (hand.head - fore.head).rotation_difference(upper.head + line * far - fore.head))


fingers = {}
for finger, bends in {"Index": (58, 72, 45), "Middle": (62, 75, 45), "Ring": (64, 76, 45), "Pinky": (66, 76, 45), "Thumb": (18, 28, 30)}.items():
    axis = across.cross(palm) if finger == "Thumb" else along.cross(palm)
    for i, bend in enumerate(bends):
        bone = P[f"{R}Hand{finger}{i + 1}"]
        fingers[bone] = Quaternion(bone.bone.matrix_local.to_3x3().inverted() @ axis, math.radians(bend))

for name, action in actions.items():
    wear(arm, action)
    first, last = int(action.frame_range[0]), int(round(action.frame_range[1]))
    way, share, most = POINTS[name]
    kept = {}
    for frame in range(first, last + 1):
        scene.frame_set(frame)
        t = 2 * math.pi * (frame - first) / (last - first)
        for bone, bend in fingers.items():
            bone.rotation_quaternion = bend
        bpy.context.view_layer.update()
        hips = P["mixamorig:Hips"].head
        if name == "idle":
            # The foot of the staff rests on the floor, so the hand stays.
            reach(Vector((-0.44, hips.y - 0.40, 1.10)), Vector((-0.8, 0.5, -0.6)))
        elif name == "walk":
            # The staff goes with the left leg, touches the floor and is lifted to the next step.
            reach(Vector((-0.40, hips.y - 0.36 - 0.13 * math.cos(t), 1.13 + 0.05 * max(0.0, math.sin(t)))), Vector((-0.8, 0.5, -0.6)))
        hand = P[R + "Hand"]
        now = (hand.matrix.to_3x3() @ hand.bone.matrix_local.to_3x3().inverted() @ across).normalized()
        want = now.lerp(Vector(way).normalized(), share).normalized()
        if name == "walk":
            want = (want + Vector((0, 0.16 * math.cos(t), 0))).normalized()
        spin = now.rotation_difference(want)
        if spin.angle > math.radians(most):
            spin = Quaternion(spin.axis, math.radians(most))
        # Never into the floor: near it the staff lies down, with the crown ahead.
        want = spin @ now
        room = max(-0.05, (hand.head.z - 0.09) / (STAFF * GRIP))
        if want.z > room:
            flat = Vector((want.x, want.y - 0.35, 0)).normalized() * math.sqrt(max(0.0, 1 - room * room))
            spin = now.rotation_difference(Vector((flat.x, flat.y, room)))
        # The forearm shares the turn about itself, or the wrist would wring.
        fore = P[R + "ForeArm"]
        axis = (hand.head - fore.head).normalized()
        roll = 2 * math.atan2(Vector(spin[1:]).dot(axis), spin.w)
        roll = (roll + math.pi) % (2 * math.pi) - math.pi
        goal = spin.to_matrix() @ hand.matrix.to_3x3()
        turned(fore, Quaternion(axis, max(-1.25, min(1.25, roll * 0.6))))
        hand.matrix = Matrix.Translation(hand.head) @ goal.to_4x4()
        bpy.context.view_layer.update()
        for bone in [P[R + "Arm"], fore, hand] + list(fingers):
            q = bone.rotation_quaternion.copy()
            if bone in kept and kept[bone].dot(q) < 0:
                q.negate()
            bone.rotation_quaternion = kept[bone] = q
            bone.keyframe_insert("rotation_quaternion", frame=frame)
for ob in (body, staff):
    ob.hide_viewport = False

for name, action in actions.items():
    track = arm.animation_data.nla_tracks.new()
    track.name = name
    strip = track.strips.new(name, int(action.frame_range[0]), action)
    if action.slots:
        strip.action_slot = action.slots[0]
    track.mute = True
arm.animation_data.action = None
for bone in P:
    bone.matrix_basis = Matrix()
os.makedirs(os.path.dirname(OUT), exist_ok=True)
body.data.materials[0].name, staff.data.materials[0].name = "crow_mage", "crow_staff"
for ob in (body, staff):
    for image in [n.image for n in ob.data.materials[0].node_tree.nodes if n.type == "TEX_IMAGE"]:
        if "glow" not in image.name:
            image.name = ("crow_mage_" if ob is body else "crow_staff_") + image.name.split(".")[0]
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_animation_mode="NLA_TRACKS", export_force_sampling=True, export_optimize_animation_size=False)
print("MAGE", len(body.data.polygons), len(staff.data.polygons), {n: tuple(a.frame_range) for n, a in actions.items()})

if len(sys.argv) > sys.argv.index("--") + 1 if "--" in sys.argv else False:
    # A picture with every clip, eight moments of each, seen from the front and a little to the side.
    for row, (name, action) in enumerate(actions.items()):
        wear(arm, action)
        for column in range(8):
            scene.frame_set(int(action.frame_range[0] + (action.frame_range[1] - action.frame_range[0]) * column / 8))
            graph = bpy.context.evaluated_depsgraph_get()
            for ob in (body, staff):
                solid = ob.evaluated_get(graph)
                copy = bpy.data.objects.new("shot", bpy.data.meshes.new_from_object(solid, depsgraph=graph))
                scene.collection.objects.link(copy)
                copy.matrix_world = Matrix.Translation((column * 2.3, 0, -row * 3.0)) @ Matrix.Rotation(0.6, 4, "Z") @ solid.matrix_world
    for ob in (body, staff):
        ob.hide_render = True
    camera = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    camera.data.type, camera.data.ortho_scale = "ORTHO", 18.6
    camera.location, camera.rotation_euler = (8.05, -40, -6.2), (math.pi / 2, 0, 0)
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
    scene.render.resolution_x, scene.render.resolution_y = 1860, 1820
    scene.view_settings.view_transform = "Standard"
    scene.render.filepath = os.path.abspath(sys.argv[sys.argv.index("--") + 1])
    bpy.ops.render.render(write_still=True)
