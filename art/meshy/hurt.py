"""Struck from ahead, struck from behind and a fall on the back, from the movements 178, 416 and 189 of Meshy. The first two keep the two
fists on the sword: the hips and the trunk get the blow at once and hard, the fists come after it, and he goes back to the approved guard
(clip "idle"). In the fall the arms are the ones of the movement, that let go of the guard. Nothing of hero.glb changes.
blender -b --factory-startup --python art/meshy/hurt.py -- sheet.png          a picture of every clip
blender -b --factory-startup --python art/meshy/hurt.py                       writes assets/models/hurt.glb"""
import math, os, sys
import bpy
from mathutils import Matrix, Quaternion, Vector
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.dirname(HERE)]
import library, make_models, monsters, motion, guard_ahead, read, strafe

# clip: movement, degrees that make him look ahead, [(tick here, frame there)], how much more the trunk bends, tick in which he starts to get back
STRUCK = {"hurt_front": (178, 58, [(0, 3), (5, 19), (12, 38), (22, 52), (36, 88)], 1.9, 17),
          "hurt_back": (416, 2, [(0, 2), (5, 15), (11, 23), (20, 34), (36, 44)], 0.85, 17)}
FALL = (189, 3, [(0, 21), (5, 29), (14, 42), (24, 56), (31, 66), (37, 75), (43, 84), (52, 93)])
FIST = 4
# metres that the armour, thicker than the body of the movement, keeps him over the floor when he falls, by tick
THICK = [(0, 0), (25, 0), (31, 0.09), (36, 0.17), (42, 0.14), (52, 0.135)]
# degrees that the blow bends the trunk over itself and turns it, by tick: the movement alone is too soft for a heavy blow from ahead
FOLD = {"hurt_front": ([(0, 0), (4, -30), (9, -24), (17, -8), (26, 0), (36, 0)], [(0, 0), (4, 20), (10, 13), (20, 3), (28, 0), (36, 0)])}


def guard_legs():
    """The hips and the feet of the guard: (turn and place of the hips, {side: (ankle, turn)}, {side: way of the knee})."""
    model = guard_ahead.Model(strafe.HERO)
    clip = guard_ahead.Clip(model, next(a for a in model.json["animations"] if a["name"] == "idle"))
    spot = lambda v: Vector((v[0], -v[2], v[1]))
    turn = lambda name: (lambda q: Quaternion((q.w, q.x, -q.z, q.y)).to_matrix())(clip.value(model.name[name], "rotation", 0.0))
    away = lambda name: spot(model.nodes[model.name[name]].get("translation", (0, 0, 0)))
    root = away("root")
    hips, place = turn("hips"), root + spot(clip.value(model.name["hips"], "translation", 0.0))
    feet, knees = {}, {}
    for s in "rl":
        thigh = hips @ turn("leg_" + s)
        shin = thigh @ turn("shin_" + s)
        hip = place + hips @ away("leg_" + s)
        knee = hip + thigh @ away("shin_" + s)
        ankle = knee + shin @ away("foot_" + s)
        feet[s] = (ankle, shin @ turn("foot_" + s))
        knees[s] = bend(hip, knee, ankle)
    return hips, place, feet, knees


def bend(hip, knee, ankle):
    way = (ankle - hip).normalized()
    out = (knee - hip) - way * (knee - hip).dot(way)
    return out.normalized() if out.length > 0.02 else Vector((0, 1, 0))


def more(q, much):
    """The same turn, much times as big."""
    q = q if q.w >= 0 else -q
    axis, angle = q.to_axis_angle()
    return Quaternion(axis, angle * much)


