"""Turns a film of --write-movie into an mp4 with sound, or takes pictures of it.
Usage: blender -b --factory-startup --python tools/film_to_mp4.py -- in.avi out.mp4 [first last]   |   -- in.avi folder pictures <frame> <frame> ..."""
import os
import sys

import bpy

args = sys.argv[sys.argv.index("--") + 1:]
source, out = os.path.abspath(args[0]), os.path.abspath(args[1])
scene = bpy.context.scene
scene.sequence_editor_create()
strips = scene.sequence_editor.strips
film = strips.new_movie("film", source, 1, 1)
long = film.frame_duration
scene.render.resolution_x, scene.render.resolution_y = film.elements[0].orig_width, film.elements[0].orig_height
scene.render.resolution_percentage = 100
scene.render.fps = 60
scene.view_settings.view_transform = "Standard"
scene.frame_start, scene.frame_end = 1, long
if len(args) > 2 and args[2] == "pictures":
    scene.render.image_settings.file_format = "JPEG"
    for i, frame in enumerate(args[3:]):
        scene.frame_set(min(int(frame), long))
        scene.render.filepath = os.path.join(out, "p_%d.jpg" % i)
        bpy.ops.render.render(write_still=True)
else:
    if len(args) > 3:
        scene.frame_start, scene.frame_end = int(args[2]), min(int(args[3]), long)
    strips.new_sound("sound", source, 2, 1)
    settings = scene.render.image_settings
    if hasattr(settings, "media_type"):
        settings.media_type = "VIDEO"
    settings.file_format = "FFMPEG"
    ff = scene.render.ffmpeg
    ff.format, ff.codec, ff.constant_rate_factor, ff.ffmpeg_preset = "MPEG4", "H264", "HIGH", "GOOD"
    ff.audio_codec, ff.audio_bitrate, ff.audio_channels = "AAC", 256, "STEREO"
    scene.render.ffmpeg.audio_mixrate = 48000
    scene.render.filepath = out
    bpy.ops.render.render(animation=True)
print("FILM_DONE", long)
