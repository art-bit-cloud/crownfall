"""The steps of who keeps the eyes on an enemy: to the sides, back and across, walking and running. The hips and the legs come from the
movements 6 (back and to the right) and 10 (ahead and to the right) of Meshy, that are loops. To the side is half of each one, straight
back is number 6 with its own mirror, and the left is the mirror of the right. The arms are the approved guard of the clip "idle", hung
on a chest that looks ahead; the fists and the sword come a little after the body, because they weigh.
Nothing of hero.glb changes: the clips go to a file of their own, that the game teaches to the body.
blender -b --factory-startup --python art/meshy/strafe.py -- sheet.png          a picture of every clip
blender -b --factory-startup --python art/meshy/strafe.py                       writes assets/models/strafe.glb"""
import math, os, sys
import bpy
from mathutils import Matrix, Quaternion, Vector
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.dirname(HERE)]
import library, make_models, monsters, motion, guard_ahead, read

ROOT = os.path.dirname(os.path.dirname(HERE))
HERO = os.path.join(ROOT, "assets", "models", "hero.glb")
# clip: degrees from ahead to the right, {movement: share}
WAYS = {"fr": (45, {"10": 1.0}), "r": (90, {"10": 0.5, "6": 0.5}), "br": (135, {"6": 1.0}), "b": (180, {"6": 0.5, "-6": 0.5}),
        "bl": (225, {"-6": 1.0}), "l": (270, {"-10": 0.5, "-6": 0.5}), "fl": (315, {"-10": 1.0})}
# gait: speed (m/s) of the clip by how much it goes back, frames, where the left foot lands (STEPS in character_visual.gd), lift of the feet, sway
GAITS = {"run": ((5.4, 5.1, 4.2), 30, 0.60, 0.75, 1.0), "walk": ((2.1, 1.9, 1.6), 38, 0.38, 0.40, 0.55)}
GROUND = 0.05
# share of the loop that each foot is on the ground
STANCE = {"run": 0.34, "walk": 0.57}
# how much lower the hips are than in the rest: who is on guard has the knees bent
SINK = {"run": 0.085, "walk": 0.055}
turn_z = lambda degrees: Matrix.Rotation(math.radians(degrees), 3, "Z")


def speed_of(gait, degrees):
    ahead, side, back = GAITS[gait][0]
    c = math.cos(math.radians(degrees))
    return side + (ahead - side) * c if c > 0 else side + (back - side) * -c


def guard_of():
    """The approved guard, as turns from the parent in the axes of the model here."""
    model = guard_ahead.Model(HERO)
    clip = guard_ahead.Clip(model, next(a for a in model.json["animations"] if a["name"] == "idle"))
    turns, moved = {}, Vector()
    for name in ("hips", "spine", "head", "arm_l", "fore_l", "hand_l", "arm_r", "fore_r", "hand_r", "grip_r"):
        q = clip.value(model.name[name], "rotation", 0.0)
        turns[name] = Quaternion((q.w, q.x, -q.z, q.y)).to_matrix()
    v = clip.value(model.name["grip_r"], "translation", 0.0) - Vector(model.nodes[model.name["grip_r"]].get("translation", (0, 0, 0)))
    return turns, Vector((v.x, -v.z, v.y))


def yaw_of(m):
    ahead = m @ Vector((0, 1, 0))
    return math.degrees(math.atan2(-ahead.x, ahead.y))


class Loop:
    """A movement in place, read by its share: at 0 the left foot touches the ground."""

    def __init__(self, take, degrees, high):
        self.take, self.n = take, take.frames
        way = Vector((math.sin(math.radians(degrees)), math.cos(math.radians(degrees)), 0))
        self.way = way
        self.down = {}
        for s in "rl":
            low, against = [], []
            for f in range(self.n):
                a, b = (self.edge(s, f + d, high) for d in (0, 1))
                low.append(a.z)
                against.append(-(b - a).dot(way) * 60)
            floor = min(low)
            fast = max(v for v, z in zip(against, low) if z < floor + 0.06)
            self.down[s] = [z < floor + GROUND and v > fast * 0.35 for z, v in zip(low, against)]
            stance = [v for v, d in zip(against, self.down[s]) if d]
            print("STRAFE %4d %s: floor %.3f, stance %d of %d frames, %.2f m/s" % (degrees, s, floor, len(stance), self.n, sum(stance) / max(len(stance), 1)))
        self.speed = sum(v for v in [sum(1 for d in self.down[s] if d) for s in "rl"])
        d = self.down["l"]
        self.lands = max(range(self.n), key=lambda f: sum(d[(f + j) % self.n] for j in range(6)) - sum(d[(f - j) % self.n] for j in range(1, 7)))

    def edge(self, s, f, high):
        now = library.moment(self.take, f % self.n)
        ankle = Vector(now.feet[s][0]) + Vector((0, 0, high))
        return min(library.edges(ankle, now.feet[s][1].to_matrix(), high), key=lambda e: e.z)

    def at(self, share):
        f = (self.lands + share * self.n) % self.n
        now = library.moment(self.take, f)
        # the last frames go into the first ones, for a loop without a seam
        over = self.n - 4
        if f > over:
            now = now.to(library.moment(self.take, f - self.n + 0.0 if f - self.n >= 0 else 0.0), motion.ease(over, self.n, f))
        return now


