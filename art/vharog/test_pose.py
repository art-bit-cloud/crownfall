import math, os, sys
import bpy
from mathutils import Euler, Quaternion
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import body, look
out = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)
rot = lambda x, y, z: Euler([math.radians(a) for a in (x, y, z)]).to_matrix()
FIST = {"f%d%s_r" % (f, k): (0, a, 0) for f in (1, 2, 3) for k, a in (("a", 65), ("b", 80))}
T = {"up": {"clav_r": (0, 0, 0), "arm_r": (150, 0, 0), "fore_r": (30, 0, 0), "arm_l": (0, 70, 0), "fore_l": (60, 0, 0), **FIST},
 "front": {"arm_r": (80, 0, 0), "arm_l": (40, 0, 0), "fore_l": (60, 0, 0), "jaw": (-28, 0, 0), **FIST}}
for name in ("noble", "king"):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    arm, parts, light = body.build(name)
    look.stage((700, 700))
    for pose, turns in T.items():
        for b in arm.pose.bones:
            R = b.bone.matrix_local.to_3x3()
            b.rotation_quaternion = (R.inverted() @ rot(*turns.get(b.name, (0, 0, 0))) @ R).to_quaternion()
        for az in (20, 70):
            look.shot(os.path.join(out, "u_%s_%s_%d.png" % (name, pose, az)), az, 2.6, (0, 0, 2.0))
        bpy.context.view_layer.update()
        at = arm.pose.bones["grip_r"].head
        look.shot(os.path.join(out, "u_%s_%s_hand.png" % (name, pose)), 90 if pose == "front" else 0, .8, at)
