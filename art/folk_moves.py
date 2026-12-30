"""What the two of the lobby do, and what they hold. Used by art/folk.py, which gives the bones and the poses.
smith: work (three blows and a look at the piece), greet. trader: wares (he studies a coin), greet."""
import math
import os

import bmesh
import bpy
from mathutils import Matrix, Quaternion, Vector as V

# Metres, on the ground of the smith: the middle of the anvil, its face, and the piece on it. scenes/areas/lobby_folk.gd puts the anvil there.
ANVIL = V((0.0, -0.80, 0.62))
PIECE = ANVIL + V((0.03, 0.0, 0.018))
BLOWS = (1.0, 2.5, 4.0)
WORK = 7.0


def sheet(name, colour, metal, rough, glow=0.0):
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    node = next(n for n in made.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    node.inputs["Base Color"].default_value = (*colour, 1)
    node.inputs["Metallic"].default_value = metal
    node.inputs["Roughness"].default_value = rough
    if glow:
        node.inputs["Emission Color"].default_value = (*colour, 1)
        node.inputs["Emission Strength"].default_value = glow
    return made


class Maker:
    """Bars and blocks with worn edges, in one object."""
    def __init__(self, name):
        self.name, self.parts = name, []

    def block(self, at, size, turned, paint, worn=0.008):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=size, verts=bm.verts)
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=worn, segments=2, affect="EDGES")
        bmesh.ops.transform(bm, matrix=Matrix.Translation(at) @ turned.to_matrix().to_4x4(), verts=bm.verts)
        self.parts.append((bm, paint))

    def rod(self, points, widths, paint, sides=10):
        bm = bmesh.new()
        rings = []
        for i, p in enumerate(points):
            way = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
            turned = way.to_track_quat("Z", "Y")
            rings.append([bm.verts.new(p + turned @ V((math.cos(math.tau * k / sides) * widths[i], math.sin(math.tau * k / sides) * widths[i], 0))) for k in range(sides)])
        for a, b in zip(rings, rings[1:]):
            for k in range(sides):
                bm.faces.new((a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]))
        bm.faces.new(rings[0][::-1])
        bm.faces.new(rings[-1])
        self.parts.append((bm, paint))

    def done(self, bone):
        whole = bmesh.new()
        mesh = bpy.data.meshes.new(self.name)
        for i, (bm, paint) in enumerate(self.parts):
            if paint.name not in mesh.materials:
                mesh.materials.append(paint)
            for f in bm.faces:
                f.material_index = mesh.materials.find(paint.name)
                f.smooth = True
            piece = bpy.data.meshes.new("piece")
            bm.to_mesh(piece)
            whole.from_mesh(piece)
            bpy.data.meshes.remove(piece)
        bmesh.ops.recalc_face_normals(whole, faces=whole.faces)
        whole.to_mesh(mesh)
        made = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(made)
        bpy.context.view_layer.objects.active = made
        made.modifiers.new("Edges", "EDGE_SPLIT").split_angle = math.radians(40)
        bpy.ops.object.select_all(action="DESELECT")
        made.select_set(True)
        bpy.ops.object.modifier_apply(modifier="Edges")
        made["bone"] = bone
        return made