def mean_turn(turns):
    out = turns[0].copy()
    for i, q in enumerate(turns[1:], 2):
        out = out.slerp(q if out.dot(q) >= 0 else -q, 1.0 / i)
    return out


def course(mover, loops, degrees, shares, gait, guard, grip):
    """[(turns from the parent, place of the hips, place of the grip)] for each frame."""
    _, frames, lands, lift, sway = GAITS[gait]
    speed = speed_of(gait, degrees)
    way = Vector((math.sin(math.radians(degrees)), math.cos(math.radians(degrees)), 0))
    across = Vector((way.y, -way.x, 0))
    raw = []
    for i in range(frames):
        share = (i / frames - lands) % 1.0
        parts = [(loops[name].at(share), much, loops[name].way) for name, much in shares.items()]
        now, sum_of = parts[0][0], parts[0][1]
        for other, much, _ in parts[1:]:
            sum_of += much
            now = now.to(other, much / sum_of)
        raw.append(now)
    high = mover.high
    middle = {s: sum((Vector(p.feet[s][0]) for p in raw), Vector()) / frames for s in "rl"}
    chest_mean, hips_low = mean_turn([p.chest for p in raw]), sum(p.base.z for p in raw) / frames
    pace, length = speed / 60.0, round(frames * STANCE[gait])
    half = pace * (length - 1) / 2
    forward = math.cos(math.radians(degrees))
    feet, moved = {}, 0
    for s in "lr":
        rest = mover.at["foot_" + s]
        spots, turns = [], []
        for p in raw:
            v = Vector(p.feet[s][0]) - middle[s]
            spots.append((v.dot(way), v.dot(across), p.feet[s][0].z))
            turns.append(p.feet[s][1])
        floor = min(z for _, _, z in spots)
        low = [z < floor + 0.05 for _, _, z in spots]
        back = [(spots[i][0] - spots[(i + 1) % frames][0]) for i in range(frames)]
        most = max(b for b, l in zip(back, low) if l)
        down = [l and b > most * 0.35 for l, b in zip(low, back)]
        first = max(range(frames), key=lambda f: sum(down[(f + j) % frames] for j in range(5)) - sum(down[(f - j) % frames] for j in range(1, 6)))
        there = 1
        while there < frames * 0.5 and down[(first + there) % frames]:
            there += 1

        def seen(at):
            """The movement between two of its frames."""
            i, part = math.floor(at) % frames, at - math.floor(at)
            a, b = spots[i], spots[(i + 1) % frames]
            q = turns[i].slerp(turns[(i + 1) % frames], part)
            return tuple(x + (y - x) * part for x, y in zip(a, b)), q.to_matrix()
        # every clip has the same feet on the ground at the same share, so that one goes into the other in the middle of a step
        touch = round(frames * (lands + (0.5 if s == "r" else 0.0))) % frames
        if s == "l":
            moved = first + there / 2 - (touch + length / 2)
        middle_down = sum(spots[(first + j) % frames][0] for j in range(there)) / there
        aside_down = sum(spots[(first + j) % frames][1] for j in range(there)) / there
        native = max(max(abs(spots[(first + j) % frames][0] - middle_down) for j in range(there)), 0.05)
        grow = min(max(half / native, 0.5), 2.2)
        base = Vector((rest.x * 1.05, rest.y, 0)) + way * middle_down * 0.3 + across * aside_down * 0.7
        track = [None] * frames
        for j in range(frames):
            i = (touch + j) % frames
            if j < length:
                u = j / (length - 1)
                _, foot = seen(first + u * (there - 1))
                yaw = turn_z(yaw_of(foot))
                # ahead he pushes with the point of the boot in the end, and going back he comes down over it
                push = motion.ease(0.55, 1.0, u) * (0.45 + 0.55 * max(forward, 0.0)) if forward > -0.5 else 0.0
                lands_on = (1 - motion.ease(0.0, 0.40, u)) * max(-forward, 0.0) + (1 - motion.ease(0.0, 0.3, u)) * 0.3 * (1 - abs(forward))
                foot = yaw @ motion.rot(-(30.0 if gait == "run" else 20.0) * max(push, lands_on * 0.7))
                edge = Vector((0, motion.BALL, -high))
                spot = base + way * (half - pace * j)
                ankle = Vector((spot.x, spot.y, high)) + yaw @ edge - foot @ edge
                track[i] = (ankle, foot)
                if j == length - 1:
                    left = (ankle, foot)
                if j == 0:
                    lands_at = (ankle, foot)
        for j in range(length, frames):
            # through the air: the shape of the movement, tied to where the foot left and to where it lands
            u = (j - length + 1) / (frames - length + 1)
            (along, aside, z), foot = seen(first + there - 1 + u * (frames - there + 1))
            start, stop = spots[(first + there - 1) % frames][0], spots[first][0]
            shape = along - (start + (stop - start) * u)
            e = u + (motion.ease(0, 1, u) - u) * 0.75
            flat = left[0].lerp(lands_at[0], e)
            arch = math.sin(math.pi * u)
            at = flat + way * shape * 0.35 + across * (aside - aside_down) * 0.6 * arch
            at.z = flat.z + max(max(z - floor, 0.0) * lift, 0.10 * lift * arch) * min(1.0, 3.2 * min(u, 1 - u))
            q = left[1].to_quaternion().slerp(foot.to_quaternion(), motion.ease(0, 0.35, u)).slerp(lands_at[1].to_quaternion(), motion.ease(0.6, 1.0, u))
            foot = q.to_matrix()
            lowest = min(e.z for e in library.edges(at, foot, high))
            if lowest < 0.012:
                at.z += 0.012 - lowest
            track[(touch + j) % frames] = (at, foot)
        feet[s] = track
    # the body goes with the left foot
    shift = lambda i: raw_at(raw, i + moved)
    raw = [shift(i) for i in range(frames)]
    mover.short = []
    out = []
    calm = (guard["hips"] @ guard["spine"]).to_quaternion()
    look = (guard["hips"] @ guard["spine"] @ guard["head"]).to_quaternion()
    # a little into the way that he goes
    lean = Matrix.Rotation(math.radians(5.0 if gait == "run" else 2.0) * (0.4 if math.cos(math.radians(degrees)) < -0.5 else 1.0), 3, Vector((-way.y, way.x, 0)))
    bob = [p.base.z - hips_low for p in raw]
    aside_of = [p.base.x for p in raw]
    aside_mean = sum(aside_of) / frames
    for i, p in enumerate(raw):
        hips = p.hips.to_matrix()
        if gait == "walk":
            hips = turn_z(yaw_of(hips) * 0.55)
        base = mover.at["hips"] + Vector(((p.base.x - aside_mean) * sway, 0.0, bob[i] * sway - SINK[gait]))
        swing = Quaternion().slerp(p.chest @ chest_mean.inverted(), 0.42 * sway)
        chest = lean @ swing.to_matrix() @ calm.to_matrix()
        head = (Quaternion().slerp(p.chest @ chest_mean.inverted(), 0.12 * sway) @ look).to_matrix()
        front = turn_z(yaw_of(hips) * 0.8)
        turned = {}
        for s, side in (("r", 1), ("l", -1)):
            toe = turn_z((yaw_of(feet[s][i][1]) + yaw_of(hips)) / 2 - 6 * side) @ Vector((0, 1, 0))
            turned["leg_" + s], turned["shin_" + s] = mover.leg(s, hips, base, feet[s][i][0], toe)
            turned["foot_" + s] = feet[s][i][1]
        world = {"root": motion.IDENTITY, "hips": hips, "spine": chest, "head": head, **turned}
        place = base + hips @ (mover.at["spine"] - mover.at["hips"])
        # the fists hang on the chest and come after it
        late = [bob[(i - d) % frames] for d in (3, 4, 5)]
        off = Vector((-(aside_of[(i - 4) % frames] - aside_mean) * 0.5, 0.0, (sum(late) / 3 - bob[i]) * 0.9)) * sway
        arms, held = hang(mover, chest, place, guard, grip, off)
        world.update(arms)
        # the cloth rests on the legs, and stays a little behind when he goes to a side
        cloth = mover.dress({}, world, hips)
        for name in mover.chains:
            cloth[name + "_0"] = motion.rot(0, (9.0 if gait == "run" else 4.0) * way.x) @ cloth[name + "_0"]
        out.append((world, base - mover.at["hips"], held, cloth))
    print("STRAFE %s %3d: %.1f m/s, steps of %.2f m, leg short in %d places, worst %.3f m" % (gait, degrees, speed, half * 2, len(mover.short), max(mover.short, default=0.0)))
    return out


