"""Icons of the HUD: silver drawings with streaks, made from the models of the game.
blender -b --factory-startup --python art/hud_icons.py"""
import math
import os

import bpy
import mathutils
import numpy as np
from mathutils import Matrix, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "ui", "icons")
SIZE = 640


def scene(path, action=None, frame=0, painted=False):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, path))
    s = bpy.context.scene
    arm = next((o for o in bpy.data.objects if o.type == "ARMATURE"), None)
    if action:
        arm.animation_data.action = bpy.data.actions[action]
        arm.animation_data.action_slot = arm.animation_data.action.slots[0]
        s.frame_set(frame)
    silver = bpy.data.materials.new("Silver")
    silver.use_nodes = True
    shader = next(n for n in silver.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    shader.inputs["Base Color"].default_value = (0.42, 0.42, 0.44, 1)
    shader.inputs["Metallic"].default_value = 0.35
    shader.inputs["Roughness"].default_value = 0.42
    meshes = [o for o in bpy.data.objects if o.type == "MESH" and not o.name.startswith("Ico")]
    for ob in [] if painted else meshes:
        for slot in ob.material_slots:
            # the relief of the paint stays, the colors go
            slot.material = silver
    world = bpy.data.worlds.new("World")
    s.world = world
    world.use_nodes = True
    next(n for n in world.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (0.05, 0.05, 0.06, 1)
    for energy, turn in ((5.0, (40, 0, 40)), (2.2, (70, 0, 230)), (1.0, (80, 0, -60))):
        light = bpy.data.objects.new("Light", bpy.data.lights.new("Light", "SUN"))
        light.data.energy = energy
        light.rotation_euler = [math.radians(a) for a in turn]
        s.collection.objects.link(light)
    return meshes


def shot(meshes, way, up=(0, 0, 1), roll=0.0, zoom=1.12, shift=(0, 0)):
    s = bpy.context.scene
    graph = bpy.context.evaluated_depsgraph_get()
    points = np.concatenate([np.array([(ob.matrix_world @ v.co)[:] for v in ob.evaluated_get(graph).data.vertices]) for ob in meshes])
    way = Vector(way).normalized()
    side = way.cross(Vector(up)).normalized()
    axes = Matrix((side, side.cross(way), -way)).transposed() @ Matrix.Rotation(math.radians(roll), 3, "Z")
    seen = points @ np.array(axes)
    low, high = seen.min(0), seen.max(0)
    camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = max(high[0] - low[0], high[1] - low[1]) * zoom
    camera.data.clip_end = 1000
    middle = (low + high) / 2 + np.array((shift[0], shift[1], 0)) * camera.data.ortho_scale
    middle[2] = high[2] + 10
    camera.matrix_world = Matrix.Translation(axes @ Vector(middle)) @ axes.to_4x4()
    s.collection.objects.link(camera)
    s.camera = camera
    s.render.resolution_x = s.render.resolution_y = SIZE
    s.render.film_transparent = True
    s.view_settings.view_transform = "Standard"
    s.render.filepath = os.path.join(bpy.app.tempdir, "icon.png")
    bpy.ops.render.render(write_still=True)
    return read(s.render.filepath)


def read(path):
    image = bpy.data.images.load(path)
    p = np.empty(len(image.pixels), np.float32)
    image.pixels.foreach_get(p)
    return p.reshape(image.size[1], image.size[0], 4)[::-1].copy()


def over(below, above):
    a = above[:, :, 3:] + below[:, :, 3:] * (1 - above[:, :, 3:])
    color = (above[:, :, :3] * above[:, :, 3:] + below[:, :, :3] * below[:, :, 3:] * (1 - above[:, :, 3:])) / np.maximum(a, 1e-4)
    return np.concatenate((color, a), 2)


def strokes(paths, seed=3):
    """Brush strokes. paths: (points in shares of the picture, width in the middle, light, strands)."""
    dice = np.random.default_rng(seed)
    y, x = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32)
    light, cover = np.zeros((SIZE, SIZE), np.float32), np.zeros((SIZE, SIZE), np.float32)
    for points, width, bright, strands in paths:
        points = np.array(points, np.float32) * SIZE
        way = np.gradient(points, axis=0)
        across = np.stack((-way[:, 1], way[:, 0]), 1) / np.maximum(np.linalg.norm(way, axis=1), 1e-4)[:, None]
        for strand in range(strands):
            place = (dice.random() - 0.5) * width * SIZE
            first, last = dice.random() * 0.22, 1 - dice.random() * 0.22
            thick = (0.35 + dice.random()) * width * SIZE / strands * 2.2
            tone = bright * (0.55 + 0.6 * dice.random())
            t = np.linspace(first, last, 420)
            at = np.stack([np.interp(t, np.linspace(0, 1, len(points)), (points + across * place * np.sin(np.linspace(0.15, math.pi - 0.15, len(points)))[:, None])[:, i]) for i in range(2)], 1)
            for (u, v), k in zip(at, np.sin(np.linspace(0, math.pi, 420)) ** 0.7):
                r = max(thick * k, 0.6)
                x0, x1, y0, y1 = int(max(u - r - 2, 0)), int(min(u + r + 3, SIZE)), int(max(v - r - 2, 0)), int(min(v + r + 3, SIZE))
                if x0 >= x1 or y0 >= y1:
                    continue
                near = np.clip(r - np.hypot(x[y0:y1, x0:x1] - u, y[y0:y1, x0:x1] - v) + 0.5, 0, 1) * min(k * 1.4, 1)
                light[y0:y1, x0:x1] = light[y0:y1, x0:x1] * (1 - near) + tone * near
                cover[y0:y1, x0:x1] = np.maximum(cover[y0:y1, x0:x1], near)
    return np.stack((light, light, light * 1.03, cover), 2)


def arc(cx, cy, r, start, end, flat=1.0, tilt=0.0):
    a = np.radians(np.linspace(start, end, 40))
    x, y = np.cos(a) * r, np.sin(a) * r * flat
    c, s = math.cos(math.radians(tilt)), math.sin(math.radians(tilt))
    return np.stack((cx + x * c - y * s, cy + x * s + y * c), 1)


def save(name, p):
    p = np.clip(p, 0, 1)
    p = p.reshape(SIZE // 2, 2, SIZE // 2, 2, 4)
    a = p[..., 3:].mean((1, 3))
    p = np.concatenate(((p[..., :3] * p[..., 3:]).mean((1, 3)) / np.maximum(a, 1e-4), a), 2)
    image = bpy.data.images.new(name, SIZE // 2, SIZE // 2, alpha=True)
    image.pixels.foreach_set(p[::-1].astype(np.float32).ravel())
    image.filepath_raw = os.path.join(OUT, name + ".png")
    image.file_format = "PNG"
    image.save()
    print("ICON", name)


def tone(p, gain=1.15, gamma=0.9):
    grey = p[:, :, :3].mean(2, keepdims=True)
    p[:, :, :3] = np.clip(grey * gain, 0, 1) ** gamma * np.array((1.0, 1.0, 1.03))
    return p


# a runner to the right, with the wind behind
body = tone(shot(scene("assets/models/fighter.glb", "run_relax", 9), (-1, 0.35, -0.05), roll=-8, zoom=1.22, shift=(-0.09, 0.0)))
wind = strokes([([(0.02, 0.30), (0.25, 0.26), (0.52, 0.27)], 0.035, 0.75, 6), ([(0.0, 0.46), (0.22, 0.43), (0.50, 0.44)], 0.05, 0.6, 7),
                ([(0.04, 0.62), (0.24, 0.60), (0.46, 0.60)], 0.035, 0.7, 6), ([(0.0, 0.80), (0.20, 0.77), (0.40, 0.79)], 0.03, 0.55, 5)])
save("run", over(wind, body))

# Abalo: the fist on the cracked ground
fist = tone(shot(scene("assets/models/gauntlet.glb"), (-0.4, 1, -0.35), zoom=1.5, shift=(0, -0.10)))
cracks = strokes([([(0.5, 0.80), (0.5 + dx * 0.5, 0.80 + dy * 0.45), (0.5 + dx * 0.62, 0.80 + dy * 0.75), (0.5 + dx, 0.80 + dy)], 0.03, 0.8, 4)
                  for dx, dy in ((-0.46, -0.10), (-0.36, 0.12), (-0.10, 0.17), (0.20, 0.17), (0.40, 0.09), (0.46, -0.12))]
                 + [(arc(0.5, 0.74, 0.44, 195, 345, 0.42), 0.03, 0.55, 6)])
save("quake", over(cracks, fist))

# one coin, for the gold
save("coin", shot(scene("assets/models/coin.glb", painted=True), (0.25, 1, -0.2), zoom=1.08))

# Redemoinho: two blades around the same center
save("twirl", strokes([(arc(0.5, 0.5, 0.40, 150, 345, 0.62, -35), 0.12, 0.85, 26), (arc(0.5, 0.5, 0.40, -30, 165, 0.62, -35), 0.12, 0.7, 26),
                       (arc(0.5, 0.5, 0.22, 170, 330, 0.62, -35), 0.05, 0.6, 9), (arc(0.5, 0.5, 0.22, -10, 150, 0.62, -35), 0.05, 0.6, 9)], 8))

# Golpe Atordoante: the greatsword on the broken ground
RUIN = "assets/gear/ruin.glb"
broken = strokes([([(0.5, 0.78), (0.5 + dx * 0.5, 0.78 + dy * 0.45), (0.5 + dx * 0.62, 0.78 + dy * 0.75), (0.5 + dx, 0.78 + dy)], 0.03, 0.8, 4)
                  for dx, dy in ((-0.46, -0.10), (-0.36, 0.12), (-0.10, 0.19), (0.20, 0.19), (0.40, 0.09), (0.46, -0.12))]
                 + [(arc(0.5, 0.74, 0.44, 195, 345, 0.42), 0.03, 0.6, 6), (arc(0.5, 0.66, 0.30, 200, 340, 0.5), 0.02, 0.5, 4)])
save("stun", over(broken, tone(shot(scene(RUIN), (-1, 0.0, 0.0), up=(0, -1, 0), roll=16, zoom=1.30, shift=(0.0, -0.10)))))

# Empalar: the point ahead, with the air that it opens
pierced = strokes([([(0.10, 0.62), (0.45, 0.36), (0.92, 0.04)], 0.05, 0.6, 8), ([(0.30, 0.94), (0.60, 0.62), (0.96, 0.20)], 0.05, 0.6, 8)], 5)
save("impale", over(pierced, tone(shot(scene(RUIN), (-1, 0.0, 0.0), up=(0, 1, 0), roll=48, zoom=1.02))))

# Queda da Coroa: the crown that hits the ground
crown = tone(shot(scene("assets/models/map/lobby_crown.glb"), (0.25, 1, -0.30), zoom=1.30, shift=(0, -0.05)), 0.8, 1.25)
fall = strokes([([(0.5, 0.70), (0.5 + dx * 0.7, 0.70 + dy * 0.6), (0.5 + dx, 0.70 + dy)], 0.035, 0.8, 5)
                for dx, dy in ((-0.47, 0.02), (-0.40, 0.20), (-0.14, 0.27), (0.16, 0.27), (0.40, 0.20), (0.47, 0.02))]
               + [([(x, 0.02), (x, 0.16), (x, 0.34)], 0.02, 0.6, 3) for x in (0.18, 0.34, 0.5, 0.66, 0.82)], 9)
save("crown_fall", over(fall, crown))

# Algoz. Passo Ausente: the runner that is only wind behind
ALGOZ = "assets/models/algoz.glb"
gone = tone(shot(scene(ALGOZ, "run", 17), (-1, 0.35, -0.05), roll=-6, zoom=1.2, shift=(-0.12, 0.0)), 1.15, 0.9)
gone[:, :, 3] *= np.clip((np.arange(SIZE) / SIZE - 0.30) * 3.2, 0, 1)
save("absent", over(strokes([([(0.0, y), (0.24, y - 0.03), (0.58, y)], 0.05, 0.75, 8) for y in (0.22, 0.36, 0.50, 0.64, 0.78)], 11), gone))

# Portoes Abertos: a fist to each side
save("gates", over(strokes([(arc(0.5, 0.40, 0.44, 200, 340, 0.55), 0.05, 0.6, 8), ([(0.02, 0.20), (0.02, 0.34), (0.02, 0.5)], 0.03, 0.8, 4), ([(0.98, 0.20), (0.98, 0.34), (0.98, 0.5)], 0.03, 0.8, 4)], 12),
                   tone(shot(scene(ALGOZ, "skill_2", 10), (0.55, -1, -0.05), zoom=1.05), 1.15, 0.9)))

# Ida e Volta: two ways, one body in the middle
save("return", strokes([(arc(0.5, 0.42, 0.40, 185, 350, 0.55), 0.10, 0.9, 20), ([(0.76, 0.24), (0.90, 0.40), (0.97, 0.22)], 0.05, 0.9, 7),
                        (arc(0.5, 0.58, 0.40, 5, 170, 0.55), 0.10, 0.7, 20), ([(0.24, 0.76), (0.10, 0.60), (0.03, 0.78)], 0.05, 0.75, 7)], 13))

# Sentenca: one fist from above on the broken ground
save("sentence", over(strokes([([(0.5, 0.80), (0.5 + dx * 0.6, 0.80 + dy * 0.6), (0.5 + dx, 0.80 + dy)], 0.03, 0.8, 4) for dx, dy in ((-0.47, 0.0), (-0.38, 0.14), (-0.12, 0.18), (0.18, 0.18), (0.40, 0.13), (0.47, 0.0))]
                              + [([(x, 0.0), (x, 0.18), (x, 0.40)], 0.025, 0.7, 4) for x in (0.24, 0.40, 0.60, 0.76)], 14),
                      tone(shot(scene(ALGOZ, "skill_4", 24), (0.8, -1, -0.12), zoom=1.12, shift=(0, -0.04)), 1.15, 0.9)))

# Necromante. Cortejo: the dead that leave the ground
SKELETON = "assets/models/skeleton.glb"
risen = tone(shot(scene(SKELETON, "attack_1_0", 8), (0.45, -1, -0.08), zoom=0.92, shift=(0, 0.14)), 1.2, 0.9)
risen[:, :, 3] *= np.clip((0.88 - np.arange(SIZE) / SIZE) * 6.0, 0, 1)[:, None]
save("cortege", over(risen, strokes([(arc(0.5, 0.90, 0.45, 185, 355, 0.30), 0.05, 0.75, 9), ([(0.10, 0.94), (0.10, 0.70), (0.14, 0.44)], 0.03, 0.7, 4), ([(0.90, 0.94), (0.90, 0.70), (0.86, 0.44)], 0.03, 0.7, 4)], 15)))

# Espinhaco: the bones that tear the ground
spikes = scene("assets/models/great_spine.glb")
for i, spike in enumerate(sorted(spikes, key=lambda o: o.name)):
    spike.location = (0, 0, -9) if spike.name.startswith("Rib") else ((i - 2) * 1.45, 0, 0)
    spike.scale = [0.7 + 0.25 * i] * 3
spikes = [s for s in spikes if not s.name.startswith("Rib")]
bpy.context.view_layer.update()
save("great_spine", over(tone(shot(spikes, (0.35, -1, -0.12), zoom=1.10, shift=(0, -0.05)), 1.3, 0.85), strokes([([(0.02, 0.86), (0.35, 0.83), (0.98, 0.90)], 0.06, 0.8, 9)], 16)))

# O Rei Enterrado: the two hands over the head
king = tone(shot(scene("assets/models/buried_king.glb", "smite", 40), (0.12, -1, 0.10), zoom=0.80, shift=(0, 0.17)), 1.2, 0.9)
king[:, :, 3] *= np.clip((0.95 - np.arange(SIZE) / SIZE) * 6.0, 0, 1)[:, None]
save("buried_king", king)

# Ceifador. Rasga-Veu: the cut in the middle and the runner that already left it
REAPER = "assets/models/reaper.glb"
SCYTHE = "assets/gear/scythe.glb"
past = tone(shot(scene(REAPER, "run", 17), (-1, 0.35, -0.05), roll=-6, zoom=1.25, shift=(-0.14, 0.0)), 1.15, 0.9)
past[:, :, 3] *= np.clip((np.arange(SIZE) / SIZE - 0.34) * 3.4, 0, 1)
save("veil", over(strokes([([(0.02, 0.92), (0.46, 0.52), (0.98, 0.06)], 0.07, 0.95, 16), ([(0.0, 0.52), (0.26, 0.48), (0.5, 0.52)], 0.04, 0.6, 6), ([(0.0, 0.70), (0.2, 0.67), (0.36, 0.70)], 0.04, 0.6, 6)], 21), past))

# Gancho dos Mortos: the giant blade and the ground that it opens
save("hook", over(strokes([([(0.10, 0.86), (0.36, 0.93), (0.66, 0.86)], 0.05, 0.8, 8), ([(0.66, 0.70), (0.44, 0.78), (0.16, 0.70)], 0.04, 0.7, 6), ([(0.28, 0.62), (0.14, 0.70), (0.28, 0.80)], 0.04, 0.9, 5)], 22),
                  tone(shot(scene(SCYTHE), (-1, 0.0, 0.0), roll=-28, zoom=1.02), 1.0, 1.1)))

# Colheita: the souls come to the blade from every side
save("souls", over(strokes([([(x, y), (0.5 + (x - 0.5) * 0.55 + dx, 0.5 + (y - 0.5) * 0.55), (0.5, 0.46)], 0.07, 0.85, 12) for x, y, dx in ((0.04, 0.16, 0.10), (0.02, 0.62, 0.05), (0.26, 0.97, -0.10), (0.76, 0.96, -0.12), (0.98, 0.58, -0.05), (0.94, 0.12, 0.10))], 23),
                   tone(shot(scene(SCYTHE), (-1, 0.0, 0.0), roll=40, zoom=1.25), 1.0, 1.1)))

# Possessao: he rises out of the wound, with the blades around him
save("possession", over(strokes([(arc(0.5, 0.5, 0.44, a, a + 62, 0.95), 0.06, 0.9, 10) for a in range(0, 360, 72)], 24),
                        tone(shot(scene(REAPER, "skill_4", 66), (0.7, -1, -0.10), zoom=1.30), 1.15, 0.9)))

# Ninja. Danca das Laminas: three cuts that cross, and her blade in the middle of them
NINJA = "assets/models/ninja.glb"
save("dance", strokes([([(0.04, 0.30), (0.50, 0.44), (0.97, 0.72)], 0.09, 0.95, 18), ([(0.10, 0.90), (0.48, 0.52), (0.88, 0.05)], 0.09, 0.85, 18),
                       ([(0.40, 0.02), (0.52, 0.50), (0.56, 0.98)], 0.07, 0.7, 14)], 31))

# Veu da Noite: half of her is not there
unseen = tone(shot(scene(NINJA, "idle", 4), (0.6, -1, -0.05), zoom=1.05), 1.15, 0.9)
unseen[:, :, 3] *= np.clip(1.25 - (np.arange(SIZE) / SIZE) * 1.35, 0, 1)
save("night", over(strokes([([(0.02, y), (0.34, y - 0.05), (0.66, y + 0.03), (0.98, y - 0.02)], 0.06, 0.6, 8) for y in (0.70, 0.82, 0.94)], 32), unseen))

# Meia-Lua: the blade that comes back
save("half_moon", over(strokes([(arc(0.5, 0.5, 0.45, 150, 330, 0.9), 0.05, 0.7, 9), (arc(0.5, 0.5, 0.45, -20, 110, 0.9), 0.04, 0.5, 7)], 33),
                       tone(shot(scene("assets/gear/half_moon.glb"), (0.0, 0.0, -1.0), up=(0, 1, 0), roll=30, zoom=1.35), 1.0, 1.1)))

# Cortina da Noite: the ring of smoke with the blade nailed in the middle
save("smoke", strokes([(arc(0.5, 0.66, 0.44, a, a + 80, 0.45), 0.10, 0.75, 14) for a in range(0, 360, 60)]
                      + [([(0.5, 0.04), (0.5, 0.36), (0.5, 0.70)], 0.07, 1.0, 10), ([(0.38, 0.20), (0.5, 0.22), (0.62, 0.20)], 0.04, 0.9, 5)], 34))

# Lutador. Pedrada: the stone over the two hands
FIGHTER = "assets/models/fighter.glb"
# (the glb comes in at 24 frames a second)
def with_stone(meshes):
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    hands = [arm.matrix_world @ arm.pose.bones[n].tail for n in ("hand_r", "hand_l")]
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.52, location=(hands[0] + hands[1]) / 2 + mathutils.Vector((0, 0, 0.36)), rotation=(0.5, 0.3, 0.8))
    bpy.context.object.data.materials.append(bpy.data.materials["Silver"])
    return meshes


lifted = tone(shot(with_stone(scene(FIGHTER, "skill_2", 16)), (0.8, -1, 0.05), zoom=1.15, shift=(0, 0.16)), 1.2, 0.9)
lifted[:, :, 3] *= np.clip((0.96 - np.arange(SIZE) / SIZE) * 6.0, 0, 1)[:, None]
save("stone", over(strokes([(arc(0.42, 0.55, 0.48, 200, 330, 0.75), 0.05, 0.7, 9), ([(0.10, 0.94), (0.40, 0.90), (0.92, 0.95)], 0.04, 0.7, 6)], 41), lifted))

# Investida: the shoulder ahead of the wind
rush = tone(shot(scene(FIGHTER, "skill_3", 7), (-1, 0.35, -0.05), zoom=1.15, shift=(-0.10, 0.0)), 1.2, 0.9)
save("rush", over(strokes([([(0.0, y), (0.24, y - 0.02), (0.56, y)], 0.05, 0.75, 8) for y in (0.24, 0.40, 0.56, 0.72)], 42), rush))

# Grito de Guerra: the waves that leave the chest
cry = tone(shot(scene(FIGHTER, "skill_4", 10), (0.35, -1, 0.0), zoom=1.05), 1.2, 0.9)
save("war_cry", over(strokes([(arc(0.5, 0.42, r, a, a + 80, 0.9), 0.04, 0.8, 8) for r in (0.34, 0.46) for a in (140, -40)], 43), cry))

# Sineira. Badalada: the bell and the sound that leaves it to one side
BELL = "assets/gear/bellstaff.glb"


def bell_alone():
    meshes = scene(BELL)
    for ob in meshes:
        if ob.name != "Bell":
            ob.hide_render = True
    return [ob for ob in meshes if ob.name == "Bell"]


save("toll", over(strokes([(arc(0.30, 0.5, r, -52, 52), 0.045, tone_of, 8) for r, tone_of in ((0.34, 0.95), (0.47, 0.8), (0.60, 0.62))], 31),
                  tone(shot(bell_alone(), (1, -0.15, 0), up=(0, 1, 0), roll=-38, zoom=1.75, shift=(0.20, 0.0)), 1.15, 0.9)))

# Manto de Bronze: the bell over the body, and the ground that takes it
save("mantle", over(strokes([(arc(0.5, 0.80, 0.46, 175, 365, 0.24), 0.04, 0.8, 8), (arc(0.5, 0.82, 0.38, 5, 175, 0.24), 0.04, 0.7, 7), ([(0.08, 0.10), (0.08, 0.34), (0.08, 0.62)], 0.03, 0.7, 4), ([(0.92, 0.10), (0.92, 0.34), (0.92, 0.62)], 0.03, 0.7, 4)], 32),
                    tone(shot(bell_alone(), (1, -0.15, 0), up=(0, 1, 0), zoom=1.30), 1.15, 0.9)))

# Vigilia: the candles inside the circle
save("vigil", over(strokes([(arc(0.5, 0.74, 0.46, 0, 360, 0.36), 0.04, 0.85, 12)], 33), tone(shot(scene("assets/models/candles.glb"), (0.2, 1, -0.25), zoom=1.45, shift=(0, -0.02)), 1.3, 0.85)))

# Ultimo Toque: the great bell with the light behind
save("last_toll", over(strokes([([(0.5 + math.cos(a) * 0.30, 0.46 + math.sin(a) * 0.30), (0.5 + math.cos(a) * 0.40, 0.46 + math.sin(a) * 0.40), (0.5 + math.cos(a) * 0.50, 0.46 + math.sin(a) * 0.50)], 0.035, 0.85, 5) for a in np.radians(np.arange(0, 360, 30))], 34),
                       tone(shot(bell_alone(), (1, -0.15, 0), up=(0, 1, 0), roll=14, zoom=1.70), 1.2, 0.9)))