def course(mover, take, spin, beats, much, leave, guard, grip, legs, fold=None):
    whole = motion.rot(0, 0, spin).to_quaternion()
    length = beats[-1][0]
    g_hips, g_place, g_feet, g_knees = legs
    calm = {"chest": (g_hips @ guard["spine"]).to_quaternion(), "head": (g_hips @ guard["spine"] @ guard["head"]).to_quaternion(), "hips": g_hips.to_quaternion()}
    falls = leave is None
    there = [motion.through(beats, f) for f in range(length + 1)]
    now = [library.moment(take, at) for at in there]
    first = now[0]
    place = lambda n, f: whole.to_matrix() @ take.place(n, there[f])
    turned = lambda q: whole @ q
    hips0 = place("hips", 0)
    out, places, chests, heights = [], [], [], []
    for f in range(length + 1):
        share = motion.ease(0, 3, f) * (1.0 if falls else 1 - motion.ease(leave, length, f))
        n = now[f]
        delta = lambda a, b: turned(a) @ turned(b).inverted()
        if falls:
            chest, hips, head = turned(n.chest), turned(n.hips), turned(n.head)
            got = motion.ease(0, 9, f)
            chest, hips, head = calm["chest"].slerp(chest, got), calm["hips"].slerp(hips, got), calm["head"].slerp(head, got)
        else:
            chest = more(delta(n.chest, first.chest), much * share) @ calm["chest"]
            hips = more(delta(n.hips, first.hips), min(much, 1.2) * share) @ calm["hips"]
            # the head stays behind in the first ticks and then goes with the trunk
            late = now[max(f - 3, 0)]
            head = more(delta(late.chest, first.chest), much * share * 0.75) @ calm["head"]
        if fold:
            bent, side = (motion.through(row, f) for row in fold)
            after = motion.through(fold[0], max(f - 3, 0))
            chest = motion.rot(bent, 0, side).to_quaternion() @ chest
            head = motion.rot(after * 0.8, 0, side * 0.5).to_quaternion() @ head
            hips = motion.rot(-bent * 0.25, 0, side * 0.4).to_quaternion() @ hips
        here = place("hips", f)
        gone = Vector((here.x - hips0.x, here.y - hips0.y, 0))
        drop = here.z - hips0.z
        base = g_place + (Vector((0, 0, drop)) + gone if falls else Vector((0, -0.10 if fold else 0.0, min(drop, 0.02) * 1.4 - (0.09 if fold else 0.05))) * share)
        if falls:
            base.z += motion.through(THICK, f)
        feet, knees = {}, {}
        for s in "rl":
            turn = turned(n.feet[s][1])
            # under the body: the game carries him back
            spot = whole.to_matrix() @ (Vector(n.feet[s][0]) + take.rest["foot_" + s]) + (g_place - hips0).to_2d().to_3d() - (Vector() if falls else gone)
            spot.z = max(spot.z, mover.high if not falls else 0.05)
            held = motion.ease(0, 8, f) if falls else share
            feet[s] = (g_feet[s][0].lerp(spot, held), g_feet[s][1].to_quaternion().slerp(turn, held).to_matrix())
            if not falls:
                feet[s][0].z += 0.05 * math.sin(math.pi * min(max((f - (leave if s == "l" else leave + 7)) / 10.0, 0.0), 1.0))
            way = bend(place("hip_" + s, f), place("knee_" + s, f), place("foot_" + s, f))
            knees[s] = g_knees[s].lerp(way, held).normalized()
            lowest = min(e.z for e in library.edges(feet[s][0], feet[s][1], mover.high))
            if lowest < 0.0:
                feet[s][0].z -= lowest
        # the movement has moments in the air, but he has no strength to jump: one foot stays on the floor, and lying down the two do
        under = {s: min(e.z for e in library.edges(feet[s][0], feet[s][1], mover.high)) for s in "rl"}
        lies = motion.ease(28, 42, f) if falls else 0.0
        for s in "rl":
            feet[s][0].z -= min(under.values()) + (under[s] - min(under.values())) * lies
        chest, hips, head = chest.to_matrix(), hips.to_matrix(), head.to_matrix()
        world = {"root": motion.IDENTITY, "hips": hips, "spine": chest, "head": head}
        for s in "rl":
            world["leg_" + s], world["shin_" + s] = mover.leg(s, hips, base, feet[s][0], knees[s])
            world["foot_" + s] = feet[s][1]
        at = base + hips @ (mover.at["spine"] - mover.at["hips"])
        places.append(at)
        chests.append(chest)
        # the fists weigh: they stay where they were for some ticks
        old = max(f - FIST, 0)
        tip = Vector((0, 0.42, -0.12))
        off = ((places[old] + chests[old] @ tip) - (at + chest @ tip)) * 0.75
        if off.length > 0.16:
            off = off.normalized() * 0.16
        arms, held_grip = strafe.hang(mover, chest, at, guard, grip, off)
        if falls:
            loose = motion.ease(3, 15, f)
            free = {name: turned(q) for name, q in n.limbs.items()}
            for s in "rl":
                for part in ("arm_", "fore_", "hand_"):
                    arms[part + s] = arms[part + s].to_quaternion().slerp(free[part + s] if part + s in free else free["fore_" + s], loose).to_matrix()
            # the arm of the sword comes down with the weight of it until the fist is on the floor
            shoulder = at + chest @ (mover.at["arm_r"] - mover.at["spine"])
            fist = shoulder + arms["arm_r"] @ (mover.at["fore_r"] - mover.at["arm_r"]) + arms["fore_r"] @ (mover.at["hand_r"] - mover.at["fore_r"])
            goal = Vector((fist.x, fist.y, fist.z + (0.07 - fist.z) * lies))
            down = Quaternion().slerp((fist - shoulder).rotation_difference(goal - shoulder), 1.0).to_matrix()
            for part in ("arm_r", "fore_r", "hand_r"):
                arms[part] = down @ arms[part]
            # the sword opens from the forearm and ends lying beside him
            hold = arms["hand_r"] @ guard["grip_r"]
            flat = flat_blade(arms["fore_r"], mover)
            arms["grip_r"] = hold.to_quaternion().slerp(flat.to_quaternion(), motion.ease(12, 34, f)).to_matrix()
            fist = at
            for bone, up in (("arm_r", "spine"), ("fore_r", "arm_r"), ("hand_r", "fore_r"), ("grip_r", "hand_r")):
                fist = fist + (chest if up == "spine" else arms[up]) @ (mover.at[bone] - mover.at[up])
            if f in (0, 26, 38, length):
                print("HURT   tick %d: fist %.2f %.2f %.2f, blade to (%.2f %.2f %.2f)" % (f, *fist, *(arms["grip_r"] @ Vector((0, 1, 0)))))
        world.update(arms)
        cloth = mover.dress({}, world, hips)
        if falls:
            # lying down, the cloth in front rests on the thighs instead of pointing up
            thighs = [math.degrees(math.atan2(-(hips.transposed() @ world["leg_" + s])[1][2], (hips.transposed() @ world["leg_" + s])[2][2])) for s in "rl"]
            cloth["tabard"] = cloth["tabard"].to_quaternion().slerp(motion.rot(min(thighs) * 0.9 - 6).to_quaternion(), motion.ease(22, 38, f)).to_matrix()
        out.append((world, base - mover.at["hips"], held_grip, cloth))
        heights.append(min(min(e.z for e in library.edges(feet[s][0], feet[s][1], mover.high)) for s in "rl"))
    print("HURT   lower boot between %.3f and %.3f m from the floor" % (min(heights), max(heights)))
    return out