def raw_at(raw, at):
    i, part = math.floor(at), at - math.floor(at)
    return raw[i % len(raw)].to(raw[(i + 1) % len(raw)], part)


def hang(mover, chest, place, guard, grip, off):
    """The arms of the guard on this chest, with the two fists and the sword moved together."""
    at, turns = mover.at, {}
    spots = {}
    for s in "lr":
        parent, spot = chest, place
        for name, before in (("arm_", "spine"), ("fore_", "arm_"), ("hand_", "fore_")):
            bone = name + s
            up = before if before == "spine" else before + s
            spot = spot + parent @ (at[bone] - at[up])
            parent = parent @ guard[bone]
            turns[bone], spots[bone] = parent, spot
    turns["grip_r"] = turns["hand_r"] @ guard["grip_r"]
    for s in "lr":
        shoulder, elbow, wrist = (spots[n + s].copy() for n in ("arm_", "fore_", "hand_"))
        goal = wrist + off
        a, b = (elbow - shoulder).length, (wrist - elbow).length
        way = goal - shoulder
        far = min(way.length, (a + b) * 0.998)
        way.normalize()
        pole = (elbow - shoulder) - way * (elbow - shoulder).dot(way)
        pole.normalize()
        along = (a * a - b * b + far * far) / (2 * far)
        joint = shoulder + way * along + pole * math.sqrt(max(a * a - along * along, 0.0))
        end = shoulder + way * far
        turns["arm_" + s] = (elbow - shoulder).rotation_difference(joint - shoulder).to_matrix() @ turns["arm_" + s]
        turns["fore_" + s] = (wrist - elbow).rotation_difference(end - joint).to_matrix() @ turns["fore_" + s]
    return turns, grip


