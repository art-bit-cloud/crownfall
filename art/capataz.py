"""Capataz das Correntes: the body of monsters.py with a waist, toes and fingers, and clips that come from Tripo.
From the library of Tripo: chop, angry, swagger, front kick, box, hits and fall (art/tripo/chainer_lib_*.glb). Written for him: the stance, the walk that
drags in the arrival, the lashes and the throw (art/tripo/chainer_moves_*.glb). Here: which stretch, how fast, the fists, the feet on the floor and the skirt.
The tools are the ones of the bosses (art/bosses), where everybody looks at -Y: this body looks at +Y, so its bones are read turned around."""
import os
import sys

import bpy
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "bosses"))
import moves  # noqa: E402
from mesh import smooth  # noqa: E402
from moves import Move, best_loop, clear_arm, dress, ground, limb_rest, read  # noqa: E402
from preset import Preset  # noqa: E402
from rig import Rig, between, cloth, mix, turn  # noqa: E402
from take import Take  # noqa: E402

AROUND = np.diag([-1.0, -1, 1])
UPPER = ("spine2", "chest", "neck", "head", "clav_l", "arm_l", "fore_l", "hand_l", "clav_r", "arm_r", "fore_r", "hand_r")
LOWER = ("hips", "spine", "leg_l", "shin_l", "foot_l", "toe_l", "leg_r", "shin_r", "foot_r", "toe_r")
FIST = {"r": (72, 92), "l": (34, 52)}
BOTH = {"r": (72, 92), "l": (72, 92)}


class Body(Rig):
    """The rig that make_models built, seen from the other side."""

    def __init__(self, arm, ends):
        self.arm = arm
        self.names = [b.name for b in arm.data.bones if b.name != "root"]
        up = {b.name: b.parent.name if b.parent else None for b in arm.data.bones}
        self.parent = {b: None if up[b] == "root" else up[b] for b in self.names}
        # parents first
        order = []

        def add(b):
            if b not in order:
                if self.parent[b]:
                    add(self.parent[b])
                order.append(b)
        for b in self.names:
            add(b)
        self.names = order
        self.head = {b: AROUND @ np.array(arm.data.bones[b].head_local) for b in order}
        self.tail = {b: AROUND @ np.array(ends[b]) for b in order}
        self.rest = {b: AROUND @ np.array(arm.data.bones[b].matrix_local.to_3x3()) for b in order}
        for p in arm.pose.bones:
            p.rotation_mode = "QUATERNION"
        arm.animation_data_create()
        self.clips = {}


def rows(*legs):
    """legs: (from frame, to frame, ticks)."""
    at = [np.array([legs[0][0]], float)]
    for a, b, n in legs:
        at.append(np.linspace(a, b, n + 1)[1:])
    return np.concatenate(at)


def flowing(*legs):
    """The same legs without corners: the speed changes little by little between one stretch and the next."""
    x = np.cumsum([0] + [n for _, _, n in legs]).astype(float); y = np.array([legs[0][0]] + [b for _, b, _ in legs], float)
    h = np.diff(x); d = np.diff(y) / h; m = np.zeros(len(x))
    for i in range(1, len(x) - 1):
        if d[i - 1] * d[i] > 0:
            a, b = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
            m[i] = (a + b) / (a / d[i - 1] + b / d[i])
    m[0], m[-1] = d[0], d[-1] * .4
    t = np.arange(int(x[-1]) + 1.0); i = np.clip(np.searchsorted(x, t, "right") - 1, 0, len(h) - 1); u = (t - x[i]) / h[i]
    return (1 + 2 * u) * (1 - u) ** 2 * y[i] + u * (1 - u) ** 2 * h[i] * m[i] + u * u * (3 - 2 * u) * y[i + 1] + u * u * (u - 1) * h[i] * m[i + 1]


# ticks that each part comes after the one that carries it: the hips pull, the trunk goes behind and the hand is the last
LATE = {"hips": -3.0, "spine": 1.0, "spine2": 1.0, "chest": 1.2, "neck": .5, "head": 0, "clav_l": .6, "clav_r": .6, "arm_l": 1.4, "arm_r": 1.4, "fore_l": 1.6, "fore_r": 1.6, "hand_l": 2.0, "hand_r": 2.0}
UP = {"spine": "hips", "spine2": "spine", "chest": "spine2", "neck": "chest", "head": "neck"}
for _s in "lr":
    UP.update({"clav_" + _s: "chest", "arm_" + _s: "clav_" + _s, "fore_" + _s: "arm_" + _s, "hand_" + _s: "fore_" + _s})