def smith(g):
    AT, turn, Line, build, wave, tail = (g[k] for k in ("AT", "turn", "Line", "build", "wave", "tail"))
    steel, wood = sheet("Iron", (0.10, 0.095, 0.09), 0.85, 0.46), sheet("Handle", (0.17, 0.085, 0.038), 0.0, 0.68)
    hide, hot = sheet("Hide", (0.055, 0.028, 0.018), 0.0, 0.8), sheet("glow", (1.0, 0.24, 0.03), 0.0, 0.5, 5.0)
    # At rest the fist goes around a bar that lies along X, with the thumb to the middle of the body.
    grip = {"r": AT["curl_r"] + V((0.0, 0.045, -0.02)), "l": AT["curl_l"] + V((0.0, 0.045, -0.02))}
    FAR = 0.43
    hammer = Maker("Hammer")
    x = V((1, 0, 0))
    hammer.rod([grip["r"] - x * 0.17, grip["r"] - x * 0.155, grip["r"] + x * 0.1, grip["r"] + x * (FAR + 0.07)], [0.020, 0.025, 0.021, 0.024], wood)
    hammer.rod([grip["r"] - x * 0.14, grip["r"] + x * 0.09], [0.028, 0.026], hide)
    hammer.block(grip["r"] + x * FAR, (0.125, 0.125, 0.215), Quaternion(), steel, 0.020)
    for z in (-0.074, 0.074):
        hammer.block(grip["r"] + x * FAR + V((0, 0, z)), (0.138, 0.138, 0.030), Quaternion(), steel, 0.007)
    hammer.rod([grip["r"] + x * (FAR - 0.09), grip["r"] + x * (FAR - 0.055)], [0.032, 0.036], steel)
    LONG = 0.50
    tongs = Maker("Tongs")
    for s in (-1, 1):
        points = [grip["l"] + V((0.15, s * 0.022, 0)), grip["l"] + V((-0.10, s * 0.018, 0)), grip["l"] + V((-0.27, s * 0.010, 0)), grip["l"] + V((-0.34, -s * 0.026, 0)), grip["l"] + V((-0.40, -s * 0.030, 0)), grip["l"] + V((-LONG, -s * 0.014, 0))]
        tongs.rod(points, [0.010, 0.011, 0.012, 0.014, 0.013, 0.010], steel, 8)
    tongs.block(grip["l"] + V((-LONG - 0.13, 0, 0)), (0.32, 0.040, 0.024), Quaternion(), hot, 0.006)

    def swung(head, up, yaw):
        """Where the wrist goes and how the hand turns, from the place of the face of the hammer."""
        facing = turn(z=yaw) @ turn(x=-up) @ turn(z=-90)
        middle = grip["r"] + x * FAR + V((0, 0, -0.108))
        return head - facing @ (middle - AT["hand_r"]), facing

    def held(point, yaw, dip):
        facing = turn(z=yaw) @ turn(x=dip) @ turn(z=90)
        return point - facing @ (grip["l"] - V((LONG + 0.13, 0, 0)) - AT["hand_l"]), facing
    hit = swung(PIECE + V((0, 0, 0.012)), 0, 38)
    near = swung(PIECE + V((0, 0.02, 0.10)), 12, 38)
    back = swung(PIECE + V((0, 0.01, 0.075)), 10, 38)
    # he lifts it outside of the horn, which is wide
    half = (V((-0.72, -0.38, 0.98)), turn(z=8) @ turn(x=-60) @ turn(z=-90))
    top = (V((-0.83, -0.20, 1.13)), turn(y=-20) @ turn(x=-112) @ turn(z=-90))
    set_down = swung(ANVIL + V((-0.10, -0.03, 0.004)), 0, 24)
    iron = held(PIECE, -40, 8)
    shown = held(PIECE + V((0.04, 0.10, 0.20)), -34, -14)

    def blows(first, second, third, quiet):
        """The same keys in each blow."""
        keys = [(0.0, first)]
        for b in BLOWS:
            keys += [(b - 0.85, first), (b - 0.52, second[0]), (b - 0.22, second[1]), (b, third[0], "hit"), (b + 0.05, third[0]), (b + 0.17, third[1]), (b + 0.45, first)]
        return keys + quiet
    end = BLOWS[-1]
    place = Line(*blows(near[0], (half[0], top[0]), (hit[0], back[0]), [(end + 1.0, set_down[0]), (end + 2.3, set_down[0]), (WORK, near[0])]))
    facing = Line(*blows(near[1], (half[1], top[1]), (hit[1], back[1]), [(end + 1.0, set_down[1]), (end + 2.3, set_down[1]), (WORK, near[1])]))
    # the hips start, the trunk follows and the arm comes last
    lean = Line(*blows(20.0, (14.0, 9.0), (27.0, 25.0), [(end + 1.0, 16.0), (end + 2.3, 15.0), (WORK, 20.0)]))
    twist = Line(*blows(4.0, (-6.0, -12.0), (12.0, 9.0), [(end + 1.0, 2.0), (WORK, 4.0)]))
    sink = Line(*blows(V((0, -0.03, -0.012)), (V((-0.012, 0.0, -0.006)), V((-0.02, 0.012, 0.0))), (V((0.012, -0.045, -0.030)), V((0.008, -0.04, -0.022))), [(end + 1.2, V((-0.01, -0.01, -0.008))), (WORK, V((0, -0.03, -0.012)))]))
    nod = Line(*blows(6.0, (9.0, 13.0), (2.0, 6.0), [(end + 1.2, 12.0), (end + 1.7, 14.0), (end + 2.1, -2.0), (end + 2.5, 0.0), (WORK, 6.0)]))
    piece = Line((0, iron[0]), (end + 0.5, iron[0]), (end + 1.1, shown[0]), (end + 2.0, shown[0]), (end + 2.7, iron[0]), (WORK, iron[0]))
    piece_turn = Line((0, iron[1]), (end + 0.5, iron[1]), (end + 1.1, shown[1]), (end + 1.55, shown[1] @ turn(x=40)), (end + 2.0, shown[1]), (end + 2.7, iron[1]), (WORK, iron[1]))
    look = Line((0, 0.0), (end + 0.6, 0.0), (end + 1.2, -7.0), (end + 1.9, -5.0), (end + 2.4, 3.0), (WORK, 0.0))
    FIST = {"curl": 62.0, "tip": 66.0, "thumb": 38.0}
    fists = {}
    for s in "rl":
        fists.update({"curl_" + s: turn(x=FIST["curl"]), "tip_" + s: turn(x=FIST["tip"]), "thumb_" + s: turn(x=FIST["thumb"], y=(24 if s == "r" else -24))})
    OUT = {"r": V((-0.8, 0.55, -0.35)), "l": V((0.8, 0.55, -0.35))}

    def work(t):
        a, b = lean.at(t), twist.at(t)
        turns = {**fists, **tail(t, WORK, 5.0, 2), "hips": turn(x=a * 0.2, z=b * 0.2), "spine": turn(x=a * 0.4, z=b * 0.4), "chest": turn(x=a * 0.4, z=b * 0.4),
                 "head": turn(x=nod.at(t) - a * 0.55, z=look.at(t) - b * 0.6)}
        return build(sink.at(t), turns, {"r": (place.at(t), facing.at(t), OUT["r"]), "l": (piece.at(t), piece_turn.at(t), OUT["l"])})
    REST = 5.0

    def greet(t):
        breath = wave(t, REST)
        turns = {**fists, **tail(t, REST, 7.0), "hips": turn(x=2), "spine": turn(x=5 + 0.7 * breath), "chest": turn(x=5 - 1.3 * breath, z=1.0 * wave(t, REST, 1, 0.2)),
                 "head": turn(x=-13 + 1.6 * wave(t, REST, 1, 0.12), y=3.0 * wave(t, REST, 1, 0.3), z=1.5 * wave(t, REST, 1, 0.35))}
        hold = held(PIECE + V((0.10, 0.02, 0.0)), -30, 8)
        return build(V((-0.012, -0.012, -0.010 + 0.004 * breath)), turns, {"r": (set_down[0], set_down[1], OUT["r"]), "l": (hold[0], hold[1], OUT["l"])})
    return {"work": (WORK, work), "greet": (REST, greet)}, {"Hammer": hammer.done("hand_r"), "Tongs": tongs.done("hand_l")}


