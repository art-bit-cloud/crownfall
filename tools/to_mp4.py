"""Turns a film of the game into mp4 with its sound. blender -b --factory-startup -P tools/to_mp4.py -- in.avi out.mp4 [frames.jpg folder every]"""
import sys, bpy
source, target = sys.argv[sys.argv.index("--") + 1:][:2]
scene = bpy.context.scene
scene.render.fps = 60
scene.render.resolution_x, scene.render.resolution_y = 1280, 720
scene.render.resolution_percentage = 100
scene.view_settings.view_transform = "Standard"
editor = scene.sequence_editor_create()
strips = editor.strips if hasattr(editor, "strips") else editor.sequences
film = strips.new_movie("film", source, 1, 1, fit_method="FIT")
strips.new_sound("sound", source, 2, 1)
scene.frame_start, scene.frame_end = 1, film.frame_final_duration
if hasattr(scene.render.image_settings, "media_type"):
    scene.render.image_settings.media_type = "VIDEO"
scene.render.image_settings.file_format = "FFMPEG"
f = scene.render.ffmpeg
f.format, f.codec, f.audio_codec = "MPEG4", "H264", "AAC"
f.constant_rate_factor, f.audio_bitrate = (sys.argv + ["MEDIUM"])[sys.argv.index("--") + 3] if len(sys.argv) > sys.argv.index("--") + 3 else "MEDIUM", 160
scene.render.filepath = target
scene.render.use_file_extension = False
bpy.ops.render.render(animation=True)
print("frames", scene.frame_end)
