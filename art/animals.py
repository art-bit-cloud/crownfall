"""Animals of the open world: the bodies of Tripo on a clean skeleton of ours, moved by the clips of Quaternius (CC0).

blender -b --factory-startup --python art/animals.py -- [wolf] [stag] [boar]

The rig that Tripo gives has other bones for each animal, so it is left out. The turns of each part come from the source as differences
from its standing pose, and the feet follow the feet of the source (two bones and a foot), so that they do not slide.
"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "assets", "models")
FPS = 30

# Joints in the space of the Tripo model: ahead, left, up. The right legs are given only when they stand elsewhere.
ANIMALS = {
    "wolf": {
        "source": "Wolf", "reach": (.10, .35, .15, -.15), "length": 1.95, "middle": 0.01,
        "body": {"hips": (-.17, .43), "spine": (-.02, .44), "chest": (.10, .45), "neck": (.22, .46), "neck2": (.30, .49), "head": (.36, .50), "tip": (.49, .44)},
        "tail": [(-.24, .43), (-.33, .32), (-.41, .20), (-.49, .08)], "tail_from": ["Tail2", "Tail4", "Tail6"],
        "front": [(.25, .38), (.25, .27), (.265, .07), (.32, .0)], "front_y": (.07, -.055),
        "hind": [(-.15, .40), (-.10, .25), (-.225, .14), (-.205, .04), (-.15, .0)], "hind_y": (.075, -.06),
        "clips": {"idle": "Idle", "walk": "Walk", "run": "Gallop", "graze": "Eating", "hurt": "Idle_HitReact1", "death": "Death", "attack_bite": "Attack"},
    },
    "stag": {
        "source": "Stag", "reach": (.16, .50, .25, -.25), "length": 2.05, "middle": .03,
        "body": {"hips": (-.30, .50), "spine": (-.10, .51), "chest": (.05, .53), "neck": (.20, .56), "neck2": (.27, .65), "head": (.32, .73), "tip": (.45, .65)},
        "tail": [(-.38, .54), (-.42, .52), (-.44, .49), (-.455, .46)], "tail_from": ["Tail1", "Tail2", "Tail3"],
        "front": [(.16, .46), (.155, .20), (.16, .06), (.20, .0)], "front_y": (.10, -.035),
        "hind": [(-.28, .46), (-.25, .33), (-.40, .22), (-.385, .06), (-.34, .0)], "hind_y": (.09, -.04),
        "clips": {"idle": "Idle", "walk": "Walk", "run": "Gallop", "graze": "Eating", "hurt": "Idle_HitReact1", "death": "Death", "attack_gore": "Attack_Headbutt"},
        "rigid": lambda p: p.z > .765 and p.x > .15,
        "eats": {"from": 42, "to": 258, "every": 36, "tug": (5, 7, 13), "side": 7},
    },
    "boar": {
        "source": "Bull", "reach": (.10, .25, .10, .0), "length": 1.75, "middle": -.005,
        "body": {"hips": (-.24, .46), "spine": (-.02, .49), "chest": (.12, .50), "neck": (.24, .48), "neck2": (.29, .47), "head": (.33, .45), "tip": (.49, .36)},
        "tail": [(-.33, .51), (-.42, .46), (-.47, .36), (-.49, .22)], "tail_from": ["Tail2", "Tail4", "Tail6"],
        "front": [(.19, .38), (.215, .165), (.22, .06), (.27, .0)], "front_y": (.09, -.07),
        "hind": [(-.28, .42), (-.25, .27), (-.355, .18), (-.335, .06), (-.295, .0)], "hind_y": (.05, -.115),
        "hind_r": [(-.24, .42), (-.16, .27), (-.255, .17), (-.22, .06), (-.17, .0)],
        "clips": {"idle": "Idle", "walk": "Walk", "run": "Gallop", "graze": "Eating", "hurt": "Idle_HitReact1", "death": "Death", "attack_tusk": "Attack_Headbutt", "attack_charge": "Idle_Headlow"},
        "eats": {"from": 22, "to": 130, "every": 27, "tug": (7, 9, 17), "side": 5},
    },
}
BODY_FROM = {"hips": "Back", "spine": "Torso", "chest": "Torso2", "neck": "Neck1", "neck2": "Neck3", "head": "Head"}
LEGS = {
    "front": (["front_up", "front_low", "front_foot"], ["FrontUpperLeg", "FrontLowerLeg", "IKFrontLeg"], "FF", "chest"),
    "hind": (["hind_up", "hind_low", "hind_shank", "hind_foot"], ["BackLeg", "BackUpperLeg", "BackLowerLeg", "IKBackLeg"], "FFB", "hips"),
}
# The source looks to -Y with its left at +X. Ours looks to +Y, so that it looks to -Z in the game.
SOURCE_TURN = Matrix.Rotation(math.pi, 3, "Z")


def read_source(name, clips):
    """Place and turn of every bone in every frame of each clip, already looking our way."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "quaternius", name + ".gltf"))
    scene = bpy.context.scene
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    tracks = {}
    for ours, theirs in clips.items():
        action = bpy.data.actions.get(theirs) or next(a for a in bpy.data.actions if a.name.startswith(theirs + "_" + rig.name))
        rig.animation_data_create()
        for track in rig.animation_data.nla_tracks:
            track.mute = True
        rig.animation_data.action = action
        if hasattr(rig.animation_data, "action_slot") and action.slots:
            rig.animation_data.action_slot = action.slots[0]
        long = action.frame_range[1]
        count = max(2, round(long / scene.render.fps * FPS))
        frames = []
        for k in range(count + 1):
            at = long * k / count
            scene.frame_set(int(at), subframe=at - int(at))
            frames.append({b.name: (SOURCE_TURN @ (rig.matrix_world @ b.matrix).translation, SOURCE_TURN @ (rig.matrix_world @ b.matrix).to_3x3().normalized()) for b in rig.pose.bones})
        tracks[ours] = frames
    return tracks


