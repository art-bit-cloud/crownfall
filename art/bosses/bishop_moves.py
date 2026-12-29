"""The clips of the wax bishop, from the Tripo movement. By hand: only the hold of the staff and where its foot rests."""
import os
import numpy as np
from mesh import smooth
from moves import MAP, Move, best_loop, clear_arm, dress, ground, hold_weapon, limb_rest, read
from rig import cloth, mats, mix, quats, turn, unit
from take import Take
import clear
import bishop as body

HERE = os.path.dirname(os.path.abspath(__file__))
S = body.SIZE
SOLES = [(b + t, np.array((w * .064, y, .004)) * S) for t, w in (("_l", 1), ("_r", -1)) for b, y in (("foot", .02), ("toe", -.07))]
KNEES = [("shin" + t, np.array((w * .062, -.075, .26)) * S) for t, w in (("_l", 1), ("_r", -1))]
LEGS = [(a + t, b + t, ra * S, rb * S) for t in ("_l", "_r") for a, b, ra, rb in (("leg", "shin", .055, .05), ("shin", "foot", .05, .045))]
TRUNK = ("hips", "spine", "spine2", "chest", "neck", "head", "clav_l", "clav_r")


class Maker:
    def __init__(self, rig):
        self.rig = rig
        self.take = Take(os.path.join(HERE, "..", "tripo", "wax_bishop_moves_1.glb"))
        self.all = read(self.take)
        self.two = read(Take(os.path.join(HERE, "..", "tripo", "wax_bishop_moves_2.glb")))
        self.align = limb_rest(rig, self.take)
        # he already stands bent in the model: the pose of his rest in Tripo counts as zero
        self.zero = {}
        for b in TRUNK:
            q = quats(self.all.turns[b][90:240]).mean(0)
            self.zero[b] = mats(q[None])[0].T
        h = rig.head
        self.leg = np.linalg.norm(h["shin_l"] - h["leg_l"]) + np.linalg.norm(h["foot_l"] - h["shin_l"])
        self.done = {}; self.arm = {}

    def finish(self, name, move, foot=None, loop=False, go=None, bend=1.0, soft=9, free=1.0, up=None, low=False, choke=None):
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
        hips = ground(r, G, hips, SOLES + KNEES if low else SOLES, soft)
        wide = [clear_arm(r, G, hips, t, w, .185 * S, .135 * S, -.25 * S, .05 * S).max() for t, w in (("r", -1), ("l", 1))]
        if go is not None:
            hips = hips - np.outer(np.arange(n) / (n - 1), go * self.leg)
        # the staff goes from its foot to the hand
        P = r.solve(dict(G), hips)
        slides = up is None
        if slides:
            foot = foot(P["prop_r"].copy())
        def hold():
            nonlocal up, P
            for again in range(3):
                if slides:
                    up = unit(P["prop_r"] - foot)
                off = hold_weapon(r, G, "r", up, share=.5, most=112)
                for b in ("fa_r", "fb_r", "ta_r", "tb_r"):
                    G.pop(b, None)
                P = r.solve(dict(G), hips)
            return off
        off = hold()
        # the staff stays out of the body: robe, trunk, hair and the other arm
        near, over = dict(G), 0 if choke is None else np.asarray(choke, float)
        pose = r.solve(near, hips); cloth(r, r.chains, near, pose, "hips", LEGS, loop, pull=.12, floor=.012 * S, gap=.12); pose = r.solve(near, hips)
        if not hasattr(self, "shape"):
            self.shape = clear.Shape(r)
        way = clear.solve(r, self.shape, near, pose, np.broadcast_to(up, (n, 3)), foot if slides else None, (body.GRIP - over, 1.49 + over), loop, self.arm.get(low), name=name)
        if loop and low not in self.arm:
            self.arm[low] = way[0]
        W = G["hips"] @ turn((0, 1, 0), way[:, 0]) @ turn((1, 0, 0), -way[:, 1]) @ np.swapaxes(G["hips"], 1, 2)
        for b in ("arm_r", "fore_r"):
            G[b] = W @ G[b]
        P = r.solve(dict(G), hips)
        if slides:
            foot = foot + way[:, 2:5] * [1, 1, 0]
        else:
            up = unit(up + way[:, 2:5])
        off = hold()
        for b, a in (("fa_r", -34), ("fb_r", -84)):
            G[b] = G["hand_r"] @ turn((0, 1, 0), a)
        G["ta_r"] = G["hand_r"] @ turn((0, 1, 0), 12); G["tb_r"] = G["hand_r"] @ turn((0, 1, 0), 38)
        P = r.solve(G, hips)
        cloth(r, r.chains, G, P, "hips", LEGS, loop, pull=.12, floor=.012 * S, gap=.12)
        for t in "rl":
            sleeve(r, G, P, t, loop); drip(r, G, P, "dripa_", t, loop); drip(r, G, P, "dripb_", t, loop)
        P = r.solve(G, hips)
        # the hand slides along the staff so that the foot of it stays where it is
        slip = np.linalg.norm(P["prop_r"] - foot, axis=1) - body.GRIP if slides else np.zeros(n)
        axis = G["prop_r"] @ np.array((0, -1.0, 0))
        P["prop_r"] = P["prop_r"] - axis * slip[:, None]
        if choke is not None:
            P["prop_r"] = P["prop_r"] + axis * np.asarray(choke)[:, None]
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
            land = hand[90] * [1, 1, 0] + [.34, -.10, 0]; home = hand * [1, 1, 0] + [.10, .02, 0]; first = hand[0] * [1, 1, 0] + [.10, .02, 0]
            free = hand * [1, 1, 0] + [.34, -.10, 0]
            a, b, c = smooth(t, 10, 40)[:, None], smooth(t, 74, 88)[:, None], smooth(t, 106, 140)[:, None]  # it goes with the hand as he rises, never behind him
            out = first * (1 - a) + free * a; out = out * (1 - b) + land * b; out = out * (1 - c) + home * c
            out[:, 2] = .60 * lift + .10 * np.sin(np.pi * c[:, 0])
            return out
        self.finish("slam", m, foot, bend=.72, soft=7, free=np.maximum(1 - smooth(t, 0, 26), smooth(t, n - 40, n - 1)))

    def home(self, m, enter, leave, still=None):
        """Starts and ends in the pose of idle."""
        n = len(m); t = np.arange(n); h = (still or self.still).cut(0, 0).hold(n)
        w = np.maximum(1 - smooth(t, 0, enter), smooth(t, n - leave, n - 1)); self.w = w
        return m.blend(h, w)

    def play(self, source, *legs):
        """legs: (from frame, to frame, ticks)."""
        at = [np.array([legs[0][0]], float)]
        for a, b, n in legs:
            at.append(np.linspace(a, b, n + 1)[1:])
        m = source.time(np.concatenate(at)); m.hips -= [m.hips[0, 0], m.hips[0, 1], 0]
        return m

    def staff(self, n, *keys):
        """Direction of the crook along the clip: (tick, direction)."""
        t = np.arange(n); out = np.tile(unit(np.array(keys[0][1], float)), (n, 1))
        for (a, _), (b, d) in zip(keys, keys[1:]):
            k = smooth(t, a, b)[:, None]; out = unit(out * (1 - k) + unit(np.array(d, float)) * k)
        return out

    REST = (-.05, -.02, 1)

    def cane(self, *keys):
        """The foot of the staff rests on the floor near the place that the hand has in these ticks, and glides from one to the other."""
        def foot(hand):
            t = np.arange(len(hand)); near = lambda k, d: hand[k] * [1, 1, 0] + [d[0], d[1], 0]
            out = np.tile(near(keys[0][0], keys[0][1]), (len(hand), 1))
            for (a, _), (b, d) in zip(keys, keys[1:]):
                k = smooth(t, a, b)[:, None]; out = out * (1 - k) + near(b, d) * k + np.outer(np.sin(np.pi * k[:, 0]), [0, 0, .05])
            return out
        return foot

    def right_at_rest(self, m):
        bones = ("clav_r", "arm_r", "fore_r", "hand_r"); n = len(m); c = m.turns["chest"] @ np.swapaxes(self.still.turns["chest"][:1], 1, 2)
        for b in bones:
            m.turns[b] = mix(np.tile(np.eye(3), (n, 1, 1)), c, .45) @ self.still.turns[b][0]
        return m

    def toll(self):
        m = self.play(self.two, (0, 60, 50), (60, 190, 62), (190, 240, 48)); m = self.home(m, 24, 34)
        n = len(m); t = np.arange(n)
        up = self.staff(n, (0, self.REST), (50, (.02, -.16, 1)), (112, (.02, -.16, 1)), (n - 10, self.REST))
        ring = np.sin((t - 52) / 15 * np.pi) * smooth(t, 50, 58) * (1 - smooth(t, 92, 116))
        self.finish("toll", m, None, up=unit(up + np.outer(ring, (.20, 0, 0))), bend=.9, free=1.0)

    def grab(self):
        # leans back with the hand drawn, throws the arm far ahead, closes, pulls with the whole back
        m = self.play(self.two, (505, 492, 46), (300, 330, 12), (330, 400, 44), (400, 500, 30), (500, 505, 40))
        cut = 47; a, b = m.cut(0, cut - 1), m.cut(cut, len(m) - 1)
        m = Move({k: np.concatenate([a.turns[k], b.turns[k]]) for k in a.turns}, np.concatenate([a.hips - a.hips[0] * [1, 1, 0], b.hips - b.hips[-1] * [1, 1, 0]]))
        m = self.soften(m, cut, 7)
        m = self.right_at_rest(self.home(m, 34, 38)); n = len(m)
        self.finish("grab", m, self.cane((0, (.10, .02))), bend=.85, free=self.w, soft=5)

    def soften(self, m, at, over):
        """Crosses a seam: the pose before it goes on into the pose after it."""
        n = len(m); t = np.arange(n)
        before = m.cut(at - 1, at - 1).hold(n)
        return m.blend(before, (t >= at) * (1 - smooth(t, at - 1, at + over)))

    def sweep(self):
        m = self.play(self.two, (505, 600, 56), (600, 618, 14), (618, 715, 20), (715, 735, 26), (735, 745, 30)); m = self.home(m, 20, 44)
        n = len(m); t = np.arange(n)
        twist = -34 * smooth(t, 6, 58) + 74 * smooth(t, 70, 90) - 40 * smooth(t, 104, n - 6)
        for b, k in (("spine", .3), ("spine2", .55), ("chest", .8), ("neck", .8), ("head", .6)):
            m.turns[b] = turn((0, 0, 1), twist * k) @ m.turns[b]
        for b in ("clav_r", "clav_l", "arm_r", "arm_l", "fore_r", "fore_l", "hand_r", "hand_l"):
            m.turns[b] = turn((0, 0, 1), twist * .8) @ m.turns[b]
        up = self.staff(n, (0, self.REST), (54, (-1, .25, .12)), (70, (-1, .30, .08)), (80, (-.35, -1, -.06)), (92, (.75, -.75, -.02)), (106, (.8, -.6, .1)), (n - 12, self.REST))
        self.finish("sweep", m, None, up=up, bend=.8, free=self.w, soft=5, choke=1.45 * smooth(t, 8, 50) * (1 - smooth(t, 108, n - 10)))

    def pray(self):
        m = self.play(self.two, (735, 780, 54), (780, 900, 80), (900, 945, 50))
        both = m.mirror(); m = m.blend(both, 1, ("clav_l", "arm_l", "fore_l", "hand_l"), hips=False); m = self.home(m, 30, 40)
        n = len(m)
        self.finish("pray", m, None, up=self.staff(n, (0, self.REST), (54, (-.10, -.05, 1)), (134, (-.10, -.05, 1)), (n - 10, self.REST)), bend=.8, free=self.w)

    def hurt(self):
        m = self.play(self.all, (915, 945, 9), (945, 1000, 20), (1000, 1010, 22)); m.hips[:, :2] *= .35; m = self.home(m, 5, 26); n = len(m)
        self.finish("hurt", m, None, up=self.staff(n, (0, self.REST), (9, (-.2, .22, 1)), (n - 6, self.REST)), bend=.7, free=self.w, soft=5)

    def low(self):
        """The pose of the second half: down in the wax, both arms free, the staff planted ahead."""
        base = self.two.time(np.linspace(1035, 1045, 2)); arms = self.two.cut(105, 106)
        m = base.blend(arms, 1, ("clav_r", "arm_r", "fore_r", "hand_r"), hips=False)
        m = m.blend(self.two.cut(270, 271), 1, ("clav_l", "arm_l", "fore_l", "hand_l"), hips=False)
        m = m.blend(self.still.cut(0, 1), .45, ("spine", "spine2", "chest", "neck", "head"), hips=False)
        m.hips -= [m.hips[0, 0], m.hips[0, 1], 0]
        self.down = m
        return m

    PLANT = (-.02, -.22)

    def fall(self):
        self.low()
        m = self.right_at_rest(self.play(self.two, (930, 975, 46), (975, 1035, 48), (1035, 1040, 60)))
        n = len(m); t = np.arange(n)
        m = m.blend(self.down.cut(0, 0).hold(n), smooth(t, 60, 130)); h = self.still.cut(0, 0).hold(n); m = m.blend(h, 1 - smooth(t, 0, 30))
        self.finish("fall", m, self.cane((0, (.10, .02)), (70, (.05, -.10)), (n - 1, self.PLANT)), bend=1.0, free=1 - smooth(t, 0, 50), soft=9, low=True)

    def lowered(self, m, k=.62):
        """An attack of the first half done from the wax: the trunk leans as in the low pose, the hips stay there."""
        n = len(m); d = self.down.cut(0, 0).hold(n)
        m = m.blend(d, 1, ("hips", "leg_l", "leg_r", "shin_l", "shin_r", "foot_l", "foot_r", "toe_l", "toe_r"), hips=False)
        m = m.blend(d, k, ("spine", "spine2", "chest"), hips=False)
        m.hips = d.hips.copy()
        return m

    def low_idle(self):
        if not hasattr(self, "down"):
            self.low()
        far, a, n = best_loop(self.all, 85, 235, 90, 125)
        m, _ = self.all.cut(a, a + n + 22).circle(22); m = m.time(np.linspace(0, len(m) - 1, 201)); one = m.cut(0, 0)
        d = self.down.cut(0, 0).hold(len(m))
        # only the breath of the other idle, over the low pose
        for b in d.turns:
            if b.split("_")[0] not in ("hips", "leg", "shin", "foot", "toe"):
                d.turns[b] = m.turns[b] @ np.swapaxes(one.turns[b], 1, 2) @ d.turns[b]
        self.finish("low_idle", d, self.cane((0, self.PLANT)), True, free=0, low=True)

    def low_grab(self):
        m = self.play(self.two, (505, 492, 40), (300, 330, 11), (330, 400, 40), (400, 500, 28), (500, 505, 36)); m = self.soften(m, 41, 7)
        m = self.lowered(m, .5); m = self.home(m, 28, 34, self.down); n = len(m)
        for b in ("clav_r", "arm_r", "fore_r", "hand_r"):
            m.turns[b] = np.repeat(self.down.turns[b][:1], n, 0)
        self.finish("low_grab", m, self.cane((0, self.PLANT)), free=0, soft=5, low=True)

    def low_toll(self):
        m = self.lowered(self.play(self.two, (0, 60, 40), (60, 190, 56), (190, 240, 40))); m = self.home(m, 24, 34, self.down)
        n = len(m); t = np.arange(n); ring = np.sin((t - 42) / 13 * np.pi) * smooth(t, 40, 47) * (1 - smooth(t, 78, 100))
        self.finish("low_toll", m, None, up=unit(np.tile(unit(np.array((.02, .12, 1.0))), (n, 1)) + np.outer(ring, (.22, 0, 0))), free=0, low=True)

    def death(self):
        n = 170; t = np.arange(n)
        m = self.down.cut(0, 0).hold(n); e = self.two.cut(1200, 1200).hold(n); e.hips = m.hips.copy()
        m = m.blend(e, smooth(t, 10, 120), ("spine", "spine2", "chest", "neck", "head", "clav_r", "arm_r", "fore_r", "hand_r"), hips=False)
        self.finish("death", m, None, up=self.staff(n, (0, (.02, .12, 1)), (60, (.1, -.2, 1)), (150, (.35, -.9, .35))), free=0, low=True)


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
