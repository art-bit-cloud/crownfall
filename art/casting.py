"""How the Necromante rests on his staff and throws his magic with it. Only for him: art/library.py stays as the others use it.
The body and the arms come from the library of Tripo (art/tripo/casts_moves.glb); ours are the feet, the staff between the fingers and the time.
The staff is held STAFF metres over its end (the slide of the grip is in data/gear/staff.tres), so that it stands on the ground while he waits."""
import math

import numpy
from mathutils import Matrix, Quaternion, Vector

import library
import motion

# from the hand to the end of the staff that touches the ground
STAFF = 1.32
# the most that the forearm rolls to each side, and that the staff leans inside the fist with the wrist, in degrees
FOREARM = 72
WRIST = 42


def planted(ground, hand):
    """The staff with its end on a place of the ground, that goes through the hand: where the hand is and how the staff turns."""
    way = (hand - ground).normalized()
    return ground + way * STAFF, library.aim(way, Vector((1, 0, 0)))


# where the fist is from the shoulder when he stands, and where the elbow points then
REACH = Vector((0.15, 0.35, -0.25)).normalized()
RIBS = Vector((0.22, -0.40, -0.90))


def tuck(mover):
    """The elbow of the hand that holds the staff hangs beside the ribs, not open to the outside, in all his clips. It turns together with
    the arm: with the fist over the head it looks ahead, and there is no place in front of him where it jumps from one side to the other.
    And the end of the staff never goes under the ground."""
    hold = mover.hold
    ribs = (RIBS - REACH * RIBS.dot(REACH)).normalized()

    def closer(side, spine, chest, at, blade, elbow, *more):
        if side == "r":
            facing = motion.rot(0, 0, yaw_of(spine))
            shoulder = chest + spine @ (mover.at["arm_r"] - mover.at["spine"])
            way = facing.transposed() @ (at - shoulder).normalized()
            elbow = facing @ (REACH.rotation_difference(way) @ ribs)
            if at.z > 0.15:
                blade = grounded(blade, at.z)
        return hold(side, spine, chest, at, blade, elbow, *more)
    mover.hold = closer


def rest(mover, name, take, first, last, feet, around, ground, hand):
    """Standing with the weight on the staff. Its end never leaves its place: the hand goes with the breath and the staff leans with it.
    Twice in the loop the fingers let the staff turn a little and close again."""
    ground, hand = Vector(ground), Vector(hand)

    def led(share):
        air, slow = motion.wave(share, 0.30, 4), motion.wave(share, 0.12)
        at, blade = planted(ground, hand + Vector((0.016 * slow, 0.010 * air, 0.0)))
        turn = 7.0 * (motion.ease(0.30, 0.36, share) - motion.ease(0.74, 0.80, share))
        return {"blade_r": library.held(mover, mover.at["hips"], at, blade @ motion.rot(0, turn))}

    # the place of the hand is told from the hips, that move: apply() asks for it after the hips of each moment are known
    plain = library.apply

    def apply(mover, stance, feet, knees, arms=None):
        if arms and "blade_r" in arms:
            at, blade = library.placed(mover, mover.at["hips"], arms["blade_r"])
            arms = {**arms, "blade_r": library.held(mover, mover.at["hips"] + stance.base, at, blade)}
        return plain(mover, stance, feet, knees, arms)
    library.apply = apply
    try:
        stood = library.still(mover, name, take, first, last, feet, 60, around=around, led=led)
    finally:
        library.apply = plain
    stance, feet, knees, arms = stood
    at, blade = library.placed(mover, mover.at["hips"], arms["blade_r"])
    return stance, feet, knees, {"blade_r": library.held(mover, mover.at["hips"] + stance.base, at, blade)}


def yaw_of(turn):
    ahead = turn @ Vector((0, 1, 0))
    return math.degrees(math.atan2(-ahead.x, ahead.y))


def unwound(track):
    """Angles without the jump from 180 to -180."""
    out = [track[0]]
    for a in track[1:]:
        out.append(out[-1] + (a - out[-1] + 180) % 360 - 180)
    return out