def joints(spec):
    """Every joint of the target in metres: looking to +Y, left at -X, feet on the ground."""
    size = spec["length"]

    def at(p, y):
        return Vector((-(y - spec["middle"]), p[0], p[1])) * size
    found = {name: at(p, spec["middle"]) for name, p in spec["body"].items()}
    found["tail"] = [at(p, spec["middle"]) for p in spec["tail"]]
    for leg in LEGS:
        for i, side in enumerate("lr"):
            points = spec.get(leg + "_r", spec[leg]) if side == "r" else spec[leg]
            found[leg + "_" + side] = [at(p, spec[leg + "_y"][i]) for p in points]
    return found


def build_rig(spec, found):
    data = bpy.data.armatures.new("Rig")
    rig = bpy.data.objects.new("Rig", data)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")

    def bone(name, head, tail, parent, deforms=True):
        b = data.edit_bones.new(name)
        b.head, b.tail = head, tail
        b.parent = data.edit_bones[parent] if parent else None
        b.use_deform = deforms
    bone("root", Vector(), Vector((0, .3, 0)), None, False)
    order = ["hips", "spine", "chest", "neck", "neck2", "head", "tip"]
    for i, name in enumerate(order[:-1]):
        bone(name, found[name], found[order[i + 1]], order[i - 1] if i else "root")
    for i in range(3):
        bone("tail_%d" % i, found["tail"][i], found["tail"][i + 1], "tail_%d" % (i - 1) if i else "hips")
    for leg, (names, _, _, top) in LEGS.items():
        for side in "lr":
            points = found[leg + "_" + side]
            for i, name in enumerate(names):
                bone(name + "_" + side, points[i], points[i + 1], names[i - 1] + "_" + side if i else top)
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


def load_body(name, spec):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "tripo", name + "_v1.glb"))
    new = [o for o in bpy.data.objects if o not in before]
    body = next(o for o in new if o.type == "MESH" and not o.name.startswith("Icosphere"))
    place = body.matrix_world.copy()
    body.parent = None
    body.vertex_groups.clear()
    body.modifiers.clear()
    for o in new:
        if o != body:
            bpy.data.objects.remove(o)
    turn = Matrix.Scale(spec["length"], 4) @ Matrix.Rotation(math.pi / 2, 4, "Z") @ Matrix.Translation((0, -spec["middle"], 0))
    rigid = [v.index for v in body.data.vertices if spec.get("rigid") and spec["rigid"](place @ v.co)]
    body.data.transform(turn @ place)
    body.matrix_world = Matrix.Identity(4)
    marks = body.vertex_groups.new(name="rigid_mark")
    marks.add(rigid, 1.0, "ADD")
    bpy.context.view_layer.objects.active = body
    for o in bpy.context.selected_objects:
        o.select_set(False)
    body.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.00002)
    bpy.ops.object.mode_set(mode="OBJECT")
    body.name = "Body"
    return body


