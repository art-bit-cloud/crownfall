"""Turns a character generated outside (one mesh in A-pose, no skeleton) into a mesh for our own rig and clips.
The weights come from the shape of a standing person, so the clips in make_models.py work without changes."""
import math
import os
import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

SOURCES = os.path.join(os.path.dirname(os.path.abspath(__file__)), "tripo")


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def load(name, turn, height, faces, texture=2048, bright=1.0, weld=False):
    """Facing +Y, feet on the ground, centered. bright: the arena is dark, so the paint may need more light.
    weld: joins the skin that came cut along the seams of the paint, before it loses faces, or it opens there."""
    bpy.ops.import_scene.gltf(filepath=os.path.join(SOURCES, name + ".glb"))
    ob = next(o for o in bpy.context.selected_objects if o.type == "MESH")
    world = Matrix.Rotation(math.radians(turn), 4, "Z") @ ob.matrix_world
    ob.parent = None
    ob.data.transform(world)
    ob.matrix_world = Matrix()
    for other in [o for o in bpy.data.objects if o.type == "EMPTY"]:
        bpy.data.objects.remove(other)
    points = coords(ob)
    low, high = points.min(0), points.max(0)
    scale = height / (high[2] - low[2])
    ob.data.transform(Matrix.Scale(scale, 4) @ Matrix.Translation((-(low[0] + high[0]) / 2, 0, -low[2])))
    ob.data.calc_loop_triangles()
    count = len(ob.data.loop_triangles)
    if weld:
        whole = bmesh.new()
        whole.from_mesh(ob.data)
        bmesh.ops.remove_doubles(whole, verts=whole.verts, dist=0.00005)
        whole.to_mesh(ob.data)
        whole.free()
    if count > faces:
        # the file splits the points at every seam of the paint, and a seam that is not closed opens into a hole when the faces go
        mesh = bmesh.new()
        mesh.from_mesh(ob.data)
        bmesh.ops.remove_doubles(mesh, verts=mesh.verts, dist=1e-5)
        mesh.to_mesh(ob.data)
        mesh.free()
        if ob.data.has_custom_normals:
            ob.data.attributes.remove(ob.data.attributes["custom_normal"])
        ob.data.shade_smooth()
        less = ob.modifiers.new("Less", "DECIMATE")
        less.ratio = faces / count
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.modifier_apply(modifier="Less")
    name_paints(ob)
    nodes = [n for slot in ob.material_slots for n in slot.material.node_tree.nodes if n.type == "TEX_IMAGE" and n.image]
    paint = {n.image.name: read(n.image) for n in nodes}
    empty = next(p for name, p in paint.items() if "olor" in name)[:, :, :3].sum(2) < 0.004
    for node in nodes:
        image, p = node.image, paint[node.image.name]
        p = fill(p, empty)
        while p.shape[0] > texture:
            p = (p[::2, ::2] + p[1::2, ::2] + p[::2, 1::2] + p[1::2, 1::2]) / 4
        if "olor" in image.name:
            p[:, :, :3] = 1 - (1 - np.clip(p[:, :, :3], 0, 1)) ** bright
        image.scale(p.shape[1], p.shape[0])
        image.pixels.foreach_set(p.astype(np.float32).ravel())
        image.update()
        image.pack()
    return ob