def trader(g):
    AT, turn, Line, build, wave, tail = (g[k] for k in ("AT", "turn", "Line", "build", "wave", "tail"))
    gold = sheet("Gold", (0.85, 0.50, 0.13), 1.0, 0.28)
    pinch = (V(g["DATA"]["ends"]["thumb_l"]) + V(g["DATA"]["ends"]["tip_l"])) / 2 + g["DATA"]["shift"] + V((0.0, 0.01, -0.012))
    coin = Maker("Coin")
    coin.rod([pinch + V((0, 0.0045, 0)), pinch + V((0, 0.0045, 0)), pinch - V((0, 0.0045, 0)), pinch - V((0, 0.0045, 0))], [0.026, 0.030, 0.030, 0.026], gold, 28)
    LONG, REST = 9.0, 5.0
    up, up_turn = V((0.30, -0.20, 1.10)), turn(z=-70) @ turn(x=-158)
    low, low_turn = V((0.36, -0.20, 0.90)), turn(z=-45) @ turn(x=-112)
    calm = (AT["hand_r"] + V((0.075, -0.03, 0.03)), turn(x=-18, y=-6))
    give = (V((-0.30, -0.27, 0.89)), turn(z=12) @ turn(x=-72) @ turn(y=128))
    OUT = {"r": V((-0.7, 0.6, -0.5)), "l": V((0.8, 0.3, -0.7))}
    FINGERS = {"curl_l": turn(x=16), "tip_l": turn(x=26), "thumb_l": turn(x=12, y=8)}
    spin = Line((0, 0.0), (1.4, 0.0), (2.2, 26.0), (3.0, -20.0), (3.8, 0.0), (LONG, 0.0))
    glance = Line((0, 0.0), (4.6, 0.0), (5.3, 1.0), (7.0, 1.0), (7.8, 0.0), (LONG, 0.0))

    def cape(t, seconds, much=1.0):
        return {"cape": turn(x=much * (1.6 * wave(t, seconds, 1, 0.15) + 0.8 * wave(t, seconds, 3, 0.4)), y=much * 1.1 * wave(t, seconds, 2, 0.1))}

    def wares(t):
        breath, away = wave(t, LONG, 3), glance.at(t)
        turns = {**FINGERS, **tail(t, LONG, 9.0, 2), **cape(t, LONG), "hips": turn(z=2.0 * wave(t, LONG)), "spine": turn(x=1.5 + 0.6 * breath, z=3), "chest": turn(x=1.0 - 1.0 * breath, z=4),
                 "neck": turn(x=5 - 6 * away, z=9 - 10 * away), "head": turn(x=10 - 11 * away + 1.0 * breath, y=-9 + 9 * away, z=15 - 17 * away),
                 "curl_r": turn(x=10 + 4 * breath), "tip_r": turn(x=12)}
        hand = up.lerp(low, away * 0.45) + V((0, 0, 0.005 * breath))
        return build(V((0.012 * wave(t, LONG), 0, -0.006 + 0.003 * breath)), turns,
                     {"l": (hand, up_turn.slerp(low_turn, away * 0.45) @ turn(z=spin.at(t)), OUT["l"]), "r": (calm[0] + V((0, 0, 0.004 * breath)), calm[1], OUT["r"])})

    def greet(t):
        breath = wave(t, REST)
        turns = {**FINGERS, **tail(t, REST, 8.0), **cape(t, REST), "hips": turn(z=-1), "spine": turn(x=4 + 0.7 * breath), "chest": turn(x=3 - 1.1 * breath, z=1.5 * wave(t, REST, 1, 0.2)),
                 "neck": turn(x=2 + wave(t, REST, 1, 0.1)), "head": turn(x=2 + 2.0 * wave(t, REST, 2, 0.1), y=5.0 * wave(t, REST, 1, 0.25), z=1.5 * wave(t, REST, 1, 0.4)),
                 "curl_r": turn(x=4), "tip_r": turn(x=6), "thumb_r": turn(y=14)}
        return build(V((0, -0.006, -0.008 + 0.003 * breath)), turns,
                     {"l": (low + V((0, 0, 0.006 * breath)), low_turn, OUT["l"]), "r": (give[0] + V((0, 0, 0.012 * wave(t, REST, 1, 0.15))), give[1], OUT["r"])})
    return {"wares": (LONG, wares), "greet": (REST, greet)}, {"Coin": coin.done("hand_l")}


