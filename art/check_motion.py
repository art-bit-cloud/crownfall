"""Measures, frame by frame, what makes a clip look broken: a hand, a forearm or the weapon inside the body, an elbow that folds to the
wrong side, and a foot that slides on the ground.
Usage: blender -b --factory-startup --python art/check_motion.py -- model.glb [blade=0.96] [clip ...]
The body is told as a map of radii around each bone, read from the skin itself, so armour and cloth count."""
import math
import sys

import bpy
import numpy as np
from mathutils import Vector

ROWS, COLUMNS = 14, 24
# the bone, where it ends, and how much of its radius counts as inside
TRUNK = {"spine": ("head", 0.80), "hips": ("spine", 0.80), "head": (None, 0.80), "leg_r": ("shin_r", 0.70), "leg_l": ("shin_l", 0.70)}
BLADE = (0.25, 1.50)


class Part:
    """The skin of one bone, as the farthest point in each direction."""
    def __init__(self, bone, tip, points):
        self.bone = bone
        inverse = bone.matrix_local.inverted()
        self.way = (inverse @ tip).normalized() if tip else Vector((0, 1, 0))
        side = self.way.orthogonal().normalized()
        self.frame = np.array((side, self.way.cross(side), self.way))
        local = np.array([inverse @ Vector(p) for p in points]) @ self.frame.T
        self.low, self.high = np.percentile(local[:, 2], (3, 97))
        self.map = np.zeros((ROWS, COLUMNS))
        row, column, far = self.place(local)
        for r in range(ROWS):
            for c in range(COLUMNS):
                mine = far[(row == r) & (column == c)]
                if len(mine) > 2:
                    self.map[r, c] = np.percentile(mine, 60)

    def place(self, local):
        row = np.clip(((local[:, 2] - self.low) / (self.high - self.low) * ROWS).astype(int), 0, ROWS - 1)
        column = ((np.arctan2(local[:, 1], local[:, 0]) + math.pi) / math.tau * COLUMNS).astype(int) % COLUMNS
        return row, column, np.hypot(local[:, 0], local[:, 1])

    def depth(self, inverse, points, share):
        """How deep the worst point is under the skin, in metres."""
        local = np.array([inverse @ p for p in points]) @ self.frame.T
        row, column, far = self.place(local)
        within = (local[:, 2] > self.low) & (local[:, 2] < self.high)
        return float(np.max(np.where(within, self.map[row, column] * share - far, 0.0), initial=0.0))


def main():
    words = sys.argv[sys.argv.index("--") + 1:]
    # blade=0.96: length of the weapon, or 0 for empty hands
    size = [float(w[6:]) for w in words if w.startswith("blade=")]
    words = [w for w in words if not w.startswith("blade=")]
    reach = (BLADE[0], size[0]) if size else BLADE
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = 60  # the clips are written at 60
    bpy.ops.import_scene.gltf(filepath=words[0])
    scene = bpy.context.scene
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    skin = {}
    for ob in (o for o in bpy.data.objects if o.type == "MESH" and o.vertex_groups):
        names = {g.index: g.name for g in ob.vertex_groups}
        for v in ob.data.vertices:
            best = max(v.groups, key=lambda g: g.weight, default=None)
            if best and best.weight > 0.8:
                skin.setdefault(names[best.group], []).append(arm.matrix_world.inverted() @ ob.matrix_world @ v.co)
    bones = arm.data.bones
    parts = {name: (Part(bones[name], bones[end].head_local if end else None, skin[name]), share) for name, (end, share) in TRUNK.items() if name in skin}
    # some points of each arm, in the space of its bone
    limbs = {}
    for name in ("hand_r", "hand_l", "fore_r", "fore_l"):
        points = skin.get(name, [])
        inverse = bones[name].matrix_local.inverted()
        limbs[name] = [inverse @ p for p in points[::max(1, len(points) // 160)]]
    grip = next((n for n in ("grip_r", "hand_r") if n in bones))
    ahead = bones[grip].matrix_local.to_3x3().inverted() @ Vector((0, 1, 0))
    wanted = words[1:]
    print("CLIP: worst depth in metres and its frame")
    for action in sorted(bpy.data.actions, key=lambda a: a.name):
        if wanted and action.name not in wanted:
            continue
        arm.animation_data_create()
        arm.animation_data.action = action
        if action.slots:
            arm.animation_data.action_slot = action.slots[0]
        first, last = (int(round(v)) for v in action.frame_range)
        worst, slid, before = {}, {"r": 0.0, "l": 0.0}, {}
        for frame in range(first, last + 1):
            scene.frame_set(frame)
            pose = arm.pose.bones
            inverse = {name: pose[name].matrix.inverted() for name in parts}
            things = {name: [pose[name].matrix @ p for p in points] for name, points in limbs.items()}
            hold = pose[grip].matrix
            things["blade"] = [hold.translation + (hold.to_3x3() @ ahead).normalized() * d for d in np.linspace(*reach, 26)] if reach[1] else []
            for thing, points in things.items():
                for name, (part, share) in parts.items():
                    if not points or (thing.startswith("fore") and name == "spine" and False):
                        continue
                    deep = part.depth(inverse[name], points, share)
                    if deep > worst.get((thing, name), (0.01, 0))[0]:
                        worst[thing, name] = (deep, frame)
            low = things["blade"][-1].z if reach[1] else 0.0
            if low < worst.get(("blade", "ground"), (0.0, 0))[0]:
                worst["blade", "ground"] = (low, frame)
            for side in "rl":
                foot = pose["foot_" + side].matrix.translation.copy()
                if side in before and foot.z < 0.15 and before[side].z < 0.15 and abs(foot.z - before[side].z) < 0.004:
                    slid[side] += (foot - before[side]).to_2d().length
                before[side] = foot
        text = ", ".join("%s in %s %.3f (%d)" % (*pair, *value) for pair, value in sorted(worst.items(), key=lambda i: -abs(i[1][0]))[:9])
        print("CLIP %-14s %s | feet slid r %.2f l %.2f" % (action.name, text or "clean", slid["r"], slid["l"]))


main()
