"""Two pieces of the same film side by side, each with its title: how it was and how it is. Also saves some pictures of the whole.
blender -b --factory-startup -P tools/before_after.py -- in.avi out.mp4 <first frame of before> <first frame of after> <frames> [zoom] [stills] [pictures in a second]
With 20 pictures in a second it is three times slower.
in.avi can be "before.avi|after.avi", when each one is a film of its own."""
import os, sys
import bpy

source, target, first, second, length = sys.argv[sys.argv.index("--") + 1:][:5]
more = sys.argv[sys.argv.index("--") + 6:]
zoom, stills = float(more[0]) if more else 1.0, int(more[1]) if len(more) > 1 else 0
first, second, length = int(first), int(second), int(length)
scene = bpy.context.scene
render = scene.render
render.fps = int(more[2]) if len(more) > 2 else 60
render.resolution_x, render.resolution_y, render.resolution_percentage = 1280, 720, 100
scene.view_settings.view_transform = "Standard"
editor = scene.sequence_editor_create()
strips = editor.strips if hasattr(editor, "strips") else editor.sequences
for i, (start, title) in enumerate(((first, "ANTES"), (second, "DEPOIS"))):
    film = strips.new_movie("film%d" % i, source.split("|")[i % len(source.split("|"))], 1 + i * 3, 1 - start, fit_method="FIT")
    film.frame_offset_start = start
    film.frame_offset_end = max(film.frame_duration - start - length, 0)
    size = film.elements[0].orig_width, film.elements[0].orig_height
    # each half shows the middle of its film
    scale = 720 / size[1] * zoom
    film.transform.scale_x = film.transform.scale_y = scale
    wide = size[0] * scale
    film.crop.min_x = film.crop.max_x = int(max(wide - 636, 0) / 2 / scale)
    film.transform.offset_x = -322 if i == 0 else 322
    film.blend_type = "ALPHA_OVER"
    try:
        text = strips.new_effect("title%d" % i, "TEXT", 2 + i * 3, 1, length=length)
    except TypeError:
        text = strips.new_effect("title%d" % i, "TEXT", 2 + i * 3, 1, frame_end=1 + length)
    text.text, text.font_size, text.color = title, 34, (0.86, 0.78, 0.6, 1.0)
    text.location = (0.25 if i == 0 else 0.75, 0.94)
    text.use_shadow = True
    text.blend_type = "ALPHA_OVER"
scene.frame_start, scene.frame_end = 1, length
image = render.image_settings
for k in range(stills):
    if hasattr(image, "media_type"):
        image.media_type = "IMAGE"
    image.file_format = "JPEG"
    scene.frame_set(1 + round((k + 0.5) * length / stills))
    render.filepath = os.path.splitext(target)[0] + "_%d.jpg" % k
    bpy.ops.render.render(write_still=True)
if hasattr(image, "media_type"):
    image.media_type = "VIDEO"
image.file_format = "FFMPEG"
render.ffmpeg.format, render.ffmpeg.codec = "MPEG4", "H264"
render.ffmpeg.constant_rate_factor = "MEDIUM"
render.filepath, render.use_file_extension = target, False
bpy.ops.render.render(animation=True)
print("SIDE", target, length, "frames")