def skin(body, rig):
    """Heat from the bones. What it does not reach (loose tufts) takes the weights of the nearest place that has them."""
    for o in bpy.context.selected_objects:
        o.select_set(False)
    body.select_set(True)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    names = {g.index: g.name for g in body.vertex_groups}
    mark = body.vertex_groups["rigid_mark"].index
    bones = [b.name for b in rig.data.bones if b.use_deform]
    column = {n: i for i, n in enumerate(bones)}
    weights = np.zeros((len(body.data.vertices), len(bones)))
    rigid = np.zeros(len(weights), bool)
    for v in body.data.vertices:
        for g in v.groups:
            if g.group == mark:
                rigid[v.index] = True
            elif names[g.group] in column:
                weights[v.index, column[names[g.group]]] = g.weight
    places = np.array([v.co for v in body.data.vertices])
    total = weights.sum(1)
    bare = np.where(total < 0.01)[0]
    full = np.where(total >= 0.01)[0]
    print("SKIN", body.name, "vertices", len(weights), "without heat", len(bare))
    if len(full) == 0:
        raise RuntimeError("the heat reached nothing")
    for i in bare:
        weights[i] = weights[full[np.argmin(((places[full] - places[i]) ** 2).sum(1))]]
    weights[rigid] = 0.0
    weights[rigid, column["head"]] = 1.0
    # The four strongest, as the game reads them.
    small = np.argsort(weights, axis=1)[:, :-4]
    np.put_along_axis(weights, small, 0.0, axis=1)
    weights /= weights.sum(1, keepdims=True)
    body.vertex_groups.clear()
    for name in bones:
        group = body.vertex_groups.new(name=name)
        for i in np.where(weights[:, column[name]] > 0.002)[0]:
            group.add([int(i)], float(weights[i, column[name]]), "REPLACE")
    return places, weights, bones


def bend(top, foot, a, b, hint):
    """The middle joint of two bones that go from top to foot, on the side of hint. The foot comes nearer when it is too far."""
    way = foot - top
    far = way.length
    reach = (a + b) * 0.998
    if far > reach:
        way = way * (reach / far)
        far = reach
        foot = top + way
    far = max(far, abs(a - b) * 1.002, 1e-4)
    along = way.normalized()
    side = (hint - top) - along * (hint - top).dot(along)
    side = side.normalized() if side.length > 1e-5 else Vector((0, 1, 0))
    x = (a * a - b * b + far * far) / (2 * far)
    return top + along * x + side * math.sqrt(max(a * a - x * x, 0.0)), foot


def turn_to(rest_way, rest_basis, way, near):
    """The basis near (a turn from the rest), corrected so that the bone points exactly along way."""
    now = near @ rest_way
    return now.rotation_difference(way).to_matrix() @ near @ rest_basis


def solve(spec, found, rig, tracks):
    rest = {b.name: b.matrix_local.to_3x3() for b in rig.data.bones}
    stand = tracks["idle"][0]
    legs_long = found["hind_l"][0].z
    scale = legs_long / stand["BackLeg.L"][0].z
    poses = {}
    for clip, frames in tracks.items():
        done = []
        for frame in frames:
            pose = {}

            def delta(bone):
                return frame[bone][1] @ stand[bone][1].transposed()
            place = found["hips"] + (frame["Back"][0] - stand["Back"][0]) * scale
            order = ["hips", "spine", "chest", "neck", "neck2", "head"]
            for i, name in enumerate(order):
                turned = delta(BODY_FROM[name])
                pose[name] = (place.copy(), turned @ rest[name])
                place = place + turned @ ((found[order[i + 1]] if i < 5 else found["tip"]) - found[name])
            turned = delta("Back")
            place = pose["hips"][0] + turned @ (found["tail"][0] - found["hips"])
            for i, bone in enumerate(spec["tail_from"]):
                turned = delta(bone)
                pose["tail_%d" % i] = (place.copy(), turned @ rest["tail_%d" % i])
                place = place + turned @ (found["tail"][i + 1] - found["tail"][i])
            for leg, (names, sources, toe, top) in LEGS.items():
                even = (found[leg + "_l"][-2].y + found[leg + "_r"][-2].y) * 0.5
                for side in "lr":
                    S = "." + side.upper()
                    points = found[leg + "_" + side]
                    holder = delta(BODY_FROM[top])
                    start = pose[top][0] + holder @ (points[0] - found[top])
                    ankle = sources[-1] + S
                    goal = points[-2].copy()
                    goal.y = even
                    goal += (frame[ankle][0] - stand[ankle][0]) * scale
                    turns = [delta(s + S) for s in sources]
                    if leg == "hind":
                        # The shank keeps the turn of the source, and the two bones over it do the rest.
                        shank = turns[2] @ (points[3] - points[2])
                        hint = start + turns[0] @ (points[1] - points[0])
                        middle, hock = bend(start, goal - shank, (points[1] - points[0]).length, (points[2] - points[1]).length, hint)
                        goal = hock + shank
                        chain = [start, middle, hock, goal]
                    else:
                        hint = start + turns[0] @ (points[1] - points[0])
                        middle, goal = bend(start, goal, (points[1] - points[0]).length, (points[2] - points[1]).length, hint)
                        chain = [start, middle, goal]
                    for i, name in enumerate(names):
                        bone = name + "_" + side
                        if i < len(chain) - 1:
                            basis = turn_to(points[i + 1] - points[i], rest[bone], chain[i + 1] - chain[i], turns[i])
                        else:
                            basis = turns[i] @ rest[bone]
                        pose[bone] = (chain[i].copy(), basis)
            done.append(pose)
        poses[clip] = done
    return poses


