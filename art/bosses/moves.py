"""From a movement of Tripo (take.Take) to the bones of a boss: turns away from the rest pose for each bone, and the place of the hips."""
import numpy as np
from mesh import smooth, step
from rig import between, mats, mix, quats, turn, unit

FLIP = np.diag([-1.0, 1, 1])
MAP = {"hips": "Hips", "spine": "Spine1", "spine2": "Spine2", "chest": "Chest", "neck": "Neck2", "head": "Head"}
for t, s in (("l", "Left"), ("r", "Right")):
    MAP.update({"clav_" + t: s + "Shoulder", "arm_" + t: s + "Arm", "fore_" + t: s + "ForeArm", "hand_" + t: s + "Hand",
                "leg_" + t: s + "Leg", "shin_" + t: s + "Shin", "foot_" + t: s + "Foot", "toe_" + t: s + "ToeBase"})
LIMBS = ("arm", "fore", "hand", "leg", "shin")


def swap(b):
    return b[:-1] + {"l": "r", "r": "l"}[b[-1]] if b[-2:] in ("_l", "_r") else b


class Move:
    """turns {bone: frames x 3 x 3} and hips (frames x 3, measured in legs of the Tripo skeleton, floor at 0)."""

    def __init__(self, turns, hips):
        self.turns, self.hips = turns, hips

    def __len__(self):
        return len(self.hips)

    def yaw(self, degrees):
        w = turn((0, 0, 1), degrees)
        return Move({k: w @ v for k, v in self.turns.items()}, self.hips @ w.T)

    def facing(self):
        """Where hips and chest look on average, in degrees away from ahead."""
        d = -(self.turns["hips"][:, :, 1] + self.turns["chest"][:, :, 1]).mean(0)
        return np.degrees(np.arctan2(d[0], -d[1]))

    def calm(self, bone, k):
        """Takes away part of the turn of one bone, the others keep theirs."""
        out = dict(self.turns); out[bone] = mix(out[bone], np.eye(3), k)
        return Move(out, self.hips)

    def carry(self, other, frame, bones):
        """These bones hold the pose they have in one frame of another movement and go along with the chest."""
        chest = self.turns["chest"] @ np.swapaxes(self.turns["chest"][:1], 1, 2)
        out = dict(self.turns)
        for b in bones:
            out[b] = chest @ other.turns[b][frame]
        return Move(out, self.hips)

    def cut(self, a, b):
        return Move({k: v[a:b + 1].copy() for k, v in self.turns.items()}, self.hips[a:b + 1].copy())

    def mirror(self):
        return Move({swap(k): FLIP @ v @ FLIP for k, v in self.turns.items()}, self.hips * [-1, 1, 1])

    def time(self, at):
        """Plays the frames at (they may fall between two)."""
        at = np.clip(np.asarray(at, float), 0, len(self) - 1); i = np.minimum(at.astype(int), len(self) - 2); f = at - i
        return Move({k: mats(q[i] * (1 - f[:, None]) + q[i + 1] * f[:, None]) for k, q in ((k, quats(v)) for k, v in self.turns.items())},
                    self.hips[i] * (1 - f[:, None]) + self.hips[i + 1] * f[:, None])

    def blend(self, other, t, bones=None, hips=True):
        """t: 0 stays, 1 becomes the other, one number or one for each frame."""
        n = len(self); t = np.broadcast_to(np.asarray(t, float), (n,))
        out = {k: (mix(v, other.turns[k], t) if bones is None or k in bones else v.copy()) for k, v in self.turns.items()}
        return Move(out, self.hips * (1 - t[:, None]) + other.hips * t[:, None] if hips else self.hips.copy())

    def hold(self, n):
        return Move({k: np.repeat(v[:1], n, 0) for k, v in self.turns.items()}, np.repeat(self.hips[:1], n, 0))

    def join(self, other, over):
        """Continues with the other, crossing during some frames. The other starts where this one is standing."""
        n = len(self); a = self.cut(0, n - over - 1)
        o = Move(other.turns, other.hips + (self.hips[n - over] - other.hips[0]) * [1, 1, 0])
        w = smooth(np.arange(over), -1, over)
        mid = self.cut(n - over, n - 1).blend(o.cut(0, over - 1), w)
        end = o.cut(over, len(o) - 1)
        return Move({k: np.concatenate([a.turns[k], mid.turns[k], end.turns[k]]) for k in a.turns}, np.concatenate([a.hips, mid.hips, end.hips]))

    def circle(self, over):
        """The end runs into the beginning: the last frame is the first again. Gives also how far a turn walks."""
        n = len(self) - over
        body = self.cut(0, n - 1); tail = self.cut(n, n + over - 1)
        go = (self.hips[n] - self.hips[0]) * [1, 1, 0]
        w = 1 - smooth(np.arange(over), -1, over)
        first = Move(tail.turns, tail.hips - go)
        head = body.cut(0, over - 1).blend(first, w)
        turns = {k: np.concatenate([head.turns[k], body.turns[k][over:], head.turns[k][:1]]) for k in body.turns}
        return Move(turns, np.concatenate([head.hips, body.hips[over:], head.hips[:1] + go])), go