def solved(mover, arms):
    """The roll of the upper arm and of the forearm along a whole blow, that the library does not tell. arms: [(way of the upper arm, way of the
    forearm, where the staff should point)] seen from the chest. Everything is chosen together: the shoulder and the forearm stay inside what a
    person can turn, nothing jumps from one frame to the next, and what is left goes to the staff, that never leaves the palm.
    Returns for each frame the turns, from the chest, of the upper arm, the forearm and the hand, and where the staff points."""
    frame = lambda down, across: Matrix((across, down, across.cross(down))).transposed()
    square = lambda v, to: (v - to * v.dot(to)).normalized()
    straight = lambda n: motion.STRAIGHT.get(n, motion.IDENTITY)
    up = (straight("arm_r") @ (mover.at["fore_r"] - mover.at["arm_r"])).normalized()
    down = (straight("fore_r") @ (mover.at["hand_r"] - mover.at["fore_r"])).normalized()
    side = Vector((1, 0, 0))
    states = [(swing, roll) for swing in range(-120, 121, 8) for roll in range(-FOREARM, FOREARM + 1, 6)]
    table = numpy.array(states, float)
    past = lambda a, low, high: max(0.0, a - high, low - a)
    costs, turns = [], []
    for first, second, points in arms:
        fold = first.cross(second)
        bent = min(1.0, fold.length / 0.5)
        fair = Vector((0, 0, -1)).rotation_difference(first)
        # the axis of the elbow when the shoulder does not roll: the forearm folds ahead
        plain = square(fair @ side, first)
        true = math.degrees(math.atan2(first.dot(plain.cross(fold)), plain.dot(fold))) if fold.length > 1e-3 else 0.0
        cost, turn = [], []
        reach = points - second * points.dot(second)
        for swing, roll in states:
            hinge = Matrix.Rotation(math.radians(swing), 3, first) @ plain
            axis = square(hinge, second)
            thumb = Matrix.Rotation(math.radians(roll), 3, second) @ axis.cross(second)
            off = (swing - true + 180) % 360 - 180
            miss = math.degrees(thumb.angle(reach)) if reach.length > 1e-3 else 0.0
            cost.append((off * bent / 12.0) ** 2 + (past(swing, -30, 65) / 20.0) ** 2 + (roll / 90.0) ** 2 + (miss * reach.length / 35.0) ** 2)
            turn.append((hinge, axis, thumb))
        costs.append(numpy.array(cost))
        turns.append(turn)
    step = ((table[:, None, :] - table[None, :, :]) / 13.0) ** 2
    step = step.sum(2)
    total, came = costs[0], []
    for cost in costs[1:]:
        ways = total[None, :] + step
        came.append(ways.argmin(1))
        total = ways.min(1) + cost
    path = [int(total.argmin())]
    for back in reversed(came):
        path.append(int(back[path[-1]]))
    path.reverse()
    out = []
    for i, (first, second, points) in enumerate(arms):
        # between the steps of the table the turns are smoothed
        swing, roll = (sum(w * table[path[min(max(i + j, 0), len(path) - 1)]][n] for j, w in ((-2, 0.1), (-1, 0.2), (0, 0.4), (1, 0.2), (2, 0.1))) for n in (0, 1))
        fair = Vector((0, 0, -1)).rotation_difference(first)
        hinge = Matrix.Rotation(math.radians(swing), 3, first) @ square(fair @ side, first)
        axis = square(hinge, second)
        thumb = Matrix.Rotation(math.radians(roll), 3, second) @ axis.cross(second)
        over = frame(first, hinge) @ frame(up, square(side, up)).transposed()
        under = frame(second, axis) @ frame(down, square(side, down)).transposed()
        points = thumb.slerp(points, min(1.0, math.radians(WRIST) / max(thumb.angle(points), 1e-4))).normalized()
        closed = Matrix((thumb.cross(-second), thumb, -second)).transposed()
        turned = (under.transposed() @ closed).to_quaternion()
        twist = 2 * math.atan2(Vector((turned.x, turned.y, turned.z)).dot(down), turned.w)
        twist = (twist + math.pi) % math.tau - math.pi
        under = under @ Matrix.Rotation(twist * 0.75, 3, down)
        closed = thumb.rotation_difference(points).to_matrix() @ closed
        print("INFO arm %2d: fold %3d, shoulder %4d, forearm %4d (%4d), staff off %3d" % (i, math.degrees(first.angle(second)), swing, roll, math.degrees(twist), math.degrees(points.angle(arms[i][2]))))
        out.append((over, under, closed, points))
    return out