def reach_down(spec, clip, frames, tracks, found):
    """Eating: our necks are shorter than the ones of the source, so the front goes down a little more with the head."""
    stand = tracks["idle"][0]["Head"][0].z
    drops = [max(stand - f["Head"][0].z, 0.0) for f in tracks[clip]]
    most = max(drops) or 1.0
    order = ["chest", "neck", "neck2", "head"]
    for pose, drop in zip(frames, drops):
        share = min(drop / most * 1.15, 1.0)
        for name, angle in zip(order, spec["reach"]):
            around = Matrix.Rotation(-angle * share, 3, "X")
            middle = pose[name][0].copy()
            for other in order[order.index(name):]:
                place, basis = pose[other]
                pose[other] = (middle + around @ (place - middle), around @ basis)


# How far down each part of the neck may point, in degrees, and where it starts to slow down. The source has long necks that fold back
# to reach the ground; ours would go into the chest.
NECK_FLOOR = {"neck": (-58, -30), "neck2": (-64, -36), "head": (-72, -44)}


def keep_the_neck_open(frames, found):
    """The neck goes down and ahead, and the head hangs from it with the muzzle to the ground, never back into the chest."""
    order = ["neck", "neck2", "head"]
    after = {"neck": "neck2", "neck2": "head", "head": "tip"}
    for pose in frames:
        place = pose["neck"][0].copy()
        for name in order:
            basis = pose[name][1]
            way = basis @ Vector((0, 1, 0))
            pitch = math.degrees(math.atan2(way.z, way.y))
            if pitch > 90:
                pitch -= 360
            floor, slow = NECK_FLOOR[name]
            kept = pitch if pitch >= slow else floor + (slow - floor) * math.exp((pitch - slow) / (slow - floor))
            basis = Matrix.Rotation(math.radians(kept - pitch), 3, "X") @ basis
            pose[name] = (place.copy(), basis)
            place = place + basis @ Vector((0, (found[after[name]] - found[name]).length, 0))


def swing_neck(pose, found, turns):
    """Turns each part of the neck by its own angles, up and to the side in degrees, and carries what hangs from it."""
    order = ["neck", "neck2", "head"]
    after = {"neck": "neck2", "neck2": "head", "head": "tip"}
    place = pose["neck"][0].copy()
    for name, (up, side) in zip(order, turns):
        basis = Matrix.Rotation(math.radians(side), 3, "Z") @ Matrix.Rotation(math.radians(up), 3, "X") @ pose[name][1]
        pose[name] = (place.copy(), basis)
        place = place + basis @ Vector((0, (found[after[name]] - found[name]).length, 0))


def nibble(name, spec, frames, found):
    """The source keeps the head still while it eats. Here it takes the grass, tears it with a tug and chews twice, bite after bite,
    each one a little to the other side. Prints the moments of the clip for the data of the game."""
    eats = spec["eats"]
    ease = lambda t: t * t * (3 - 2 * t)
    keys = [(0.0, 0.0), (0.20, -0.35), (0.28, -0.35), (0.42, 1.0), (0.52, 0.55), (0.62, 0.85), (0.72, 0.50), (0.82, 0.75), (1.0, 0.0)]
    count = (eats["to"] - eats["from"]) // eats["every"]
    for k in range(count * eats["every"] + 1):
        bite, share = divmod(k / eats["every"], 1.0)
        i = max(j for j in range(len(keys) - 1) if keys[j][0] <= share)
        (a, x), (b, y) = keys[i], keys[i + 1]
        up = x + (y - x) * ease((share - a) / (b - a))
        # To the side only between two bites, and back in the middle at both ends.
        here = 0.0 if bite >= count else (-1.0) ** bite * math.sin(math.pi * share)
        swing_neck(frames[eats["from"] + k], found, [(up * tug, here * eats["side"] * part) for tug, part in zip(eats["tug"], (0.4, 0.7, 1.0))])
    long = len(frames) - 1
    at = lambda share: ", ".join("%.3f" % ((eats["from"] + (n + share) * eats["every"]) / long) for n in range(count))
    print("BITES", name, "tears", at(0.34), "| chews", at(0.57), "|", at(0.77))