def under_floor(skins, graph):
    """The bones whose skin is more than 3 cm under the floor, and how many cm."""
    found = {}
    for o in skins:
        seen = o.evaluated_get(graph)
        mesh = seen.to_mesh()
        for v, rest in zip(mesh.vertices, o.data.vertices):
            high = (seen.matrix_world @ v.co).z
            if high < -0.03 and rest.groups:
                bone = o.vertex_groups[max(rest.groups, key=lambda g: g.weight).group].name
                found[bone] = min(found.get(bone, 0), round(high * 100))
        seen.to_mesh_clear()
    return found


def measure(hero, made):
    """How far the boots and the whole body are from the floor, in the skin itself."""
    import numpy as np
    scene = bpy.context.scene
    skins = [o for o in bpy.data.objects if o.type == "MESH" and o.find_armature() == hero]
    boots = {o.name: np.array([any(o.vertex_groups[g.group].name.startswith("foot_") and g.weight > 0.6 for g in v.groups) for v in o.data.vertices]) for o in skins}
    for name, action, last in made:
        hero.animation_data.action = action
        hero.animation_data.action_slot = action.slots[0]
        row = []
        for frame in range(0, last + 1, 3):
            scene.frame_set(frame)
            graph = bpy.context.evaluated_depsgraph_get()
            low = [9.0, 9.0]
            for o in skins:
                seen = o.evaluated_get(graph)
                mesh = seen.to_mesh()
                at = np.empty(len(mesh.vertices) * 3, dtype=np.float32)
                mesh.vertices.foreach_get("co", at)
                m = np.array(seen.matrix_world)
                high = at.reshape(-1, 3) @ m[2, :3] + m[2, 3]
                low[1] = min(low[1], float(high.min()))
                if boots[o.name].any():
                    low[0] = min(low[0], float(high[boots[o.name]].min()))
                seen.to_mesh_clear()
            if low[1] < -0.04 and frame % 9 == 0:
                print("HURT   %s %d, under the floor: %s" % (name, frame, under_floor(skins, graph)))
            row.append("%d:%+.0f/%+.0f" % (frame, low[0] * 100, low[1] * 100))
        print("HURT %s, cm from the floor (boots/body): %s" % (name, " ".join(row)))


