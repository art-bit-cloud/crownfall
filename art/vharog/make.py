"""Makes Vharog: blender -b --factory-startup --python art/vharog/make.py -- noble king weapons [sheet=folder clips=walk,run]
Models go to assets/models/vharog and what the game needs to know about the clips to scenes/enemies/vharog/vharog_clips.gd."""
import json
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import body
import look
import moves

ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "assets", "models", "vharog")


def export(name, objects, animated):
    bpy.ops.object.select_all(action="DESELECT")
    for ob in objects:
        ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", export_yup=True, use_selection=True, export_animations=animated, export_animation_mode="ACTIONS",
                              export_force_sampling=True, export_optimize_animation_size=True, export_skins=animated, export_image_format="JPEG", export_jpeg_quality=90, export_def_bones=False)


def sheet(folder, name, mover, wanted, size):
    """Pictures of the clips, some moments from two sides."""
    os.makedirs(folder, exist_ok=True)
    look.stage((300, 300))
    for clip in wanted or list(mover.clips):
        if clip not in mover.clips:
            continue
        ticks = mover.clips[clip]["ticks"]
        action = bpy.data.actions[clip]
        mover.arm.animation_data.action = action
        mover.arm.animation_data.action_slot = action.slots[0]
        for side, azimuth in (("a", 90), ("b", 25)):
            for i in range(8):
                bpy.context.scene.frame_set(round(ticks * i / (8 if mover.clips[clip]["loop"] else 7)))
                look.shot(os.path.join(folder, "%s_%s_%s%d.png" % (name, clip, side, i)), azimuth, float(size), (0, .3, 1.5), 6)


def main():
    words = sys.argv[sys.argv.index("--") + 1:]
    options = dict(w.split("=") for w in words if "=" in w)
    os.makedirs(OUT, exist_ok=True)
    known = os.path.join(HERE, "clips.json")
    clips = json.load(open(known)) if os.path.exists(known) else {}
    for name, weapon in (("noble", "lance"), ("king", "mace")):
        if name not in words:
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.scene.render.fps = 60
        arm, parts, light = body.build(name)
        light.filepath_raw = os.path.join(OUT, name + "_lights.png")
        light.file_format = "PNG"
        light.save()
        script = __import__(name)
        mover = moves.Body(arm, {"noble": body.NOBLE, "king": body.KING}[name], script.PLAIN)
        script.clips(mover)
        clips[name] = mover.clips
        for bone in arm.pose.bones:
            bone.rotation_quaternion, bone.location, bone.scale = (1, 0, 0, 0), (0, 0, 0), (1, 1, 1)
        if "sheet" in options:
            thing = body.weapon(weapon)
            follow = thing.constraints.new("CHILD_OF")
            follow.target, follow.subtarget = arm, "prop"
            # the bones look up, the weapon looks ahead
            from mathutils import Matrix
            follow.inverse_matrix = arm.data.bones["prop"].matrix_local.to_3x3().to_4x4().inverted()
            sheet(options["sheet"], name, mover, options.get("clips", "").split(",") if options.get("clips") else None, options.get("size", 3.9))
        else:
            export(name, [arm] + parts, True)
    if "weapons" in words:
        for weapon in ("lance", "mace"):
            bpy.ops.wm.read_factory_settings(use_empty=True)
            thing = body.weapon(weapon)
            if weapon == "mace":
                import chain
                chain.loosen(thing)
            export(weapon, [thing], False)
    json.dump(clips, open(known, "w"), indent=1)
    made = os.path.join(ROOT, "scenes", "enemies", "vharog")
    os.makedirs(made, exist_ok=True)
    with open(os.path.join(made, "vharog_clips.gd"), "w", newline="\n") as f:
        f.write("class_name VharogClips\nextends RefCounted\n## Written by art/vharog/make.py. When each sole stands and lands, in ticks, and the speed that each loop was made for.\n\nconst ALL: Dictionary[StringName, Dictionary] = {\n")
        for form, mine in clips.items():
            f.write("\t&\"%s\": {\n" % form)
            for clip, data in mine.items():
                f.write("\t\t&\"%s\": %s,\n" % (clip, json.dumps(data)))
            f.write("\t},\n")
        f.write("}\n")
    print("VHAROG DONE")


main()