def name_paints(ob):
    """Meshy calls its images Image_0, 1 and 2: each one gets the name of what it says, as the ones of Tripo have."""
    for slot in ob.material_slots:
        skin = next(n for n in slot.material.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        for entry, name in (("Base Color", "Color"), ("Roughness", "ORM"), ("Normal", "NormalGL")):
            links = skin.inputs[entry].links
            node = links[0].from_node if links else None
            while node and node.type != "TEX_IMAGE":
                back = [i for i in node.inputs if i.links]
                node = back[0].links[0].from_node if back else None
            if node and node.image.name.startswith("Image_"):
                node.image.name = name


def read(image):
    p = np.empty(len(image.pixels), np.float32)
    image.pixels.foreach_get(p)
    return p.reshape(image.size[1], image.size[0], 4)


def fill(p, empty):
    """Spreads the paint over the empty parts of the texture, or black dots show at the seams."""
    if p.shape[0] < 8 or not empty.any():
        return p
    full = (~empty)[:, :, None].astype(np.float32)
    add = lambda a: a[::2, ::2] + a[1::2, ::2] + a[::2, 1::2] + a[1::2, 1::2]
    weight = add(full)
    small = fill(add(p * full) / np.maximum(weight, 1), weight[:, :, 0] == 0)
    return np.where(empty[:, :, None], np.repeat(np.repeat(small, 2, 0), 2, 1), p)


def coords(ob):
    data = np.empty(len(ob.data.vertices) * 3)
    ob.data.vertices.foreach_get("co", data)
    return data.reshape(-1, 3)


def scaled(joints, k):
    def sized(v):
        if isinstance(v, dict):
            return {name: sized(at) for name, at in v.items()}
        return tuple(sized(at) for at in v) if isinstance(v, (tuple, list)) else v * k
    return sized(joints)


def of_side(joints, s):
    """The joints of one side. joints may have "left": {joint: place, as if it were on the right}, for who does not stand the same on both sides."""
    plain = {k: v for k, v in joints.items() if k != "left"}
    return {**plain, **joints.get("left", {})} if s == "l" else plain


def weigh(p, joints, tabard=None):
    """{bone: weight per vertex} in the generated pose. joints: right side, mirrored for the left one."""
    if "left" in joints:
        r, l = (weigh(p, of_side(joints, s), tabard) for s in "rl")
        return {name: np.where(p[:, 0] > 0, r[name], l[name]) for name in r}
    x, y, z = p.T
    side = np.abs(x)
    j = {k: np.array(v, float) for k, v in joints.items() if k not in ("gap", "arm_back", "stiff")}
    n = len(p)
    w = {}
    # arms
    edge = j["shoulder"][0] - 0.04 + np.clip((j["shoulder"][2] - z) * 0.25, 0, 0.06) + np.clip(j["hip"][2] - z, 0, 0.2)
    arm = smooth(edge - 0.03, edge + 0.07, side) * (z > j.get("reach", j["hand"] - 0.22)[2])
    if "gap" in joints:
        # where the arm and the trunk are apart: (height, distance from the middle, half of the way from one to the other)
        high, middle, half = np.array(joints["gap"], float).T
        edge, half = np.interp(z, high, middle), np.interp(z, high, half)
        arm = smooth(edge - half, edge + half, side) * (z > j["reach"][2])
    if "arm_back" in joints:
        # what is behind the arm and is not the arm: (height, how far back the arm goes)
        high, back = np.array(joints["arm_back"], float).T
        arm = arm * smooth(-0.02, 0.02, y - np.interp(z, high, back))
    mirrored = np.stack([side, y, z], 1)

    def along(a, b):
        d = b - a
        return (mirrored - a) @ d / np.linalg.norm(d), np.linalg.norm(d)
    upper, upper_length = along(j["shoulder"], j["elbow"])
    lower, lower_length = along(j["elbow"], j["wrist"])
    axis = (j["elbow"] - j["shoulder"]) / upper_length
    off = mirrored - j["shoulder"] - np.outer(upper, axis)
    plate = smooth(0.06, 0.12, off[:, 2]) * (1 - smooth(upper_length * 0.8, upper_length * 1.1, upper))
    fore = smooth(*j.get("cuff", (-0.04, 0.04)), lower) * smooth(upper_length * 0.5, upper_length * 0.8, upper)
    if "fin" in j:
        # what stands far from the sleeve next to the elbow is the bracer, which is stiff
        far = np.linalg.norm(mirrored - j["shoulder"] - np.outer(upper, axis), axis=1)
        fore = np.maximum(fore, smooth(j["fin"][0], j["fin"][1], far) * (upper > upper_length * 0.72))
    hand = smooth(lower_length - 0.03, lower_length + 0.03, lower) * fore
    shoulder_plate = 0.45 * plate * arm
    arm_only = arm - shoulder_plate
    # trunk
    trunk = 1 - arm_only
    head = smooth(j["neck"][2] - 0.02, j["neck"][2] + 0.03, z) * ((side < j["neck"][0]) | (z > j.get("horns", j["neck"] + 0.16)[2])) * (y > j.get("nape", (0, -9, 0))[1]) * trunk
    if "beard" in j:
        # hangs from the chin, in front of the chest: (half of the width, how far ahead, lowest point)
        chin = ((side < j["beard"][0]) & (y > j["beard"][1]) & (z > j["beard"][2])) * trunk
        head = np.maximum(head, chin)
    trunk = trunk - head
    legs = (1 - smooth(j["hip"][2] - 0.14, j["hip"][2] + 0.04, z)) * trunk
    trunk = trunk - legs
    cloth = np.zeros(n)
    if tabard:
        cloth = ((side < tabard["half"]) & (y > tabard["front"]) & (z < tabard["top"]) & (z > tabard["low"])) * 1.0
        back = ((side < np.where(z > tabard.get("back_free", 9), tabard["half"], tabard.get("back_half", tabard["half"]))) & (y < tabard["back"]) & (z < tabard["top"])  & (z > tabard["low"])) * 1.0
        trunk = np.where(cloth + back > 0, 0, trunk)
        legs = np.where(cloth + back > 0, 0, legs)
        hang = smooth(tabard["top"], tabard["top"] - 0.12, z) if False else np.clip((tabard["top"] - z) / 0.12, 0, 1)
        w["tabard"] = cloth * hang
        w["hips"] = cloth * (1 - hang) + back
    up = smooth(j["spine"][2] - 0.06, j["spine"][2] + 0.08, z)
    w["hips"] = w.get("hips", 0) + trunk * (1 - up)
    w["spine"] = trunk * up
    w["head"] = head
    right = smooth(-0.04, 0.04, x)
    bend = j.get("knee_band", (-0.05, 0.05))
    shin = 1 - smooth(j["knee"][2] + bend[0], j["knee"][2] + bend[1], z)
    if "skirt" in j:
        # (how far from the middle of the leg the cloth begins, width of the middle that goes with both legs, lowest point)
        down = np.clip((j["hip"][2] - z) / (j["hip"][2] - j["knee"][2]), 0, 1.4)[:, None]
        middle = j["hip"] + (j["knee"] - j["hip"]) * down
        below = np.clip((j["knee"][2] - z) / (j["knee"][2] - j["ankle"][2]), 0, 1)[:, None]
        middle = np.where(below > 0, j["knee"] + (j["ankle"] - j["knee"]) * below, middle)
        off = np.linalg.norm((mirrored - middle)[:, :2], axis=1)
        loose = smooth(j["skirt"][0], j["skirt"][0] + 0.03, off) * (z > j["skirt"][2])
        # the boot under the cloth is not cloth
        loose = loose * (1 - ((np.abs(side - j["ankle"][0]) < 0.085) & (y > j["ankle"][1] - 0.075) & (z < j["ankle"][2] + 0.05)))
        right = right * (1 - loose) + smooth(-j["skirt"][1], j["skirt"][1], x) * loose
        shin = shin * (1 - 0.65 * loose)
    foot = 1 - smooth(j["ankle"][2] - 0.03, j["ankle"][2] + 0.03, z)
    if "skirt" in j:
        foot = foot * (1 - loose)
    for name, part, arm_part in (("r", right, x > 0), ("l", 1 - right, x <= 0)):
        w["leg_" + name] = legs * part * (1 - shin)
        w["shin_" + name] = legs * part * shin * (1 - foot)
        w["foot_" + name] = legs * part * shin * foot
        a = arm_only * arm_part
        w["arm_" + name] = a * (1 - fore)
        w["fore_" + name] = a * (fore - hand)
        w["hand_" + name] = a * hand
    for b in np.atleast_2d(joints.get("stiff", np.empty((0, 6)))):
        # a box of what is stuck in the chest and never bends: x, y and z, from and to
        stuck = (x > b[0]) & (x < b[1]) & (y > b[2]) & (y < b[3]) & (z > b[4]) & (z < b[5])
        w = {name: np.where(stuck, 0.0, value) for name, value in w.items()}
        w["spine"] = np.where(stuck, 1.0, w["spine"])
    return w


def part(ob, joints, height):
    """Cuts what goes from an arm to the body under a height, closes the holes and throws away the bits that are left in the air."""
    p = coords(ob)
    w = weigh(p, joints)
    arm = sum(np.asarray(v) for n, v in w.items() if n[:-2] in ("arm", "fore", "hand"))
    mesh = bmesh.new()
    mesh.from_mesh(ob.data)
    mesh.verts.ensure_lookup_table()
    glued = []
    for face in mesh.faces:
        of = [arm[v.index] for v in face.verts]
        if min(v.co.z for v in face.verts) < height and (max(of) - min(of) > 0.35 or 0.12 < sum(of) / len(of) < 0.88):
            glued.append(face)
    rim = {e for f in glued for e in f.edges}
    bmesh.ops.delete(mesh, geom=glued, context="FACES")
    made = bmesh.ops.holes_fill(mesh, edges=[e for e in rim if e.is_valid and e.is_boundary], sides=40)["faces"]
    fresh = set(made)
    for layer in mesh.loops.layers.uv.values():
        for face in made:
            at = next((o[layer].uv.copy() for l in face.loops for o in l.vert.link_loops if o.face not in fresh), None)
            for loop in face.loops:
                own = next((o[layer].uv.copy() for o in loop.vert.link_loops if o.face not in fresh), at)
                if own is not None:
                    loop[layer].uv = own
    seen, lost = set(), []
    for start in mesh.verts:
        if start in seen:
            continue
        island, queue = [start], [start]
        seen.add(start)
        while queue:
            for edge in queue.pop().link_edges:
                for v in edge.verts:
                    if v not in seen:
                        seen.add(v)
                        island.append(v)
                        queue.append(v)
        if len(island) < 60:
            lost += island
    bmesh.ops.delete(mesh, geom=lost, context="VERTS")
    print("INFO parted: %d faces cut, %d closed, %d loose points" % (len(glued), len(made), len(lost)))
    mesh.to_mesh(ob.data)
    mesh.free()
    ob.data.update()


def stand(ob, joints, tabard=None, fingers=(70, 60), arm_down=(0.16, 0.0, -1), fore_down=(0.07, 0.04, -1), toes=8, hinge=False, thumb=None, lift=0.0, parted=None):
    """Lowers the arms and straightens the legs, writes the vertex groups and returns the new joints.
    parted: height under which what came glued from the arm to the body is cut.
    lift: degrees that the trunk of who was made bent goes up, with the head as it was.
    hinge: the forearm follows the turn of the arm and then only straightens, so that the elbow is not twisted."""
    if parted:
        part(ob, joints, parted)
    p = coords(ob)
    w = weigh(p, joints, tabard)
    plain = ("gap", "left", "arm_back", "stiff")
    j = {k: Vector(v) for k, v in joints.items() if k not in plain}
    mine = {s: {k: Vector(v) for k, v in of_side(joints, s).items() if k not in plain} for s in "rl"}
    raised = Matrix.Rotation(math.radians(lift), 3, "X").to_quaternion()
    up = lambda v: j["spine"] + raised @ (v - j["spine"])
    out = np.zeros_like(p)
    placed = {}

    def chain(name, start, end, target, base):
        """base: where the start joint went."""
        turn = (end - start).rotation_difference(Vector(target))
        return turn, base + turn @ (end - start)

    moves = {"spine": (raised, j["spine"], j["spine"]), "head": (Quaternion(), Vector((0, j["neck"].y, j["neck"].z)), up(Vector((0, j["neck"].y, j["neck"].z))))} if lift else {}
    for s, sign in (("r", 1), ("l", -1)):
        m = {k: Vector((v.x * sign, v.y, v.z)) for k, v in mine[s].items()}
        high = up(m["shoulder"])
        t = lambda v: (v[0] * sign, v[1], v[2])
        turn, elbow = chain("arm", m["shoulder"], m["elbow"], t(arm_down), high)
        moves["arm_" + s] = (turn, m["shoulder"], high)
        turn, wrist = chain("fore", m["elbow"], m["wrist"], t(fore_down), elbow)
        if hinge:
            above = moves["arm_" + s][0]
            turn = (above @ (m["wrist"] - m["elbow"])).rotation_difference(Vector(t(fore_down))) @ above
        moves["fore_" + s] = (turn, m["elbow"], elbow)
        moves["hand_" + s] = (turn, m["wrist"], wrist)
        palm = wrist + turn @ (m["hand"] - m["wrist"])
        placed.update({"arm_" + s: high, "fore_" + s: elbow, "wrist_" + s: wrist, "hand_" + s: palm})
        turn, knee = chain("leg", m["hip"], m["knee"], t((0.02, 0.0, -1)), m["hip"])
        moves["leg_" + s] = (turn, m["hip"], m["hip"])
        turn, ankle = chain("shin", m["knee"], m["ankle"], t((0.01, -0.05, -1)), knee)
        moves["shin_" + s] = (turn, m["knee"], knee)
        moves["foot_" + s] = (Quaternion((0, 0, 1), math.radians(toes * sign)), m["ankle"], ankle)
        placed.update({"leg_" + s: m["hip"], "shin_" + s: knee, "foot_" + s: ankle})
    for name, weight in w.items():
        if name in moves:
            turn, old, new = moves[name]
            r = np.array(turn.to_matrix())
            moved = (p - np.array(old)) @ r.T + np.array(new)
        else:
            moved = p
        out += moved * np.asarray(weight)[:, None]
    thumbs = {}
    # thumb: (back, across) in degrees. It leaves the front of the hand and lies over the grip.
    # Only the sword hand: the other one is shaped differently and its cuff would be caught.
    for s, sign in (("r", 1),) if thumb else ():
        q = out - np.array(placed["hand_" + s])
        share = smooth(0.040, 0.058, q[:, 1]) * (1 - smooth(0.015, 0.035, q[:, 2])) * (q[:, 2] > -0.052) * (np.asarray(w["hand_" + s]) > 0.5)
        thumbs[s] = share
        r = np.array(Matrix.Rotation(math.radians(thumb[1] * sign), 3, "Y") @ Matrix.Rotation(-math.radians(thumb[0]), 3, "X"))
        pivot = np.array((0.0, 0.05, 0.02))
        out = out * (1 - share[:, None]) + ((q - pivot) @ r.T + pivot + np.array(placed["hand_" + s])) * share[:, None]
    # fingers close around the grip, which points forward
    for s, sign in (("r", 1), ("l", -1)):
        for step, degrees in enumerate(fingers):
            center = np.array(placed["hand_" + s]) + np.array((0.0 if step == 0 else -0.05 * sign, 0, -0.035 if step == 0 else -0.05))
            turn, old, new = moves["hand_" + s]
            k = mine[s]
            reach = (p - np.array(k["hand"]) * (sign, 1, 1)) @ (np.array(k["hand"] - k["wrist"]) * (sign, 1, 1))
            reach = reach / (k["hand"] - k["wrist"]).length
            bend = smooth(0.015 + 0.05 * step, 0.045 + 0.05 * step, reach) * (np.asarray(w["hand_" + s]) > 0.5)
            if s in thumbs:
                bend = bend * (1 - thumbs[s])
            r = np.array(Matrix.Rotation(math.radians(degrees * sign), 3, "Y"))
            out = out * (1 - bend[:, None]) + ((out - center) @ r.T + center) * bend[:, None]
    ground = out[:, 2].min()
    out[:, 2] -= ground
    ob.data.vertices.foreach_set("co", out.ravel())
    ob.data.update()
    for name, weight in w.items():
        group = ob.vertex_groups.new(name=name)
        weight = np.asarray(weight)
        for i in np.nonzero(weight > 0.01)[0]:
            group.add([int(i)], float(weight[i]), "REPLACE")
    placed.update({"hips": j["hip"] * 1.0, "spine": j["spine"], "head": up(Vector((0, j["neck"].y, j["neck"].z))), "tabard": Vector((0, 0.08, joints["hip"][2]))})
    placed["hips"].x = 0
    return {k: Vector((v.x, v.y, v.z - ground)) for k, v in placed.items()}


def close_elbows(ob, joints, cuff=0.86, sleeve=1.14):
    """Before the pose: the mouth of the bracer gets narrower and the sleeve above it thicker, so that one goes into the other
    without a step at the elbow."""
    p = coords(ob)
    j = {k: np.array(v, float) for k, v in joints.items()}
    for sign in (1, -1):
        m = p * np.array((sign, 1, 1))
        inside = (m[:, 0] > j["elbow"][0] - 0.12) & (m[:, 2] > j["elbow"][2] - 0.16) & (m[:, 2] < j["elbow"][2] + 0.17)
        for start, end, scale, low, high in ((j["elbow"], j["wrist"], cuff, -0.035, 0.11), (j["elbow"], j["shoulder"], sleeve, 0.0, 0.10)):
            axis = (end - start) / np.linalg.norm(end - start)
            along = (m - start) @ axis
            center = start + np.outer(along, axis)
            top = (low + high) / 2 if scale > 1 else low + 0.03
            share = smooth(low - 0.01, top, along) * (1 - smooth(top, high, along)) * inside
            far = np.linalg.norm(m - center, axis=1)
            share *= far < (0.075 if scale > 1 else 0.2)
            m = center + (m - center) * (1 + (scale - 1) * share)[:, None]
        p = np.where((p[:, 0] * sign > 0)[:, None], m * np.array((sign, 1, 1)), p)
    ob.data.vertices.foreach_set("co", p.ravel())
    ob.data.update()


def light(ob, boxes):
    """Faces inside a box and with a red paint become the "glow" material, repainted by the game."""
    source = next(n for n in ob.material_slots[0].material.node_tree.nodes if n.type == "TEX_IMAGE" and "olor" in n.image.name)
    size = source.image.size[0]
    pixels = np.array(source.image.pixels[:]).reshape(size, size, -1)
    glow = bpy.data.materials.new("glow")
    glow.use_nodes = True
    ob.data.materials.append(glow)
    uv = ob.data.uv_layers.active.data
    count = 0
    for face in ob.data.polygons:
        c = face.center
        if not any(all(a <= v <= b for v, (a, b) in zip((abs(c.x), c.y, c.z), box)) for box in boxes):
            continue
        u, v = np.mean([uv[i].uv for i in face.loop_indices], axis=0)
        r, g, b = pixels[int(v * size) % size, int(u * size) % size, :3]
        if r > 0.22 and r > 2.2 * max(g, b):
            face.material_index = 1
            count += 1
    print("GLOW FACES", count)


# --- sets of armor: other bodies that wear the skeleton and the clips of the hero ---

PIECES = {"Helm": ("head",), "Chest": ("spine", "arm_r", "arm_l"), "Arms": ("fore_r", "hand_r", "fore_l", "hand_l"),
          "Belt": ("hips", "tabard"), "Legs": ("leg_r", "shin_r", "foot_r", "leg_l", "shin_l", "foot_l")}


def fit_set(ob, joints, onto, tabard=None, pad=None, pad_turn=30, fingers=(70, 60), hand_turn=(0, 0, 0), toes=8, cloth=None):
    """Puts the body on the joints of the hero, so that every set shares one skeleton.
    joints: where they are in the generated body, right side. onto: the joints of the hero, as stand() returned them.
    pad: function(side, y, z) with the share of the shoulder plate, which turns as one stiff piece.
    cloth: function(ob, points, weights) that changes the weights, for bodies with a skirt. Its bones start with "skirt"."""
    p = coords(ob)
    w = weigh(p, joints, tabard)
    if cloth:
        p = cloth(ob, p, w)
    j = {k: Vector(v) for k, v in joints.items() if len(v) == 3 and k != "gap"}
    o = {k: Vector(v) for k, v in onto.items()}
    pads = {}
    if pad:
        share = np.clip(pad(np.abs(p[:, 0]), p[:, 1], p[:, 2]), 0, 1)
        for s, there in (("r", p[:, 0] > 0), ("l", p[:, 0] <= 0)):
            pads["pad_" + s] = share * there
        for name in w:
            w[name] = np.asarray(w[name]) * (1 - share)
    out = np.zeros_like(p)

    def put(name, turn, old, new, stretch=1.0, axis=None):
        weight = pads[name] if name in pads else np.asarray(w[name])
        q = p - np.array(old)
        if axis is not None:
            axis = np.array(axis.normalized())
            q = q + np.outer(q @ axis, axis) * (stretch - 1)
        out[:] += (q @ np.array(turn.to_matrix()).T + np.array(new)) * weight[:, None]

    still = Quaternion()
    middle = Vector((0, j["hip"].y, j["hip"].z))
    for name, old, new in (("hips", middle, o["hips"]), ("spine", j["spine"], o["spine"]), ("head", Vector((0, j["neck"].y, j["neck"].z)), o["head"])):
        put(name, still, old, new)
    for name in w:
        if name.startswith(("tabard", "skirt")):
            put(name, still, middle, o["hips"])
    for s, sign in (("r", 1), ("l", -1)):
        m = {k: Vector((v.x * sign, v.y, v.z)) for k, v in j.items()}
        old, new = m["elbow"] - m["shoulder"], o["fore_" + s] - o["arm_" + s]
        above = old.rotation_difference(new)
        put("arm_" + s, above, m["shoulder"], o["arm_" + s], new.length / old.length, old)
        old, new = m["wrist"] - m["elbow"], o["wrist_" + s] - o["fore_" + s]
        turn = (above @ old).rotation_difference(new) @ above
        put("fore_" + s, turn, m["elbow"], o["fore_" + s], new.length / old.length, old)
        x, y, z = (math.radians(v) for v in hand_turn)
        hand = Matrix.Rotation(z * sign, 3, "Z") @ Matrix.Rotation(y * sign, 3, "Y") @ Matrix.Rotation(x, 3, "X")
        turn = hand.to_quaternion() @ (above @ (m["hand"] - m["wrist"])).rotation_difference(o["hand_" + s] - o["wrist_" + s]) @ above
        put("hand_" + s, turn, m["hand"], o["hand_" + s])
        if pads:
            put("pad_" + s, Quaternion((0, 1, 0), math.radians(pad_turn * sign)), m["shoulder"], o["arm_" + s])
        old, new = m["knee"] - m["hip"], o["shin_" + s] - o["leg_" + s]
        put("leg_" + s, old.rotation_difference(new), m["hip"], o["leg_" + s], new.length / old.length, old)
        old, new = m["ankle"] - m["knee"], o["foot_" + s] - o["shin_" + s]
        put("shin_" + s, old.rotation_difference(new), m["knee"], o["shin_" + s], new.length / old.length, old)
        mine = np.asarray(w["foot_" + s]) > 0.9
        up = o["foot_" + s].z - (m["ankle"].z - p[mine, 2].min())
        put("foot_" + s, Quaternion((0, 0, 1), math.radians(toes * sign)), m["ankle"], o["foot_" + s] - Vector((0, 0, up)))
        # the fingers close around the grip, which points forward
        for step, degrees in enumerate(fingers):
            palm = np.array(o["hand_" + s])
            center = palm + np.array((0.0 if step == 0 else -0.05 * sign, 0, -0.035 if step == 0 else -0.05))
            reach = (p - np.array(m["hand"])) @ np.array((m["hand"] - m["wrist"]).normalized())
            bend = smooth(0.015 + 0.05 * step, 0.045 + 0.05 * step, reach) * (np.asarray(w["hand_" + s]) > 0.5)
            r = np.array(Matrix.Rotation(math.radians(degrees * sign), 3, "Y"))
            out[:] = out * (1 - bend[:, None]) + ((out - center) @ r.T + center) * bend[:, None]
    for name, share in pads.items():
        w["arm_" + name[-1]] = w["arm_" + name[-1]] + share * 0.35
        w["spine"] = w["spine"] + share * 0.65
    ob.data.vertices.foreach_set("co", out.ravel())
    ob.data.update()
    for name, weight in w.items():
        group = ob.vertex_groups.new(name=name)
        weight = np.asarray(weight)
        for i in np.nonzero(weight > 0.01)[0]:
            group.add([int(i)], float(weight[i]), "REPLACE")


def cut_pieces(ob, prefix="", more={}):
    """Cuts the body by the bones into five meshes that can be exchanged with the ones of another set.
    Next to a cut both sides keep the faces, so that two different sets meet without a hole.
    more: for a piece, the points it takes besides the ones of its bones (one share by point)."""
    names = {g.index: g.name for g in ob.vertex_groups}
    owner = {bone: piece for piece, bones in PIECES.items() for bone in bones}
    share = {piece: np.zeros(len(ob.data.vertices)) for piece in PIECES}
    for v in ob.data.vertices:
        for g in v.groups:
            share[owner.get(names[g.group], "Belt")][v.index] += g.weight
    for piece, points in more.items():
        share[piece] = np.maximum(share[piece], points)
    # the light at a cut has to be the one of the whole body, or the cut shows
    normals = np.empty(len(ob.data.loops) * 3, np.float32)
    ob.data.corner_normals.foreach_get("vector", normals)
    ob.data.attributes.new("whole", "FLOAT_VECTOR", "CORNER").data.foreach_set("vector", normals)
    result = []
    for piece in PIECES:
        part = ob.copy()
        part.data = ob.data.copy()
        part.name = part.data.name = prefix + piece
        bpy.context.collection.objects.link(part)
        mesh = bmesh.new()
        mesh.from_mesh(part.data)
        mesh.verts.ensure_lookup_table()
        away = [f for f in mesh.faces if max(share[piece][v.index] for v in f.verts) < 0.12]
        bmesh.ops.delete(mesh, geom=away, context="FACES")
        mesh.to_mesh(part.data)
        mesh.free()
        normals = np.empty(len(part.data.loops) * 3, np.float32)
        part.data.attributes["whole"].data.foreach_get("vector", normals)
        part.data.normals_split_custom_set(normals.reshape(-1, 3))
        part.data.attributes.remove(part.data.attributes["whole"])
        result.append(part)
    bpy.data.objects.remove(ob)
    return result


def add_embers(ob, strength=2.5, size=1024):
    """The orange of the paint becomes light of its own: cracks, eyes and gem."""
    tree = ob.material_slots[0].material.node_tree
    source = next(n for n in tree.nodes if n.type == "TEX_IMAGE" and "olor" in n.image.name)
    p = read(source.image)
    while p.shape[0] > size:
        p = (p[::2, ::2] + p[1::2, ::2] + p[::2, 1::2] + p[1::2, 1::2]) / 4
    r, g, b = p[:, :, 0], p[:, :, 1], p[:, :, 2]
    hot = smooth(0.45, 0.8, r) * smooth(0.45, 0.65, (r - b) / np.maximum(r, 0.01)) * smooth(0.18, 0.4, g / np.maximum(r, 0.01))
    # the deep red is stone that is still warm: weaker, and pushed to orange
    warm = 0.55 * smooth(0.30, 0.62, r) * smooth(0.62, 0.85, (r - np.maximum(g, b)) / np.maximum(r, 0.01)) * (1 - hot)
    light = p.copy()
    light[:, :, :3] = light[:, :, :3] * hot[:, :, None] + np.stack([r, r * 0.30, r * 0.02], 2) * warm[:, :, None]
    light[:, :, 3] = 1
    image = bpy.data.images.new(ob.name + "_emission", p.shape[1], p.shape[0])
    image.pixels.foreach_set(light.astype(np.float32).ravel())
    image.pack()
    node = tree.nodes.new("ShaderNodeTexImage")
    node.image = image
    shader = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")
    tree.links.new(node.outputs["Color"], shader.inputs["Emission Color"])
    shader.inputs["Emission Strength"].default_value = strength
    print("EMBER", float((hot > 0.3).mean()))