def bake(arm, name, rows, loops=True):
    """A loop ends with its own first frame."""
    parent = {b.name: b.parent.name if b.parent else None for b in arm.data.bones}
    action = bpy.data.actions.new(name)
    action.use_fake_user = True
    arm.animation_data.action = action
    last = {}
    for frame in range(len(rows) + loops):
        world, shift, held, cloth = rows[frame % len(rows)]
        for bone in arm.pose.bones:
            rest = bone.bone.matrix_local.to_3x3()
            local = motion.IDENTITY
            if bone.name in world and parent[bone.name]:
                local = world[parent[bone.name]].transposed() @ world[bone.name]
            local = cloth.get(bone.name, local)
            quat = (rest.inverted() @ local @ rest).to_quaternion()
            if bone.name in last and last[bone.name].dot(quat) < 0:
                quat.negate()
            last[bone.name] = quat
            bone.rotation_quaternion = quat
            bone.location = rest.inverted() @ (shift if bone.name == "hips" else held if bone.name == "grip_r" else Vector())
            bone.keyframe_insert("rotation_quaternion", frame=frame)
            bone.keyframe_insert("location", frame=frame)
    if arm.animation_data.action_slot is None and action.slots:
        arm.animation_data.action_slot = action.slots[0]
    return action


def clean_rig(mover):
    """The same bones, each one straight up, so that the turns in the file are the ones that the game knows."""
    names = list(mover.at)
    data = bpy.data.armatures.new("Rig")
    arm = bpy.data.objects.new("Rig", data)
    bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for name in names:
        bone = data.edit_bones.new(name)
        bone.head = mover.at[name]
        bone.tail = mover.at[name] + Vector((0, 0, 0.12))
    for name in names:
        if mover.parent[name]:
            data.edit_bones[name].parent = data.edit_bones[mover.parent[name]]
    bpy.ops.object.mode_set(mode="OBJECT")
    for bone in arm.pose.bones:
        bone.rotation_mode = "QUATERNION"
    arm.animation_data_create()
    mesh = bpy.data.meshes.new("Tie")
    mesh.from_pydata([(0, 0, 0), (0.001, 0, 0), (0, 0.001, 0)], [], [(0, 1, 2)])
    tie = bpy.data.objects.new("Tie", mesh)
    bpy.context.collection.objects.link(tie)
    for name in names:
        tie.vertex_groups.new(name=name).add([0, 1, 2], 1.0 if name == "root" else 0.0, "REPLACE")
    tie.parent = arm
    tie.modifiers.new("Armature", "ARMATURE").object = arm
    return arm


