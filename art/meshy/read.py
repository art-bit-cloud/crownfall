"""The movements of Meshy (the skeleton of Mixamo) for art/library.py, and a table of what each one does.
blender -b --factory-startup --python art/meshy/read.py            prints the table"""
import math, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import library

M = "mixamorig:"
# the height of the Guerreiro as he was sent, in metres
HEIGHT = 1.916


def names():
    same = {"hips": M + "Hips", "spine": M + "Spine2", "head": M + "Head"}
    places = {"hips": M + "Hips"}
    for s, side in (("r", "Right"), ("l", "Left")):
        same.update({"arm_" + s: M + side + "Arm", "fore_" + s: M + side + "ForeArm", "hand_" + s: M + side + "Hand", "foot_" + s: M + side + "Foot"})
        places.update({"foot_" + s: M + side + "Foot", "toe_" + s: M + side + "ToeBase", "knee_" + s: M + side + "Leg", "hip_" + s: M + side + "UpLeg",
                       "elbow_" + s: M + side + "ForeArm", "hand_" + s: M + side + "Hand", "shoulder_" + s: M + side + "Arm"})
    return same, places


def take(number):
    """One movement, without changing what library.read() expects from the ones of Tripo."""
    before = library.SOURCES, library.SAME, library.PLACES
    library.SOURCES = HERE
    library.SAME, library.PLACES = names()
    try:
        return next(iter(library.read("hero_%d" % number, HEIGHT).values()))
    finally:
        library.SOURCES, library.SAME, library.PLACES = before


def table():
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = 60
    for number in (6, 10, 20, 528, 178, 416, 189):
        t = take(number)
        hips, turns = t.places["hips"], t.turns["hips"]
        yaw = lambda q: math.degrees(math.atan2(-(q.to_matrix().col[1]).x, (q.to_matrix().col[1]).y))
        n = t.frames
        print("T %d: %d frames, travel x %.2f y %.2f, %.2f m/s, hips %.2f..%.2f (rest %.2f)" % (number, n, hips[-1].x - hips[0].x, hips[-1].y - hips[0].y,
              (hips[-1] - hips[0]).length / n * 60, min(p.z for p in hips), max(p.z for p in hips), t.rest["hips"].z))
        for f in range(0, n + 1, max(n // 12, 1)):
            print("T   %3d hips (%.2f %.2f %.2f) yaw %4.0f chest %4.0f  r (%.2f %.2f %.2f) l (%.2f %.2f %.2f)" % (f, *hips[f], yaw(turns[f]), yaw(t.turns["spine"][f]),
                  *(t.places["foot_r"][f] - hips[f].to_2d().to_3d()), *(t.places["foot_l"][f] - hips[f].to_2d().to_3d())))


if __name__ == "__main__":
    table()
