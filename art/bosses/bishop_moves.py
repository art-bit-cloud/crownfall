"""The clips of the wax bishop, from the Tripo movement. By hand: only the hold of the staff and where its foot rests."""
import os
import numpy as np
from mesh import smooth
from moves import MAP, Move, best_loop, clear_arm, dress, ground, hold_weapon, limb_rest, read
from rig import cloth, mats, mix, quats, turn, unit
from take import Take
import bishop as body

HERE = os.path.dirname(os.path.abspath(__file__))
S = body.SIZE
SOLES = [(b + t, np.array((w * .064, y, .004)) * S) for t, w in (("_l", 1), ("_r", -1)) for b, y in (("foot", .02), ("toe", -.07))]
LEGS = [(a + t, b + t, ra * S, rb * S) for t in ("_l", "_r") for a, b, ra, rb in (("leg", "shin", .055, .05), ("shin", "foot", .05, .045))]
TRUNK = ("hips", "spine", "spine2", "chest", "neck", "head", "clav_l", "clav_r")


class Maker:
    def __init__(self, rig):
        self.rig = rig
        self.take = Take(os.path.join(HERE, "..", "tripo", "wax_bishop_moves_1.glb"))
        self.all = read(self.take)
        self.align = limb_rest(rig, self.take)
        # he already stands bent in the model: the pose of his rest in Tripo counts as zero
        self.zero = {}
        for b in TRUNK:
            q = quats(self.all.turns[b][90:240]).mean(0)
            self.zero[b] = mats(q[None])[0].T
        h = rig.head
        self.leg = np.linalg.norm(h["shin_l"] - h["leg_l"]) + np.linalg.norm(h["foot_l"] - h["shin_l"])
        self.done = {}

    def finish(self, name, move, foot, loop=False, go=None, bend=1.0, soft=9, free=1.0):
        """foot: gets the places of the hand and says where the foot of the staff is (z 0 is the floor)."""
        r = self.rig; n = len(move)
        G, hips = dress(r, move, self.align, self.leg, SOLES, self.zero)
        if bend != 1.0:
            for b in TRUNK[1:]:
                G[b] = mix(np.eye(3), G[b], bend)
        # the loose arm hangs a little ahead of its sleeve and away from the robe, as in the drawing
        free = np.broadcast_to(free, n)
        for b, ahead, out in (("arm_l", 6, 8), ("fore_l", 26, 10), ("hand_l", 16, 6)):
            G[b] = turn((0, 1, 0), -out * free) @ turn((1, 0, 0), -ahead * free) @ G[b]
        hips = hips + [r.head["hips"][0], r.head["hips"][1], 0]
        hips = ground(r, G, hips, SOLES, soft)
        wide = [clear_arm(r, G, hips, t, w, .185 * S, .135 * S, -.25 * S, .05 * S).max() for t, w in (("r", -1), ("l", 1))]
        if go is not None:
            hips = hips - np.outer(np.arange(n) / (n - 1), go * self.leg)
        # the staff goes from its foot to the hand
        P = r.solve(dict(G), hips)
        foot = foot(P["prop_r"].copy())
        for again in range(3):
            up = unit(P["prop_r"] - foot)
            off = hold_weapon(r, G, "r", up, share=.5, most=80)
            for b in ("fa_r", "fb_r", "ta_r", "tb_r"):
                G.pop(b, None)
            P = r.solve(dict(G), hips)
        for b, a in (("fa_r", -34), ("fb_r", -84)):
            G[b] = G["hand_r"] @ turn((0, 1, 0), a)
        G["ta_r"] = G["hand_r"] @ turn((0, 1, 0), 12); G["tb_r"] = G["hand_r"] @ turn((0, 1, 0), 38)
        P = r.solve(G, hips)
        cloth(r, r.chains, G, P, "hips", LEGS, loop, pull=.12, floor=.012 * S, gap=.12)
        for t in "rl":
            sleeve(r, G, P, t, loop); drip(r, G, P, "dripa_", t, loop); drip(r, G, P, "dripb_", t, loop)
        P = r.solve(G, hips)
        # the hand slides along the staff so that the foot of it stays where it is
        slip = np.linalg.norm(P["prop_r"] - foot, axis=1) - body.GRIP
        axis = G["prop_r"] @ np.array((0, -1.0, 0))
        P["prop_r"] = P["prop_r"] - axis * slip[:, None]
        if loop:
            for d in (G, P):
                for b in d:
                    d[b][-1] = d[b][0]
        r.bake(name, G, P, loop, ("prop_r",))
        r.clips[name]["speed"] = round(float(np.linalg.norm(go) * self.leg / (n - 1) * 60), 3) if go is not None else 0
        print("CLIP %-10s %4d ticks  staff off %.0f slip %.2f..%.2f arms opened %s speed %s" % (name, n - 1, off.max(), slip.min(), slip.max(), np.round(wide), r.clips[name]["speed"]))
        self.done[name] = (G, P)

    def idle(self):
        far, a, n = best_loop(self.all, 85, 235, 90, 125)
        m, _ = self.all.cut(a, a + n + 22).circle(22)
        m = m.time(np.linspace(0, len(m) - 1, 221))
        m.hips -= [m.hips[0, 0], m.hips[0, 1], 0]
        m = m.carry(self.all, 400, ("arm_r", "fore_r"))  # the hand that holds the staff ahead, as in his walk
        self.still = m
        self.finish("idle", m, lambda hand: np.tile(hand.mean(0) * [1, 1, 0] + [.10, .02, 0], (len(m), 1)), True)

    def walk(self):
        far, a, n = best_loop(self.all, 330, 540, 60, 130)
        print("walk loop", a, n, far)
        m, go = self.all.cut(a, a + n + 14).circle(14)
        m.hips -= [m.hips[0, 0], m.hips[0, 1], 0]
        yaw = np.degrees(np.arctan2(go[0], -go[1]))
        m = m.yaw(-yaw); go = turn((0, 0, 1), -yaw) @ go
        # the staff stands while he passes it, then goes ahead through the air
        N = len(m); u = np.arange(N) / (N - 1); step = np.linalg.norm(go) * self.leg
        stand = .62; f = np.where(u < stand, 0, (u - stand) / (1 - stand)); f = f * f * (3 - 2 * f)

        def foot(hand):
            out = np.tile(hand.mean(0) * [1, 1, 0] + [.10, 0, 0], (N, 1))
            out[:, 1] += step * (u - f) - step * stand * .55
            out[:, 2] = .14 * np.sin(np.pi * np.clip((u - stand) / (1 - stand), 0, 1))
            return out
        self.finish("walk", m, foot, True, go)

    def slam(self):
        at = np.concatenate([np.linspace(548, 640, 74), np.linspace(640, 694, 24)[1:], np.linspace(694, 780, 60)[1:], np.linspace(780, 884, 70)[1:]])
        m = self.all.time(at); m.hips -= [m.hips[0, 0], m.hips[0, 1], 0]
        n = len(m); t = np.arange(n)
        still = self.still.cut(0, 0).hold(n)
        m = m.blend(still, np.maximum(1 - smooth(t, 0, 26), smooth(t, n - 40, n - 1)))
        # up with the trunk, a moment above, and down with all the weight
        lift = smooth(t, 14, 66) * (1 - smooth(t, 76, 88) ** 2)

        def foot(hand):
            land = hand[90] * [1, 1, 0] + [.34, -.10, 0]; home = hand[-1] * [1, 1, 0] + [.10, .02, 0]; first = hand[0] * [1, 1, 0] + [.10, .02, 0]
            free = hand * [1, 1, 0] + [.34, -.10, 0]
            a, b, c = smooth(t, 10, 40)[:, None], smooth(t, 74, 88)[:, None], smooth(t, n - 62, n - 14)[:, None]
            out = first * (1 - a) + free * a; out = out * (1 - b) + land * b; out = out * (1 - c) + home * c
            out[:, 2] = .60 * lift + .10 * np.sin(np.pi * c[:, 0])
            return out
        self.finish("slam", m, foot, bend=.72, soft=7, free=np.maximum(1 - smooth(t, 0, 26), smooth(t, n - 40, n - 1)))