def sheet(arm, made, target):
    """Eight moments of each clip, seen from ahead and a little to the side."""
    aside = len(made) < 5
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x, scene.render.resolution_y = 150, 200
    camera = bpy.data.objects.new("Eye", bpy.data.cameras.new("Eye"))
    scene.collection.objects.link(camera)
    camera.data.lens = 118
    camera.location = Vector((6.2, 2.4, 1.5)) if aside else Vector((2.4, 6.2, 1.5))
    if aside:
        camera.data.lens = 88
        scene.render.resolution_x = 220
    camera.rotation_euler = (Vector((0, -0.3 if aside else 0, 0.85 if aside else 0.98)) - camera.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = camera
    import numpy as np
    rows = []
    for name, action, frames in made:
        arm.animation_data.action = action
        arm.animation_data.action_slot = action.slots[0]
        tiles = []
        for k in range(8):
            scene.frame_set(round(k * frames / (7 if aside else 8)))
            scene.render.filepath = os.path.join(bpy.app.tempdir, "tile.png")
            bpy.ops.render.render(write_still=True)
            image = bpy.data.images.load(scene.render.filepath)
            tiles.append(np.array(image.pixels[:]).reshape(200, scene.render.resolution_x, 4))
            bpy.data.images.remove(image)
        rows.append(np.concatenate(tiles, 1))
    whole = np.concatenate(rows[::-1], 0)
    out = bpy.data.images.new("Sheet", whole.shape[1], whole.shape[0])
    out.pixels = whole.astype(np.float32).ravel()
    out.filepath_raw, out.file_format = target, "PNG"
    out.save()
    print("STRAFE sheet", target)


def main():
    words = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = 60
    bpy.ops.import_scene.gltf(filepath=HERO)
    hero = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    for bone in hero.pose.bones:
        bone.rotation_mode = "QUATERNION"
    mover = monsters.Beast(hero)
    mover.chains = make_models.hero_skirt()[0]
    guard, grip = guard_of()
    takes = {str(n): library.fit(read.take(n), mover) for n in (6, 10)}
    loops = {}
    for name, degrees in (("10", 45), ("6", 135)):
        loops[name] = Loop(takes[name], degrees, mover.high)
        loops["-" + name] = Loop(library.mirrored(takes[name]), 360 - degrees, mover.high)
    rig = hero if words else clean_rig(mover)
    if words:
        for old in list(bpy.data.actions):
            bpy.data.actions.remove(old)
        hero.animation_data_create()
    made = []
    for gait in GAITS:
        for key, (degrees, shares) in WAYS.items():
            rows = course(mover, loops, degrees, shares, gait, guard, grip)
            made.append(("%s_%s" % (gait, key), bake(rig, "%s_%s" % (gait, key), rows), len(rows)))
    if words:
        sheet(hero, made[:7] if len(words) < 2 else made[7:], words[0])
        return
    for o in [o for o in bpy.data.objects if o != rig and o.name != "Tie"]:
        bpy.data.objects.remove(o)
    for action in [a for a in bpy.data.actions if a not in [m[1] for m in made]]:
        bpy.data.actions.remove(action)
    rig.animation_data.action = None
    bpy.context.scene.frame_end = max(m[2] for m in made)
    bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "assets", "models", "strafe.glb"), export_format="GLB", export_yup=True, export_animations=True,
                              export_animation_mode="ACTIONS", export_force_sampling=True, export_optimize_animation_size=False, export_skins=True)


if __name__ == "__main__":
    main()
