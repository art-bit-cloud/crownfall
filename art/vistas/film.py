"""Joins parts of films of the game into one mp4 with sound. blender -b --factory-startup -P art/vistas/film.py -- out.mp4 in.avi first last [in.avi first last ...]"""
import sys, bpy
words = sys.argv[sys.argv.index("--") + 1:]
scene = bpy.context.scene
scene.render.fps = 60
scene.render.resolution_x, scene.render.resolution_y, scene.render.resolution_percentage = 1280, 720, 100
scene.view_settings.view_transform = "Standard"
editor = scene.sequence_editor_create()
strips = editor.strips if hasattr(editor, "strips") else editor.sequences
at = 1
for i in range(1, len(words), 3):
    source, first, last = words[i], int(words[i + 1]), int(words[i + 2])
    parts = [strips.new_movie("film", source, 1, at - first, fit_method="FIT"), strips.new_sound("sound", source, 2, at - first)]
    last = min(last, int(parts[0].frame_duration))
    for part in parts:
        part.frame_offset_start = first
        part.frame_offset_end = part.frame_duration - last
        # one after the other, never on the same line
        part.channel += i // 3 % 2 * 2
    at += last - first
scene.frame_start, scene.frame_end = 1, at - 1
if hasattr(scene.render.image_settings, "media_type"):
    scene.render.image_settings.media_type = "VIDEO"
scene.render.image_settings.file_format = "FFMPEG"
f = scene.render.ffmpeg
f.format, f.codec, f.audio_codec = "MPEG4", "H264", "AAC"
f.constant_rate_factor, f.audio_bitrate = "NONE", 160
f.video_bitrate, f.maxrate, f.buffersize = 2300, 4000, 4000
scene.render.filepath = words[0]
scene.render.use_file_extension = False
bpy.ops.render.render(animation=True)
print("frames", scene.frame_end)