def make(who, g):
    return {"smith": smith, "trader": trader}[who](g)


def look(g, clips, props, folder, wanted, views="front"):
    """One picture for each pose and view, all in one sheet."""
    import numpy as np
    arm = g["arm"]
    scene = bpy.context.scene
    air = bpy.data.worlds.new("Air")
    scene.world = air
    air.use_nodes = True
    next(n for n in air.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (0.42, 0.42, 0.47, 1)
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy = 3.0
    scene.collection.objects.link(sun)
    eye = bpy.data.objects.new("Eye", bpy.data.cameras.new("Eye"))
    scene.collection.objects.link(eye)
    scene.camera = eye
    eye.data.type = "ORTHO"
    try:
        scene.render.engine = "BLENDER_EEVEE"
    except TypeError:
        scene.render.engine = "BLENDER_EEVEE_NEXT"
    scene.render.resolution_x = scene.render.resolution_y = 560
    scene.view_settings.view_transform = "Standard"
    if g["WHO"] == "smith":
        stand = Maker("Stand")
        stand.block(ANVIL - V((0, 0, 0.09)), (0.42, 0.17, 0.18), Quaternion(), sheet("Stand", (0.2, 0.2, 0.22), 0.5, 0.5))
        stand.block(ANVIL - V((0, 0, 0.40)), (0.34, 0.34, 0.44), Quaternion(), bpy.data.materials["Stand"])
        stand.done("")
    WAYS = {"front": V((0, -1, 0.1)), "side": V((-1, 0, 0.1)), "left": V((1, 0, 0.1)), "back": V((0, 1, 0.15)), "three": V((-0.7, -0.8, 0.25)), "other": V((0.7, -0.8, 0.25)),
            "hand_r": V((-0.6, -0.8, 0.2)), "hand_l": V((0.6, -0.8, 0.2)), "palm_r": V((0.9, -0.5, 0.0)), "palm_l": V((-0.9, -0.5, 0.0))}
    rows = []
    for word in wanted.split(","):
        clip, when = word.split(":")
        made = clips[clip][1](float(when)) if clip in clips else g["build"](V((0, 0, 0)), {}, {s: (g["AT"]["hand_" + s], Quaternion(), rest_bend(g, s)) for s in "rl"})
        g["write"](made)
        for thing in props.values():
            thing.matrix_world = made[thing["bone"]]
        row = []
        for view in views.split(","):
            way = WAYS[view].normalized()
            close = view[-2:] in ("_r", "_l")
            to = made["hand_" + view[-1]] @ g["AT"]["curl_" + view[-1]] if close else V((0, 0, 0.88))
            eye.data.ortho_scale = 0.55 if close else 2.1
            eye.location = to + way * 4
            eye.rotation_euler = (-way).to_track_quat("-Z", "Y").to_euler()
            sun.rotation_euler = (-(way + V((0.5, 0.2, 0.7)))).to_track_quat("-Z", "Y").to_euler()
            scene.render.filepath = os.path.join(folder, "shot.png")
            bpy.ops.render.render(write_still=True)
            shot = bpy.data.images.load(scene.render.filepath)
            pixels = np.empty(560 * 560 * 4, "f")
            shot.pixels.foreach_get(pixels)
            bpy.data.images.remove(shot)
            row.append(pixels.reshape(560, 560, 4))
        rows.append(np.concatenate(row, 1))
    if len(views.split(",")) == 1:
        rows = [np.concatenate(rows[i:i + 4] + [np.zeros_like(rows[0])] * (4 - len(rows[i:i + 4])), 1) for i in range(0, len(rows), 4)]
    page = np.concatenate(rows[::-1], 0)
    out = bpy.data.images.new("page", page.shape[1], page.shape[0])
    out.pixels.foreach_set(page.ravel())
    out.filepath_raw = os.path.join(folder, g["WHO"] + "_sheet.png")
    out.file_format = "PNG"
    out.save()
    print("STRAIN", {k: round(w, 3) for k, w in g["STRAIN"].items() if w > 0.002})


def rest_bend(g, s):
    AT = g["AT"]
    way = (AT["hand_" + s] - AT["arm_" + s]).normalized()
    off = AT["fore_" + s] - AT["arm_" + s]
    return off - way * off.dot(way)
