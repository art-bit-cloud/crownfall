"""Takes the drinking of the Tripo library (art/tripo/potion_moves.glb) as turns of the left arm and of the head, that the game lays over any
clip of any body with our bones (scenes/components/drink_pose.gd). Writes data/drink_take.tres.
Usage: blender --background --factory-startup --python art/drink.py"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import bpy  # noqa: E402

import library  # noqa: E402

bpy.context.scene.render.fps = 60

STEP = 2
take = next(iter(library.read("potion", 1.8).values()))
rows = []


def godot(q):
    return [round(v, 4) for v in (q.x, q.z, -q.y, q.w)]


leaned = [take.turns["hips"][f].inverted() @ take.turns["spine"][f] for f in range(take.frames + 1)]
for f in range(0, take.frames + 1, STEP):
    chest = take.turns["spine"][f].inverted()
    for q in (chest @ take.turns["arm_l"][f], chest @ take.turns["fore_l"][f], chest @ take.turns["head"][f], leaned[f] @ leaned[0].inverted()):
        rows += godot(q)
rest = take.rest
ways = []
for a, b in (("shoulder_l", "elbow_l"), ("elbow_l", "hand_l")):
    d = (rest[b] - rest[a]).normalized()
    ways.append("Vector3(%.4f, %.4f, %.4f)" % (d.x, d.z, -d.y))
with open(os.path.join(os.path.dirname(HERE), "data", "drink_take.tres"), "w", encoding="utf8", newline="\n") as out:
    out.write('[gd_resource type="Resource" script_class="DrinkTake" format=3]\n\n[ext_resource type="Script" path="res://scripts/drink_take.gd" id="1"]\n\n'
              '[resource]\nscript = ExtResource("1")\nstep = %d\narm_way = %s\nfore_way = %s\nturns = PackedFloat32Array(%s)\n' % (STEP, ways[0], ways[1], ", ".join(str(v) for v in rows)))
print("ROWS", len(rows) // 16, ways)