def read(take, a=0, b=None):
    b = take.frames if b is None else b
    turns = {k: take.turns[v][a:b + 1] for k, v in MAP.items()}
    # half of the neck in each of its bones is one bone here
    turns["neck"] = mix(take.turns["Neck1"][a:b + 1], take.turns["Neck2"][a:b + 1], .5)
    hips = take.places["Hips"][a:b + 1] / take.leg
    return Move(turns, hips - [hips[0, 0], hips[0, 1], 0])


def limb_rest(rig, take):
    """For each limb bone, the turn from its rest here to the T pose of Tripo."""
    out = {}
    kids = {"arm": "ForeArm", "fore": "Hand", "hand": "HandMiddleEnd", "leg": "Shin", "shin": "Foot"}
    for t, s in (("l", "Left"), ("r", "Right")):
        for b in LIMBS:
            name = "%s_%s" % (b, t)
            theirs = take.rest[s + kids[b]] - take.rest[MAP[name]]
            out[name] = between(rig.tail[name] - rig.head[name], theirs)
    return out


def dress(rig, move, align, leg, soles, spine=None):
    """The move on the bones of this boss. align: limb_rest. leg: its leg in metres. soles: [(bone, point in the rest)].
    The feet decide the height: the lowest sole is on the floor whenever the source has a foot there."""
    G = {}
    for b, v in move.turns.items():
        if b in rig.names:
            G[b] = v @ align[b] if b in align else v.copy()
            if spine and b in spine:
                G[b] = v @ spine[b]
    hips = move.hips * leg
    return G, hips