def flat_blade(fore, mover):
    """The blade along the ground, to the side that the forearm points."""
    way = fore @ (mover.at["hand_r"] - mover.at["fore_r"])
    way.z = 0.0
    way = way.normalized() if way.length > 0.03 else Vector((1, 0, 0))
    up = Vector((0, 0, 1))
    # the blade is the y of the grip, as in library.aim()
    return library.aim(way, way.cross(up))


def main():
    words = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = 60
    bpy.ops.import_scene.gltf(filepath=strafe.HERO)
    hero = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    for bone in hero.pose.bones:
        bone.rotation_mode = "QUATERNION"
    mover = monsters.Beast(hero)
    mover.chains = make_models.hero_skirt()[0]
    mover.short = []
    guard, grip = strafe.guard_of()
    legs = guard_legs()
    print("HURT guard: hips %.2f %.2f %.2f" % tuple(legs[1]), {s: tuple(round(x, 2) for x in legs[2][s][0]) for s in "rl"})
    rig = hero if words else strafe.clean_rig(mover)
    if words:
        for old in list(bpy.data.actions):
            bpy.data.actions.remove(old)
        hero.animation_data_create()
    made = []
    plans = {**STRUCK, "death_back": (*FALL, 1.0, None)}
    for name, (number, spin, beats, much, leave) in plans.items():
        rows = course(mover, library.fit(read.take(number), mover), spin, beats, much, leave, guard, grip, legs, FOLD.get(name))
        made.append((name, strafe.bake(rig, name, rows, False), len(rows) - 1))
        print("HURT %s: %d ticks, leg short in %d places, worst %.3f" % (name, len(rows) - 1, len(mover.short), max(mover.short, default=0.0)))
        mover.short = []
    if words:
        measure(hero, made)
        strafe.sheet(hero, made, words[0])
        return
    for o in [o for o in bpy.data.objects if o != rig and o.name != "Tie"]:
        bpy.data.objects.remove(o)
    for action in [a for a in bpy.data.actions if a not in [m[1] for m in made]]:
        bpy.data.actions.remove(action)
    rig.animation_data.action = None
    bpy.context.scene.frame_end = max(m[2] for m in made)
    bpy.ops.export_scene.gltf(filepath=os.path.join(strafe.ROOT, "assets", "models", "hurt.glb"), export_format="GLB", export_yup=True, export_animations=True,
                              export_animation_mode="ACTIONS", export_force_sampling=True, export_optimize_animation_size=False, export_skins=True)


if __name__ == "__main__":
    main()