def lay_on_the_ground(rig, poses, places, weights, bones):
    """The body that falls is thicker than the one of the source: lifts it so that nothing goes under the ground."""
    rest = {b.name: np.array(b.matrix_local.inverted()) for b in rig.data.bones}
    # Antlers may go into the grass.
    soft = weights[:, bones.index("head")] < 0.9
    whole = np.hstack([places, np.ones((len(places), 1))])
    for pose in poses:
        low = np.zeros(len(places))
        for i, name in enumerate(bones):
            now = np.array(pose[name][1].to_4x4())
            now[:3, 3] = pose[name][0]
            low += weights[:, i] * (whole @ (now @ rest[name])[2])
        lift = -np.percentile(low[soft], 0.3)
        for name in pose:
            pose[name] = (pose[name][0] + Vector((0, 0, lift)), pose[name][1])


def write(rig, clip, poses):
    action = bpy.data.actions.new(clip)
    rig.animation_data_create()
    rig.animation_data.action = action
    before = {}
    for k, pose in enumerate(poses):
        for b in rig.pose.bones:
            if b.name not in pose:
                continue
            place, basis = pose[b.name]
            whole = Matrix.Translation(place) @ basis.to_4x4()
            up = b.parent
            if up and up.name in pose:
                over = Matrix.Translation(pose[up.name][0]) @ pose[up.name][1].to_4x4()
                here = (up.bone.matrix_local.inverted() @ b.bone.matrix_local).inverted() @ over.inverted() @ whole
            else:
                here = b.bone.matrix_local.inverted() @ whole
            turn = here.to_quaternion()
            if b.name in before and before[b.name].dot(turn) < 0:
                turn.negate()
            before[b.name] = turn.copy()
            b.rotation_mode = "QUATERNION"
            b.rotation_quaternion = turn
            b.location = here.translation
            b.keyframe_insert("rotation_quaternion", frame=k)
            if b.name == "hips":
                b.keyframe_insert("location", frame=k)
    action.use_fake_user = True
    return action


def measure(name, poses):
    """Speed of the feet on the ground in the loops, and the moment of each blow, for the data of the game."""
    for clip in ("walk", "run"):
        speeds = []
        for foot in ("front_foot_l", "front_foot_r", "hind_foot_l", "hind_foot_r"):
            path = [p[foot][0] for p in poses[clip]]
            low = min(p.z for p in path)
            back = [(a.y - b.y) * FPS for a, b in zip(path, path[1:]) if max(a.z, b.z) < low + 0.05 and a.y > b.y]
            speeds += back
        print("MEASURE %s %s feet %.2f m/s, %d frames" % (name, clip, float(np.percentile(speeds, 75)) if speeds else 0.0, len(poses[clip]) - 1))
    for clip in poses:
        if clip.startswith("attack"):
            ahead = [p["head"][0].y for p in poses[clip]]
            best = int(np.argmax(ahead))
            print("MEASURE %s %s most ahead at %.2f of %d frames, %.2f m" % (name, clip, best / (len(ahead) - 1), len(ahead) - 1, max(ahead) - ahead[0]))


def make(name):
    spec = ANIMALS[name]
    tracks = read_source(spec["source"], spec["clips"])
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS
    found = joints(spec)
    body = load_body(name, spec)
    rig = build_rig(spec, found)
    places, weights, bones = skin(body, rig)
    poses = solve(spec, found, rig, tracks)
    reach_down(spec, "graze", poses["graze"], tracks, found)
    for clip in ("graze", "attack_tusk"):
        if clip in poses:
            keep_the_neck_open(poses[clip], found)
    if "eats" in spec:
        nibble(name, spec, poses["graze"], found)
    lay_on_the_ground(rig, poses["death"], places, weights, bones)
    measure(name, poses)
    for clip, frames in poses.items():
        write(rig, clip, frames)
    rig.animation_data.action = None
    for b in rig.pose.bones:
        b.matrix_basis = Matrix.Identity(4)
    os.makedirs(os.path.join(HERE, "..", "build"), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "..", "build", name + ".blend"))
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", export_animation_mode="ACTIONS",
                              export_force_sampling=True, export_optimize_animation_size=False, export_image_format="AUTO", export_yup=True)
    print("MADE", name)


if __name__ == "__main__":
    asked = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for one in asked or ANIMALS:
        make(one)