def ground(rig, G, hips, soles, soft=9, share=None):
    """Lifts or lowers the hips so that the lowest sole touches the floor."""
    P = rig.solve(G, hips)
    low = np.min([(P[b] + G[b] @ (np.asarray(q) - rig.head[b]))[:, 2] for b, q in soles], 0)
    k = np.hanning(soft + 2)[1:-1]; k /= k.sum()
    pad = np.pad(low, soft // 2, mode="edge"); flat = np.convolve(pad, k, "valid")
    hips = hips.copy(); hips[:, 2] -= flat if share is None else flat * share
    return hips


def best_loop(move, a, b, shortest, longest, legs_only=True):
    """The two moments that look most alike, in pose and in speed: (start, length)."""
    keys = [k for k in ("hips", "leg_l", "leg_r", "shin_l", "shin_r", "spine", "chest") if k in move.turns]
    m = np.stack([move.turns[k] for k in keys], 1).reshape(len(move), -1)
    best = (9e9, 0, 0)
    for i in range(a, b - shortest):
        for n in range(shortest, min(longest, b - i - 3) + 1):
            far = sum(np.abs(m[i + d] - m[i + n + d]).sum() for d in (0, 3))
            if far < best[0]:
                best = (far, i, n)
    return best


def hold_weapon(rig, G, t, blade, wrist=34, share=.45, most=74, forward=(0, -1, 0), roll=None):
    """The hand closes on the handle and looks for the direction of the blade: first the wrist, then the handle inside the hand.
    blade: wanted directions, one for each frame. In the rest pose the blade is along `forward`."""
    n = len(G["fore_" + t])
    want = unit(np.broadcast_to(np.asarray(blade, float), (n, 3)))
    base = G["fore_" + t] if roll is None else roll @ G["fore_" + t]
    nat = base @ np.asarray(forward, float)
    ang = np.degrees(np.arccos(np.clip((nat * want).sum(1), -1, 1)))
    full = between(nat, want)
    I = np.tile(np.eye(3), (n, 1, 1))
    a = np.minimum(ang * share, wrist)
    G["hand_" + t] = mix(I, full, a / np.maximum(ang, 1e-3)) @ base
    now = G["hand_" + t] @ np.asarray(forward, float)
    left = np.degrees(np.arccos(np.clip((now * want).sum(1), -1, 1)))
    G["prop_" + t] = mix(I, between(now, want), np.minimum(left, most) / np.maximum(left, 1e-3)) @ G["hand_" + t]
    return left - np.minimum(left, most)


def clear_arm(rig, G, hips, t, sign, wide, deep, low, high, bones=("arm", "fore")):
    """Opens the arm just enough for forearm and hand to pass outside the hips (an ellipse, half sizes in metres, between two heights
    measured from the hips). Soft in time, so that it never jumps."""
    names = [b + "_" + t for b in bones]
    P = rig.solve(dict(G), hips); n = len(hips)
    s = P[names[0]]; own = G["hips"]
    pts = np.stack([P["fore_" + t] * (1 - k) + P["hand_" + t] * k for k in (.5, .75, 1.0)] + [rig.end(G, P, "hand_" + t)], 1)
    need = np.zeros(n)
    for a in range(0, 46):
        w = own @ turn((0, 1, 0), -a * sign) @ np.swapaxes(own, 1, 2)
        q = s[:, None] + np.einsum("fij,fkj->fki", w, pts - s[:, None])
        q = np.einsum("fji,fkj->fki", own, q - P["hips"][:, None])
        inside = ((q[..., 0] / wide) ** 2 + (q[..., 1] / deep) ** 2 < 1) & (q[..., 2] > low) & (q[..., 2] < high)
        need = np.where(inside.any(1), a + 1, need)
    top = np.max(np.stack([np.roll(np.pad(need, 12, mode="edge"), k) for k in range(-8, 9)]), 0)
    k = np.hanning(15)[1:-1]; k /= k.sum()
    soft = np.convolve(top, k, "same")[12:-12]
    w = own @ turn((0, 1, 0), -soft * sign) @ np.swapaxes(own, 1, 2)
    for b in names:
        G[b] = w @ G[b]
    return soft


def forearm_roll(rig, G, t, blade, forward=(0, -1, 0), most=115, soft=11):
    """The forearm turns around itself, as a real one does, so that the hand finds the direction of the blade without bending the wrist too much.
    Turns the forearm by a half and gives the whole turn for the hand."""
    f = "fore_" + t; n = len(G[f]); want = unit(np.broadcast_to(np.asarray(blade, float), (n, 3)))
    axis = unit(G[f] @ (rig.head["hand_" + t] - rig.head[f])); nat = G[f] @ np.asarray(forward, float)
    flat = lambda v: v - axis * (v * axis).sum(1, keepdims=True)
    a, b = flat(nat), flat(want); size = np.linalg.norm(b, axis=1)
    ang = np.arctan2((np.cross(a, b) * axis).sum(1), (a * b).sum(1))
    # where the blade goes along the arm the roll means nothing: the neighbours decide
    w = smooth(size, .15, .5) + 1e-3; k = np.hanning(soft + 2)[1:-1]
    c = np.convolve(np.pad(np.exp(1j * ang) * w, soft // 2, mode="edge"), k, "valid")
    ang = np.degrees(np.unwrap(np.angle(c))); ang = np.clip(ang - 360 * np.round(ang[0] / 360), -most, most)
    G_roll = np.stack([turn(x, d) for x, d in zip(axis, ang * .5)])
    G[f] = G_roll @ G[f]
    return G_roll, ang
