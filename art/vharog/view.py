"""One clip from close: blender -b --python view.py -- king spew out.png 95 azimuth,azimuth... size"""
import os, sys
import bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import body, look, moves
form, clip, out, frame, sides, size = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
arm, parts, light = body.build(form)
script = __import__(form)
mover = moves.Body(arm, {"noble": body.NOBLE, "king": body.KING}[form], script.PLAIN)
whole = mover.make
mover.make = lambda name, *a, **k: whole(name, *a, **k) if name == clip else None
script.clips(mover)
look.stage((600, 600))
for f in frame.split(","):
    bpy.context.scene.frame_set(int(f))
    for s in sides.split(","):
        look.shot(out % (int(f), int(s)), float(s), float(size), (0, .1, 1.2), 8)