def grounded(blade, high):
    """The staff leans as much as it needs for its end to stay over the ground. high: the height of the fist."""
    points, most = blade @ Vector((0, 1, 0)), high / STAFF
    if points.z <= most:
        return blade
    # A staff that only touches the ground stays as it is. The side to which it falls when it is upright comes little by little, with how
    # much it has to lean: all at once, the least error of the numbers makes it tremble in the hand while he rests on it.
    lean = math.sqrt(1 - most * most)
    aside = 0.1 * min(1.0, max(0.0, lean - math.hypot(points.x, points.y)) / 0.05)
    flat = Vector((points.x + aside, points.y, 0)).normalized()
    return points.rotation_difference(flat * lean + Vector((0, 0, most))).to_matrix() @ blade


def throw(mover, name, take, beats, shaft, stood, steps, hips, chest, travel, enter, leave, bow=(), gaze=0.7, free=0.0, hand=None, near=False, turn=0.0, calm=0.0):
    """A spell thrown with the whole movement of the library. beats: [(frame of ours, frame there)].
    shaft: [(frame, degrees that the point rises, past 90 it is behind the head, yaw to the left)].
    steps: {side: [(frame, x, y, turn, pitch, knee out, lift)]}, as motion.act() has them. hips and chest: how much of the turning there stays, to the right and to the left.
    travel: [(frame, metres to the side, ahead, down)] of the hips. bow: [(frame, degrees that the trunk leans ahead more)].
    free: how much the left arm opens at the elbow, from 0, as there, to 1, straight.
    hand: [(frame, x, y, z)], when the staff leads the right arm: where the fist is on the ground of the clip, or, with near, how far
    from the shoulder to the side and ahead. The body stays the one of the library.
    turn: degrees that the whole movement turns to face the enemy. calm: how much of the bending of the hips and of the trunk stays out.
    enter and leave: until when he comes from standing, and since when he goes back."""
    length = beats[-1][0]
    turned = {n: unwound([yaw_of(q) for q in take.turns[n]]) for n in ("hips", "spine")}
    along = lambda track, at: track[int(at)] + (track[min(int(at) + 1, len(track) - 1)] - track[int(at)]) * (at - int(at))
    about = lambda degrees: motion.rot(0, 0, degrees)
    stand, stand_feet, stand_knees, stand_arms = stood
    still_hand, still_blade = library.placed(mover, mover.at["hips"] + stand.base, stand_arms["blade_r"])
    resting = library.apply(mover, *stood)[0]

    def body(frame):
        at = motion.through(beats, frame)
        now = library.moment(take, at)
        whole = about(turn).to_quaternion()
        now.hips, now.chest = ((whole @ q).slerp(Quaternion(), calm) for q in (now.hips, now.chest))
        now.limbs = {n: whole @ q for n, q in now.limbs.items()}
        pull, wring = (a * (part[a > 0] - 1) for a, part in ((along(turned["hips"], at), hips), (along(turned["spine"], at), chest)))
        lean = motion.through(bow, frame) if bow else 0.0
        now.hips = about(pull).to_quaternion() @ now.hips
        tilt = motion.rot(-lean).to_quaternion() @ about(wring).to_quaternion()
        now.chest = tilt @ now.chest
        now.head = now.chest.slerp(Quaternion(), gaze)
        now.limbs = {n: tilt @ q for n, q in now.limbs.items()}
        now.limbs["fore_l"] = now.limbs["fore_l"].slerp(now.limbs["arm_l"], free)
        side, ahead, down = (motion.through([(key[0], key[i]) for key in travel], frame) for i in (1, 2, 3))
        now.base = Vector((side, ahead, -down))
        share = min(motion.ease(0, enter, frame), 1 - motion.ease(leave, length, frame))
        mixed = stand.to(library.Stance(now.hips, now.chest, now.head, {n: now.limbs[n] for n in stand.limbs}, now.base, stand.feet), share)
        base = mover.at["hips"] + mixed.base
        pitch, yaw = (motion.through([(key[0], key[i]) for key in shaft], frame) for i in (1, 2))
        blade = library.aim(about(yaw) @ motion.rot(pitch) @ Vector((0, 1, 0)), about(yaw) @ Vector((1, 0, 0)))
        blade = still_blade.to_quaternion().slerp(blade.to_quaternion(), share).to_matrix()
        feet, knees = {}, {}
        for s, keys in steps.items():
            x, y, way, tip, out, lift = (motion.curve([(key[0], key[i]) for key in keys], frame) for i in range(1, 7))
            feet[s] = mover.sole(x, y, tip, way, lift)
            knees[s] = out
        first, second = ((now.chest.inverted() @ (tilt @ (take.place(b, at) - take.place(a, at)))).normalized() for a, b in (("shoulder_r", "elbow_r"), ("elbow_r", "hand_r")))
        return mixed, feet, knees, share, blade, (first, second, mixed.chest.inverted() @ (blade @ Vector((0, 1, 0))))

    def led(frame):
        mixed, feet, knees, share, blade, _ = body(frame)
        base = mover.at["hips"] + mixed.base
        at = Vector([motion.curve([(key[0], key[i]) for key in hand], frame) for i in (1, 2, 3)])
        if near:
            shoulder = base + mixed.hips @ (mover.at["spine"] - mover.at["hips"]) + mixed.chest @ (mover.at["arm_r"] - mover.at["spine"])
            at += Vector((shoulder.x, shoulder.y, 0))
        at = still_hand.lerp(at, share)
        blade = grounded(blade, at.z)
        return library.apply(mover, mixed, feet, knees, {"blade_r": library.held(mover, base, library.within(mover, base, mixed, at, blade, "r"), blade)})
    if hand:
        mover.bake(name, length, led, False)
        return
    # the arm is the one of the library, whole: the rolls, the wrist and the staff answer to it
    found = solved(mover, [body(frame)[5] for frame in range(length + 1)])

    def poses(frame):
        mixed, feet, knees, share, blade, _ = body(frame)
        local, shift = library.apply(mover, mixed, feet, knees)
        blend = lambda a, b: a.to_quaternion().slerp(b.to_quaternion(), share).to_matrix()
        over, under, closed, points = found[round(frame)]
        arm, fore = blend(resting["arm_r"], over), blend(resting["fore_r"], over.transposed() @ under)
        hand = blend(resting["hand_r"], under.transposed() @ closed)
        # the staff keeps the side that it shows, and points where the fist says
        chest_now = mixed.chest.to_matrix()
        blade = library.aim(chest_now @ points, blade @ Vector((1, 0, 0)))
        grip = blend(resting["grip_r"], (chest_now @ closed).transposed() @ blade)
        # its end never goes under the ground: there the staff leans more inside the fist
        world, at = chest_now, mover.at["hips"] + mixed.base + mixed.hips.to_matrix() @ (mover.at["spine"] - mover.at["hips"])
        straight = lambda n: motion.STRAIGHT.get(n, motion.IDENTITY)
        at = at + world @ (mover.at["arm_r"] - mover.at["spine"])
        for n, turn, end in (("arm_r", arm, "fore_r"), ("fore_r", fore, "hand_r"), ("hand_r", hand, "grip_r")):
            world = world @ turn
            at = at + world @ straight(n) @ (mover.at[end] - mover.at[n])
        grip = world.transposed() @ grounded(world @ grip, at.z)
        local.update({"arm_r": arm, "fore_r": fore, "hand_r": hand, "grip_r": grip})
        return local, shift
    mover.bake(name, length, poses, False)
