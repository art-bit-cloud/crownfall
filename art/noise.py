"""Grey noise that repeats without a seam, for the shaders of the blows: assets/textures/vfx/noise.png.
Use: blender -b --factory-startup --python art/noise.py"""
import os
import bpy
import numpy as np

SIZE = 256
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "textures", "vfx", "noise.png")
grid = np.random.default_rng(7).normal(size=(SIZE, SIZE))
fx, fy = np.meshgrid(np.fft.fftfreq(SIZE) * SIZE, np.fft.fftfreq(SIZE) * SIZE)
f = np.hypot(fx, fy)
cloud = np.fft.ifft2(np.fft.fft2(grid) * (f > 2.5) / np.maximum(f, 1) ** 1.35).real
# even spread of greys: a threshold of 0.7 always lets 30% through
grey = cloud.ravel().argsort().argsort().reshape(SIZE, SIZE) / (SIZE * SIZE - 1)
pixels = np.ones((SIZE, SIZE, 4), np.float32)
pixels[..., :3] = grey[..., None]
image = bpy.data.images.new("noise", SIZE, SIZE)
image.colorspace_settings.name = "Non-Color"
image.pixels.foreach_set(pixels.ravel())
image.filepath_raw, image.file_format = OUT, "PNG"
image.save()