class Maker:
    def __init__(self, body, chains, size):
        self.rig, self.size = body, size
        self.chains = {c: ([c + "_0", c + "_1"], -a) for c, a in chains.items()}
        tripo = lambda n: os.path.join(HERE, "tripo", "chainer_%s.glb" % n)
        self.src, self.align = {}, {}
        for n in ("moves_1", "moves_2", "moves_3"):
            t = Take(tripo(n)); self.src[n] = read(t); self.align[n] = limb_rest(body, t)
        for n in ("angry", "chop", "kick", "box", "hit_body", "hit_stomach", "fall", "swagger"):
            t = Preset(tripo("lib_" + n)); m = read(t); a = limb_rest(body, t)
            # in the terms of the T pose of the others, so that they can be crossed
            for b in a:
                m.turns[b] = m.turns[b] @ a[b] @ self.align["moves_1"][b].T
            self.src[n] = m
        k = size
        self.soles = [(b + s, np.array((x * w, y, 0)) * k) for s, w in (("_l", 1), ("_r", -1)) for b, x, y in (("foot", .27, .10), ("foot", .30, -.11), ("toe", .32, -.22))]
        self.kneel = [("shin" + s, np.array((.21 * w, -.13, .56)) * k) for s, w in (("_l", 1), ("_r", -1))]
        self.lying = [("spine", np.array((x, y, z)) * k) for x in (-.24, .24) for y in (-.16, .20) for z in (1.30, 1.55)] + [("hips", np.array((x, y, 1.05)) * k) for x in (-.2, .2) for y in (-.18, .17)] + [("head", np.array((0, y, 1.9)) * k) for y in (-.15, .15)]
        self.legs = [(a + s, b + s, ra * k, rb * k) for s in ("_l", "_r") for a, b, ra, rb in (("leg", "shin", .105, .080), ("shin", "foot", .078, .060))]
        h = body.head
        self.leg = np.linalg.norm(h["shin_l"] - h["leg_l"]) + np.linalg.norm(h["foot_l"] - h["shin_l"])

    # --- shaping -------------------------------------------------------------

    def play(self, name, yaw, *legs, walk=0.0, mirror=False, corners=True):
        m = self.src[name].time((rows if corners else flowing)(*legs))
        if mirror:
            m = m.mirror()
        m = m.yaw(yaw)
        m.hips = m.hips - [m.hips[0, 0], m.hips[0, 1], 0]
        m.hips[:, :2] *= walk
        return m

    def home(self, m, enter, leave):
        n = len(m); t = np.arange(n)
        w = 1 - smooth(t, 0, enter) if enter else np.zeros(n)
        if leave:
            w = np.maximum(w, smooth(t, n - leave, n - 1))
        return m.blend(self.still.cut(0, 0).hold(n), w)

    def keys(self, n, *keys):
        """A number along the clip: (tick, value)."""
        t = np.arange(n); out = np.full(n, float(keys[0][1]))
        for (a, x), (b, y) in zip(keys, keys[1:]):
            out = np.where(t >= a, x + (y - x) * smooth(t, a, b), out)
        return out

    def coil(self, m, degrees, hips=.25):
        """Turns the trunk more than the source: hips a little, chest and arms all of it, the head stays on the enemy."""
        d = np.asarray(degrees, float); out = dict(m.turns)
        for b in UPPER + ("spine", "hips"):
            share = {"hips": hips, "spine": .5, "spine2": .75, "neck": .7, "head": .35}.get(b, 1.0)
            out[b] = turn((0, 0, 1), d * share) @ out[b]
        return Move(out, m.hips)

    def bow(self, m, degrees):
        """Leans ahead from the hips up. The legs stay."""
        d = np.broadcast_to(np.asarray(degrees, float), (len(m),)); out = dict(m.turns)
        for b in UPPER + ("spine",):
            side = m.turns["hips"][:, :, 0]; share = {"spine": .4, "spine2": .7, "head": .25}.get(b, 1.0)
            out[b] = np.stack([turn(s, a * share) for s, a in zip(side, d)]) @ out[b]
        return Move(out, m.hips)

    def reach(self, m, side, much):
        """Opens the elbow: 0 stays, 1 is a straight arm."""
        out = dict(m.turns); a, f, h = (x + side for x in ("arm_", "fore_", "hand_"))
        out[f] = mix(m.turns[f], m.turns[a], much); out[h] = out[f] @ np.swapaxes(m.turns[f], 1, 2) @ m.turns[h]
        return Move(out, m.hips)

    def lift(self, m, side, degrees):
        """Raises the whole arm away from the body."""
        w = turn((0, 1, 0), np.asarray(degrees, float) * (1 if side == "r" else -1)); out = dict(m.turns); own = m.turns["chest"]
        for b in ("arm_", "fore_", "hand_"):
            out[b + side] = own @ w @ np.swapaxes(own, 1, 2) @ m.turns[b + side]
        return Move(out, m.hips)

    def late(self, m, much=1.0, loop=False):
        """Each part repeats what the one that carries it did, a little later. The legs stay on the floor by themselves (plant)."""
        t = np.arange(len(m)); out = dict(m.turns)
        for b in LATE:
            up = UP.get(b); own = np.swapaxes(m.turns[up], 1, 2) @ m.turns[b] if up else m.turns[b]
            at = t - LATE[b] * much
            own = Move({b: own}, m.hips).time(at % (len(m) - 1) if loop else at).turns[b]
            out[b] = out[up] @ own if up else own
        return Move(out, m.hips)

    def weigh(self, n, side, ahead, down):
        """Metres that the hips leave the source: to his left, ahead and up, each one a list of keys."""
        return np.stack([self.keys(n, *side), -self.keys(n, *ahead), self.keys(n, *down)], 1)

    def plant(self, G, hips, G0, hips0):
        """The feet stay where they were in the first movement: hips that travel and turn bend the knees."""
        r = self.rig; P0, P = r.solve(dict(G0), hips0), r.solve(dict(G), hips); unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=1, keepdims=True), 1e-9)
        for s in "lr":
            L, S, F = "leg_" + s, "shin_" + s, "foot_" + s
            a, b = (np.linalg.norm(r.head[y] - r.head[x]) for x, y in ((L, S), (S, F)))
            top, goal = P[L], P0[F]; way = goal - top; far = np.linalg.norm(way, axis=1, keepdims=True)
            u = way / far; far = np.clip(far, abs(a - b) + .02, (a + b) * .996)
            line = unit(P0[F] - P0[L]); pole = P0[S] - P0[L]; pole = pole - line * (pole * line).sum(1, keepdims=True)
            pole = pole + G0["hips"] @ np.array([0, -.03, 0]); pole = unit(pole - u * (pole * u).sum(1, keepdims=True))
            c = np.clip((a * a + far ** 2 - b * b) / (2 * a * far), -1, 1); knee = top + u * a * c + pole * a * np.sqrt(1 - c * c)
            foot = top + u * far
            G[L] = between(P0[S] - P0[L], knee - top) @ G0[L]; G[S] = between(P0[F] - P0[S], foot - knee) @ G0[S]
        return G

    def watch(self, m, much, chin=8):
        """The eyes stay on the enemy: the head turns back towards ahead, as far as the neck allows."""
        ahead = turn((1, 0, 0), chin); chest = m.turns["chest"]
        head = mix(m.turns["head"], np.tile(ahead, (len(m), 1, 1)), much)
        local = np.swapaxes(chest, 1, 2) @ head
        ang = np.degrees(np.arccos(np.clip((np.trace(local, axis1=1, axis2=2) - 1) / 2, -1, 1)))
        out = dict(m.turns); out["head"] = chest @ mix(np.eye(3), local, np.minimum(1, 58 / np.maximum(ang, 1)))
        return Move(out, m.hips)

    def finish(self, name, m, loop=False, go=None, soft=9, floor=None, fist=None, eyes=.6, weight=None, flow=0.0):
        r = self.rig; n = len(m); first = m
        if flow:
            m = self.late(m, flow, loop)
        m = self.watch(m, eyes)
        turns = dict(m.turns); turns["waist"] = turns["spine2"]; turns["spine"] = turns["chest"]
        G, hips = dress(r, Move(turns, m.hips), self.align["moves_1"], self.leg, self.soles)
        hips = hips + [r.head["hips"][0], r.head["hips"][1], 0]
        if flow or weight is not None:
            before, stood = dress(r, first, self.align["moves_1"], self.leg, self.soles)
            before = {k: v for k, v in before.items() if k in r.names}
            stood = stood + [r.head["hips"][0], r.head["hips"][1], 0]
            G = self.plant(G, hips + (0 if weight is None else weight), before, stood); hips = hips + (0 if weight is None else weight)
        # the wrist never bends more than a wrist does
        for s in "lr":
            local = np.swapaxes(G["fore_" + s], 1, 2) @ G["hand_" + s]
            ang = np.degrees(np.arccos(np.clip((np.trace(local, axis1=1, axis2=2) - 1) / 2, -1, 1)))
            G["hand_" + s] = G["fore_" + s] @ mix(np.eye(3), local, np.minimum(1, 28 / np.maximum(ang, 1)) * .8)
        hips = ground(r, G, hips, self.soles + (floor or []), soft)
        k = self.size
        if os.environ.get("MEASURE"):
            self.measure(name, G, r.solve(dict(G), hips))
        wide = [max(clear_arm(r, G, hips, s, w, .30 * k, .24 * k, -.25 * k, .12 * k).max(), clear_arm(r, G, hips, s, w, .37 * k, .29 * k, -.60 * k, -.16 * k).max()) for s, w in (("r", -1), ("l", 1))]
        for s, w in (("r", -1), ("l", 1)):
            a, b = (fist or FIST)[s]
            G["fa_" + s] = G["hand_" + s] @ turn((0, 1, 0), w * a); G["fb_" + s] = G["hand_" + s] @ turn((0, 1, 0), w * (a + b))
        if go is not None:
            hips = hips - np.outer(np.arange(n) / (n - 1), go * self.leg)
        P = r.solve(G, hips)
        cloth(r, self.chains, G, P, "hips", self.legs, loop, floor=.03)
        P = r.solve(G, hips)
        if loop:
            for d in (G, P):
                for b in d:
                    d[b][-1] = d[b][0]
        r.bake(name, G, P, loop)
        speed = round(float(np.linalg.norm(go) * self.leg / (n - 1) * 60), 3) if go is not None else 0
        reach = -P["hand_r"][:, 1]
        print("CLIP %-10s %4d ticks  arms opened %s  speed %s  right hand furthest ahead %.2f m at %d" % (name, n - 1, np.round(wide), speed, reach.max(), reach.argmax()))

    def measure(self, name, G, P):
        """How much each part turns and moves, and when it is fastest: hips, chest and hand have to come one after the other."""
        def heading(b):
            return np.degrees(np.unwrap(np.arctan2(G[b][:, 0, 1], -G[b][:, 1, 1]) * -1))
        hip, chest = heading("hips"), heading("spine")
        hand = np.linalg.norm(np.diff(P["hand_r"] - P["hips"], axis=0), axis=1) * 60
        a, b = np.abs(np.diff(hip)) * 60, np.abs(np.diff(chest)) * 60
        way = P["hips"][:, :2] - P["hips"][0, :2]
        jerk = np.abs(np.diff(hand, 2)).max()
        still = max((len(x) for x in "".join("x" if h < .25 else " " for h in hand).split()), default=0)
        soles = np.stack([P[b] + G[b] @ (np.asarray(q) - self.rig.head[b]) for b, q in self.soles])
        slide = np.linalg.norm(np.diff(soles[..., :2], axis=1), axis=2) * 60; low = soles[:, 1:, 2] < soles[..., 2].min(0)[1:] + .015
        slide = np.where(low, slide, 9).min(0)
        if name in ("arrive", "step"):
            print("INFO feet slide each 20 ticks", np.round([slide[i:i + 20].mean() for i in range(0, len(slide), 20)], 2), "| ahead", np.round(np.diff(-P["hips"][::20, 1]) * 3, 2))
        print("INFO measure %-9s hips %3d deg fastest %3d | chest %3d deg fastest %3d | hand %4.1f m/s fastest %3d | hips go %.2f m, down %.2f | jump %.1f | hand still for %d ticks" % (
            name, np.ptp(hip), a.argmax(), np.ptp(chest), b.argmax(), hand.max(), hand.argmax(), np.ptp(way, axis=0).max(), np.ptp(P["hips"][:, 2]), jerk, still))

    # --- clips ---------------------------------------------------------------

    def idle(self):
        """Wide and bent ahead, breathing hard, the right arm open with the chain."""
        s = self.src["moves_2"]
        far, a, n = best_loop(s, 0, 116, 60, 92)
        m, _ = s.cut(a, a + n + 18).circle(18)
        m = m.time(np.linspace(0, len(m) - 1, 121)); m.hips = m.hips - [m.hips[0, 0], m.hips[0, 1], 0]
        t = np.arange(121) / 120 * 2 * np.pi
        m = self.bow(m, 13 + 3.6 * np.sin(t))
        self.still = m
        print("idle", a, n, round(far, 2))
        # the weight goes from one leg to the other, the shoulders answer late
        m = self.coil(m, 5.5 * np.sin(t - .9) + 5.5 * np.sin(.9), hips=.3)
        self.finish("idle", m, True, weight=np.stack([.055 * np.sin(t), .02 * np.sin(2 * t), -.028 + .028 * np.cos(2 * t)], 1))

    def step(self):
        """One stride of the walk that drags, bent ahead, the right arm behind with the weight of the chain."""
        s = self.src["moves_1"]
        far, a, n = best_loop(s, 520, 930, 56, 150)
        m, go = s.cut(a, a + n + 14).circle(14)
        m.hips = m.hips - [m.hips[0, 0], m.hips[0, 1], 0]
        m = m.yaw(-np.degrees(np.arctan2(go[0], -go[1]))); go = np.array([0, -np.linalg.norm(go[:2]), 0])
        print("drag", a, n, round(far, 2), "travel", np.round(go, 2))
        return m, go

    def walk(self):
        """The swagger of the library, wider and bent ahead, with less of the arms."""
        s = self.src["swagger"]
        far, a, n = best_loop(s, 40, 215, 66, 78)
        m, go = s.cut(a, a + n + 10).circle(10)
        m.hips = m.hips - [m.hips[0, 0], m.hips[0, 1], 0]; go = np.array([0, go[1], 0])
        m = m.time(np.linspace(0, len(m) - 1, 61)); still = self.still.cut(0, 0).hold(len(m))
        m = m.blend(still, .22, ("arm_l", "fore_l", "hand_l", "arm_r", "fore_r", "hand_r"), hips=False)
        out = dict(m.turns)
        for b, w in (("leg_l", 1), ("shin_l", 1), ("leg_r", -1), ("shin_r", -1)):
            out[b] = turn((0, 1, 0), -5 * w) @ out[b]
        m = self.bow(Move(out, m.hips), 15)
        self.stride = m, go
        print("walk", a, n, round(far, 2), "travel", np.round(go, 2))
        self.finish("walk", m, True, go, flow=.8)

    def lash(self):
        """The weight goes back over the right leg, falls on the left one and the chain comes after everything."""
        m = self.play("moves_2", 0, (112, 142, 24), (142, 150, 9), (150, 178, 10), (178, 208, 20), (208, 236, 31), walk=.8, corners=False)
        n = len(m)
        m = self.coil(m, self.keys(n, (0, 0), (27, -44), (34, -50), (47, -8), (60, -46), (70, -40), (93, 0)), hips=0)
        pull = self.keys(n, (0, 0), (20, -20), (27, -23), (39, 14), (52, 10), (86, 0))
        m.turns["hips"] = turn((0, 0, 1), pull) @ m.turns["hips"]
        m = self.reach(m, "r", self.keys(n, (0, 0), (25, .75), (35, .85), (50, .8), (66, .35), (88, 0)))
        m = self.lift(m, "r", self.keys(n, (0, 0), (26, 34), (32, 34), (46, 0)))
        m = self.reach(m, "l", self.keys(n, (0, 0), (25, .2), (44, .6), (60, .4), (88, 0)))
        m = self.bow(m, self.keys(n, (0, 0), (25, -9), (31, -8), (45, 24), (58, 20), (92, 0)))
        m = self.home(m, 10, 34)
        ahead, side, down = (self.keys(n, *k) for k in (((0, 0), (25, .13), (30, .13), (43, -.30), (58, -.24), (90, 0)), ((0, 0), (25, -.09), (43, .07), (88, 0)), ((0, 0), (22, -.07), (31, -.04), (44, -.26), (62, -.17), (92, 0))))
        self.finish("lash", m, soft=5, weight=np.stack([side, ahead, down], 1), flow=1.0)

    def back(self):
        """The way back of the lash: the weight leaves the left leg and the arm opens from across the body."""
        m = self.play("moves_2", 0, (300, 334, 20), (334, 340, 6), (340, 362, 9), (362, 380, 16), (380, 430, 34), walk=.8, corners=False)
        n = len(m)
        m = self.coil(m, self.keys(n, (0, 26), (18, 48), (25, 52), (39, -34), (52, -46), (82, 0)), hips=0)
        m.turns["hips"] = turn((0, 0, 1), self.keys(n, (0, 10), (15, 22), (21, 24), (33, -20), (46, -16), (78, 0))) @ m.turns["hips"]
        m = self.reach(m, "r", self.keys(n, (0, .3), (20, .3), (30, .9), (46, .8), (62, .3), (82, 0)))
        m = self.lift(m, "r", self.keys(n, (0, 0), (24, 0), (36, 22), (50, 12), (70, 0)))
        m = self.reach(m, "l", self.keys(n, (0, .3), (20, .2), (38, .6), (56, .3), (82, 0)))
        m = self.bow(m, self.keys(n, (0, 12), (20, 18), (36, 6), (48, 12), (84, 0)))
        self.finish("lash_back", self.home(m, 5, 32), soft=5, flow=1.0, weight=self.weigh(n, ((0, .06), (20, .10), (36, -.10), (52, -.08), (84, 0)), ((0, .16), (20, .05), (36, .28), (52, .22), (84, 0)), ((0, -.12), (20, -.22), (30, -.10), (38, -.18), (56, -.10), (84, 0))))

    def slam(self):
        """Chop of the library, with the other arm above: he grows on his toes, falls with everything and the chain goes over the head and down."""
        m = self.play("chop", -24, (56, 100, 24), (100, 113, 12), (113, 128, 9), (128, 150, 20), (150, 230, 37), walk=.6, mirror=True, corners=False)
        n = len(m)
        m = self.reach(m, "r", self.keys(n, (0, 0), (28, .2), (42, .85), (56, .6), (86, 0)))
        m = self.bow(m, self.keys(n, (0, 0), (26, -14), (32, -14), (46, 8), (60, 7), (98, 0)))
        self.finish("slam", self.home(m, 8, 32), soft=5, flow=.8, weight=self.weigh(n, ((0, 0), (26, -.07), (44, .04), (96, 0)), ((0, 0), (26, -.16), (32, -.16), (44, .30), (62, .24), (98, 0)), ((0, 0), (14, -.08), (30, .02), (45, -.30), (62, -.22), (98, 0))))

    def hook(self):
        """Throws with the whole body, feels the weight at the end of the chain and pulls it with the legs."""
        m = self.play("moves_3", 0, (30, 78, 30), (78, 88, 9), (88, 110, 9), (110, 122, 8), walk=.7, corners=False)
        pull = self.play("moves_3", 24, (288, 312, 9), (312, 336, 12), (336, 420, 38), walk=.7, corners=False)
        n = len(m); m = self.coil(m, self.keys(n, (0, 0), (30, -26), (36, -28), (48, 6)), hips=.3)
        m = m.join(pull, 9); n = len(m)
        m = self.reach(m, "r", self.keys(n, (0, 0), (30, .3), (44, .9), (52, .8), (66, 0)))
        m = self.bow(m, self.keys(n, (0, 0), (30, -12), (35, -12), (47, 20), (54, 18), (68, -12), (76, -10), (n - 6, 0)))
        self.finish("hook", self.home(m, 8, 30), soft=5, flow=.8, weight=self.weigh(n, ((0, 0), (30, -.08), (46, .06), (66, -.05), (n - 4, 0)), ((0, 0), (30, -.18), (35, -.18), (47, .32), (53, .30), (68, -.24), (78, -.20), (n - 4, 0)), ((0, 0), (28, -.08), (46, -.18), (54, -.14), (68, -.26), (80, -.20), (n - 4, 0))))

    def pound(self):
        """The stamp of the library: a foot up, both fists up and everything on the ground."""
        m = self.play("angry", 0, (104, 124, 20), (124, 133, 13), (133, 145, 9), (145, 156, 20), (156, 172, 34), walk=.6, corners=False)
        n = len(m)
        m = self.bow(m, self.keys(n, (0, 0), (26, -12), (32, -12), (43, 5), (56, 5), (92, 0)))
        self.finish("pound", self.home(m, 8, 32), soft=3, fist=BOTH, flow=.6, weight=self.weigh(n, ((0, 0), (n - 1, 0)), ((0, 0), (26, -.10), (32, -.10), (43, .16), (58, .12), (92, 0)), ((0, 0), (14, -.08), (30, .03), (43, -.24), (60, -.17), (92, 0))))

    def roar(self):
        m = self.play("angry", 0, (20, 40, 22), (40, 50, 26), (50, 64, 11), (64, 80, 16), (80, 112, 26), (112, 128, 14), (128, 133, 8), (133, 145, 8), (145, 156, 18), (156, 172, 28), walk=.6, corners=False)
        n = len(m)
        m = self.bow(m, self.keys(n, (0, 0), (40, 18), (48, 20), (64, -14), (96, -10), (112, 0), (122, -10), (133, 5), (148, 5), (n - 4, 0)))
        self.finish("roar", self.home(m, 8, 32), soft=3, fist=BOTH, flow=.6, weight=self.weigh(n, ((0, 0), (n - 1, 0)), ((0, 0), (44, .10), (64, -.08), (118, -.08), (133, .14), (n - 4, 0)), ((0, 0), (44, -.20), (64, -.02), (100, -.06), (120, .02), (132, -.24), (148, -.16), (n - 4, 0))))

    def whirl(self):
        """The chain goes around over the head while the legs of the walk carry him: the game moves the body."""
        step, go = self.step()
        turns = self.play("moves_3", -48, (650, 700, 36), (700, 738, 20), (738, 758, 10), (758, 812, 36), (812, 828, 12), (828, 850, 12), (850, 940, 48), mirror=True)
        n = len(turns); t = np.arange(n)
        at = np.clip(t - 56, 0, 58) / 58 * 2 * (len(step) - 1)
        legs = step.time(at % (len(step) - 1)); legs.hips[:, :2] = 0
        w = smooth(t, 50, 60) * (1 - smooth(t, 108, 118))
        m = turns.blend(legs, w, LOWER)
        self.finish("whirl", self.home(m, 10, 34), soft=5, flow=.8, weight=self.weigh(n, ((0, 0), (n - 1, 0)), ((0, 0), (40, -.10), (58, .10), (112, .10), (n - 4, 0)), ((0, 0), (40, -.14), (58, -.08), (112, -.08), (128, -.18), (n - 4, 0))))

    def kick(self):
        # the source goes over the head of the hero: here the foot stops at the height of a chest
        m = self.play("kick", -80, (14, 32, 13), (32, 44, 10), (44, 55, 9), (55, 57, 12), walk=.6, corners=False)
        m = m.join(self.play("kick", -92, (93, 97, 8), (97, 130, 30), walk=.6, corners=False), 8); n = len(m)
        m = self.bow(m, self.keys(n, (0, 0), (18, 10), (30, -12), (42, -8), (56, 14), (n - 4, 0)))
        self.finish("kick", self.home(m, 6, 24), soft=5, flow=.6, weight=self.weigh(n, ((0, 0), (n - 1, 0)), ((0, 0), (16, -.08), (30, .14), (56, .18), (n - 3, 0)), ((0, 0), (16, -.10), (30, .0), (56, -.16), (n - 3, 0))))

    def guard(self):
        """Both forearms up and the chain tight between the fists. Loops."""
        m = self.play("box", 12, (96, 128, 60)); m = m.join(self.play("box", 12, (128, 96, 60)), 6)
        m, _ = m.cut(0, len(m) - 1).circle(12)
        self.up = m
        t = np.arange(len(m)) / (len(m) - 1) * 2 * np.pi
        self.finish("guard", m, True, fist=BOTH, weight=np.stack([.05 * np.sin(t), .02 * np.sin(2 * t), -.10 + .02 * np.cos(2 * t)], 1))

    def parry(self):
        """The blow stops on the chain: the trunk gives in and pushes back."""
        m = self.play("hit_body", 8, (4, 20, 6), (20, 30, 8), (30, 60, 16), corners=False)
        n = len(m); up = self.up.cut(0, 0).hold(n)
        m = m.blend(up, .55, ("clav_l", "arm_l", "fore_l", "hand_l", "clav_r", "arm_r", "fore_r", "hand_r"), hips=False)
        m = self.bow(m, self.keys(n, (0, 0), (5, -12), (15, 12), (n - 1, 0)))
        self.finish("parry", self.home(m, 0, 14), fist=BOTH, flow=.5, weight=self.weigh(n, ((0, 0), (n - 1, 0)), ((0, 0), (6, -.20), (17, .10), (n - 1, 0)), ((0, 0), (6, -.16), (18, -.08), (n - 1, 0))))

    def aside(self):
        for name, mirror in (("step_l", False), ("step_r", True)):
            m = self.play("kick", 0, (2, 26, 18), (26, 32, 10), walk=0, mirror=mirror, corners=False)
            m = m.join(self.play("kick", 0, (118, 140, 24), walk=0, mirror=mirror), 10)
            n = len(m); m = m.yaw(-34 if not mirror else 34)
            m = m.blend(self.still.cut(0, 0).hold(n), .55, UPPER, hips=False)
            w = -1 if mirror else 1
            m = self.bow(m, self.keys(n, (0, 0), (8, 12), (24, 8), (n - 1, 0)))
            self.finish(name, self.home(m, 4, 14), soft=5, flow=.5, weight=self.weigh(n, ((0, 0), (8, .10 * w), (26, -.08 * w), (n - 1, 0)), ((0, 0), (n - 1, 0)), ((0, 0), (8, -.16), (18, -.06), (27, -.20), (n - 1, 0))))

    def hurt(self):
        m = self.play("hit_body", 0, (6, 22, 5), (22, 34, 7), (34, 72, 12), corners=False)
        m = self.coil(m, self.keys(len(m), (0, 0), (5, 14), (24, 0)))
        n = len(m)
        self.finish("hurt", self.home(m, 0, 12), soft=5, flow=.5, weight=self.weigh(n, ((0, 0), (n - 1, 0)), ((0, 0), (6, -.14), (n - 1, 0)), ((0, 0), (7, -.10), (n - 1, 0))))

    def broken(self):
        m = self.play("hit_stomach", 0, (6, 30, 10), (30, 40, 22), (40, 30, 24), (30, 88, 34), corners=False)
        m = self.bow(m, self.keys(len(m), (0, 0), (12, 24), (56, 26), (88, 0)))
        n = len(m)
        self.finish("broken", self.home(m, 0, 26), flow=.8, weight=self.weigh(n, ((0, 0), (16, .06), (34, -.05), (52, .05), (n - 1, 0)), ((0, 0), (10, -.18), (30, -.06), (n - 1, 0)), ((0, 0), (12, -.20), (28, -.14), (44, -.20), (n - 1, 0))))

    def death(self):
        m = self.play("fall", 20, (30, 60, 22), (60, 88, 22), (88, 104, 14), (104, 150, 26), walk=1.0)
        self.finish("death", self.home(m, 8, 0), soft=5, floor=self.lying)

    def arrive(self):
        """Comes with the same stride as in the fight, dragging the chain behind, slows down, stops, pulls the chains to his side and roars."""
        drag = self.src["moves_1"]
        stride, go = self.stride; turn_of = len(stride) - 1
        # looks for the chain behind him, takes it and heaves with the legs
        pull = self.play("moves_3", 24, (276, 300, 46), (300, 312, 18), (312, 336, 17), (336, 420, 84), walk=.7, corners=False)
        n = len(pull)
        pull = self.coil(pull, self.keys(n, (0, 0), (42, -34), (56, -38), (84, 16), (104, 12), (n - 1, 0)), hips=.35)
        pull = self.bow(pull, self.keys(n, (0, 6), (44, 14), (58, 14), (82, -10), (100, -8), (n - 1, 4)))
        # he stops on the step that looks most like the pose where the pull begins
        legs = ("leg_l", "shin_l", "leg_r", "shin_r")
        end = int(np.argmin(sum(np.abs(stride.turns[b][:-1] - pull.turns[b][:1]).sum((1, 2)) for b in legs)))
        fast, slow = 130, 62
        t = np.arange(fast + slow + 1.0); u = np.clip((t - fast) / slow, 0, 1)
        gone = np.minimum(t, fast) + slow * (u - u ** 3 + u ** 4 / 2)
        phase = end + gone - gone[-1]; at = phase % turn_of
        m = stride.time(at); m.hips = m.hips + np.outer(np.floor(phase / turn_of), go)
        # the arm of the chain stays behind, as in the walk that drags
        far, a, k = best_loop(drag, 640, 930, 100, 150)
        hung = drag.time(a + (phase % turn_of) / turn_of * k)
        for b in ("arm_r", "fore_r", "hand_r"):
            own = m.turns["chest"] @ np.swapaxes(hung.turns["chest"], 1, 2) @ hung.turns[b]
            m.turns[b] = mix(m.turns[b], own, .65)
        walked = len(m); m = m.join(pull, 16)
        m.hips = m.hips - [m.hips[-1, 0], m.hips[-1, 1], 0]
        cry = self.play("angry", 0, (4, 40, 40), (40, 52, 40), (52, 64, 9), (64, 90, 40), (90, 98, 20), corners=False)
        m = m.join(cry, 24); n = len(m); t = np.arange(n)
        beat = np.concatenate([phase, np.full(n - walked, phase[-1])]) / turn_of * 4 * np.pi
        heavy = 1 - smooth(t, fast, walked)
        print("INFO arrive starts %.2f m behind, stops at %d, step %d, pull until %d" % (-(m.hips[0, 1] * self.leg) * -1, walked, end, n - 125))
        down = -.03 * heavy * (1 + np.cos(beat)) + self.keys(n, (walked - 20, 0), (walked + 4, -.10), (walked + 26, -.05), (walked + 44, -.14), (walked + 70, -.24), (walked + 92, -.18), (n - 140, 0))
        ahead = self.keys(n, (walked - 20, 0), (walked + 2, .10), (walked + 24, 0), (walked + 44, .14), (walked + 72, -.24), (walked + 94, -.20), (n - 140, 0))
        side = .035 * heavy * np.sin(beat / 2)
        self.finish("arrive", self.home(m, 0, 30), soft=7, flow=.8, weight=np.stack([side, -ahead, down], 1))

    def all(self, only=()):
        for f in (self.idle, self.walk, self.guard, self.lash, self.back, self.slam, self.hook, self.pound, self.whirl, self.kick, self.parry, self.aside, self.roar, self.hurt, self.broken, self.death, self.arrive):
            if not only or f.__name__ in only or f.__name__ in ("idle", "guard"):
                f()


def build(mm, monsters):
    """The body with its new bones."""
    data = monsters.BODIES["chainer"]
    ends = {}
    make = mm.rig

    def rig(*meshes, **more):
        arm = make(*meshes, **more)
        bpy.context.view_layer.objects.active = arm
        bpy.ops.object.mode_set(mode="EDIT")
        arm.data.edit_bones["spine"].parent = arm.data.edit_bones["waist"]
        bpy.ops.object.mode_set(mode="OBJECT")
        return arm
    warm = monsters.heat

    def heat(ob, bones, apart=()):
        ends.update({b: tail for b, (_, tail) in bones.items()})
        warm(ob, bones, apart)
    mm.rig, monsters.heat = rig, heat
    try:
        mover, arm = monsters.build(mm, "chainer")
    finally:
        mm.rig, monsters.heat = make, warm
    return Maker(Body(arm, ends), mover.chains, data["height"] / 2.0), arm


def chainer(mm, monsters):
    maker, arm = build(mm, monsters)
    only = os.environ.get("CLIPS", "").split(",") if os.environ.get("CLIPS") else ()
    maker.all(only)
    return arm