def sleeve(r, G, P, t, loop):
    """The cloth under the elbow hangs down, late."""
    names = ["sleeve%s_0" % t, "sleeve%s_1" % t]; n = len(P["hips"])
    own = G["arm_" + t]; old = np.eye(3)
    root = P["arm_" + t] + np.einsum("fij,j->fi", own, r.head[names[0]] - r.head["arm_" + t])
    a = np.array([r.head[names[0]], r.head[names[1]], r.tail[names[1]]]); size = np.linalg.norm(np.diff(a, axis=0), axis=1)
    x = root[0] + a - a[0]; v = np.zeros_like(x); out = np.zeros((n, 3, 3))
    for f in range(-15, n * (3 if loop else 1)):
        k = max(f, 0) % n
        g = root[k] + a - a[0]
        v = v * .84 + (g - x) * .05; x = x + v; x[0] = root[k]
        for i in (1, 2):
            x[i] = x[i - 1] + unit(x[i] - x[i - 1]) * size[i - 1]
        if f >= 0:
            out[k] = x
    for i, b in enumerate(names):
        G[b] = between_all(a[i + 1] - a[i], out[:, i + 1] - out[:, i]); P[b] = out[:, i]


def between_all(a, b):
    from rig import between
    return between(np.tile(a, (len(b), 1)), b)


def drip(r, G, P, b, t, loop):
    """The drops of wax under the forearm look down, a little late, and never go through it."""
    b += t; own = G["fore_" + t]; n = len(own)
    root = P["fore_" + t] + np.einsum("fij,j->fi", own, r.head[b] - r.head["fore_" + t]); size = .10 * S
    x = root[0] - [0, 0, size]; v = np.zeros(3); out = np.zeros((n, 3))
    for f in range(-15, n * (3 if loop else 1)):
        k = max(f, 0) % n
        v = v * .82 + (root[k] - [0, 0, size] - x) * .07; x = x + v
        x = root[k] + unit(x - root[k]) * size
        if f >= 0:
            out[k] = x - root[k]
    G[b] = between_all(np.array([0, 0, -1.0]), out); P[b] = root
