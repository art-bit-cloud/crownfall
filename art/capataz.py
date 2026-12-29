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
from rig import Rig, cloth, mix, turn  # noqa: E402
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

    def play(self, name, yaw, *legs, walk=0.0, mirror=False):
        m = self.src[name].time(rows(*legs))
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

    def watch(self, m, much, chin=8):
        """The eyes stay on the enemy: the head turns back towards ahead, as far as the neck allows."""
        ahead = turn((1, 0, 0), chin); chest = m.turns["chest"]
        head = mix(m.turns["head"], np.tile(ahead, (len(m), 1, 1)), much)
        local = np.swapaxes(chest, 1, 2) @ head
        ang = np.degrees(np.arccos(np.clip((np.trace(local, axis1=1, axis2=2) - 1) / 2, -1, 1)))
        out = dict(m.turns); out["head"] = chest @ mix(np.eye(3), local, np.minimum(1, 58 / np.maximum(ang, 1)))
        return Move(out, m.hips)

    def finish(self, name, m, loop=False, go=None, soft=9, floor=None, fist=None, eyes=.6):
        r = self.rig; n = len(m)
        m = self.watch(m, eyes)
        turns = dict(m.turns); turns["waist"] = turns["spine2"]; turns["spine"] = turns["chest"]
        G, hips = dress(r, Move(turns, m.hips), self.align["moves_1"], self.leg, self.soles)
        hips = hips + [r.head["hips"][0], r.head["hips"][1], 0]
        # the wrist never bends more than a wrist does
        for s in "lr":
            local = np.swapaxes(G["fore_" + s], 1, 2) @ G["hand_" + s]
            ang = np.degrees(np.arccos(np.clip((np.trace(local, axis1=1, axis2=2) - 1) / 2, -1, 1)))
            G["hand_" + s] = G["fore_" + s] @ mix(np.eye(3), local, np.minimum(1, 28 / np.maximum(ang, 1)) * .8)
        hips = ground(r, G, hips, self.soles + (floor or []), soft)
        k = self.size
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

    # --- clips ---------------------------------------------------------------

    def idle(self):
        """Wide and bent ahead, breathing hard, the right arm open with the chain."""
        s = self.src["moves_2"]
        far, a, n = best_loop(s, 0, 116, 60, 92)
        m, _ = s.cut(a, a + n + 18).circle(18)
        m = m.time(np.linspace(0, len(m) - 1, 121)); m.hips = m.hips - [m.hips[0, 0], m.hips[0, 1], 0]
        t = np.arange(121) / 120 * 2 * np.pi
        m = self.bow(m, 13 + 2.2 * np.sin(t)); m.hips[:, 2] += .012 * np.cos(t)
        self.still = m
        print("idle", a, n, round(far, 2))
        self.finish("idle", m, True)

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
        m = m.blend(still, .45, ("arm_l", "fore_l", "hand_l", "arm_r", "fore_r", "hand_r"), hips=False)
        out = dict(m.turns)
        for b, w in (("leg_l", 1), ("shin_l", 1), ("leg_r", -1), ("shin_r", -1)):
            out[b] = turn((0, 1, 0), -5 * w) @ out[b]
        m = self.bow(Move(out, m.hips), 15)
        print("walk", a, n, round(far, 2), "travel", np.round(go, 2))
        self.finish("walk", m, True, go)

    def lash(self):
        m = self.play("moves_2", 0, (112, 144, 26), (144, 150, 9), (150, 178, 9), (178, 204, 16), (204, 236, 34), walk=.8)
        n = len(m)
        m = self.coil(m, self.keys(n, (0, 0), (24, -46), (35, -52), (45, -38), (60, -72), (84, 0)))
        self.finish("lash", self.home(m, 12, 30), soft=5)

    def back(self):
        m = self.play("moves_2", 0, (300, 334, 22), (334, 340, 5), (340, 362, 8), (362, 380, 14), (380, 430, 36), walk=.8)
        n = len(m)
        m = self.coil(m, self.keys(n, (0, 30), (20, 48), (27, 50), (36, -34), (50, -40), (80, 0)))
        self.finish("lash_back", self.home(m, 8, 30), soft=5)

    def slam(self):
        """Chop of the library, with the other arm above: the chain goes over the head and down."""
        m = self.play("chop", -24, (56, 100, 26), (100, 113, 12), (113, 128, 8), (128, 150, 18), (150, 230, 38), walk=.6, mirror=True)
        self.finish("slam", self.home(m, 12, 26), soft=5)

    def hook(self):
        m = self.play("moves_3", 0, (30, 78, 32), (78, 88, 8), (88, 110, 8), (110, 122, 8), walk=.7)
        pull = self.play("moves_3", 24, (288, 312, 8), (312, 336, 10), (336, 420, 40), walk=.7)
        n = len(m); m = self.coil(m, self.keys(n, (0, 0), (38, -22), (48, 0)))
        self.finish("hook", self.home(m.join(pull, 7), 14, 28), soft=5)

    def pound(self):
        """The stamp of the library: a foot up, both fists up and everything on the ground."""
        m = self.play("angry", 0, (104, 124, 20), (124, 133, 14), (133, 145, 8), (145, 156, 18), (156, 172, 36), walk=.6)
        self.finish("pound", self.home(m, 12, 28), soft=3, fist=BOTH)

    def roar(self):
        m = self.play("angry", 0, (20, 40, 22), (40, 50, 26), (50, 64, 10), (64, 80, 16), (80, 112, 26), (112, 128, 14), (128, 133, 8), (133, 145, 7), (145, 156, 18), (156, 172, 30), walk=.6)
        self.finish("roar", self.home(m, 14, 26), soft=3, fist=BOTH)

    def whirl(self):
        """The chain goes around over the head while the legs of the walk carry him: the game moves the body."""
        step, go = self.step()
        turns = self.play("moves_3", -48, (650, 700, 36), (700, 738, 20), (738, 758, 10), (758, 812, 36), (812, 828, 12), (828, 850, 12), (850, 940, 48), mirror=True)
        n = len(turns); t = np.arange(n)
        at = np.clip(t - 56, 0, 58) / 58 * 2 * (len(step) - 1)
        legs = step.time(at % (len(step) - 1)); legs.hips[:, :2] = 0
        w = smooth(t, 50, 60) * (1 - smooth(t, 108, 118))
        m = turns.blend(legs, w, LOWER)
        self.finish("whirl", self.home(m, 14, 30), soft=5)

    def kick(self):
        # the source goes over the head of the hero: here the foot stops at the height of a chest
        m = self.play("kick", -80, (14, 32, 14), (32, 44, 10), (44, 55, 8), (55, 57, 12), walk=.6)
        m = m.join(self.play("kick", -92, (93, 97, 8), (97, 130, 30), walk=.6), 8)
        self.finish("kick", self.home(m, 8, 22), soft=5)

    def guard(self):
        """Both forearms up and the chain tight between the fists. Loops."""
        m = self.play("box", 12, (96, 128, 60)); m = m.join(self.play("box", 12, (128, 96, 60)), 6)
        m, _ = m.cut(0, len(m) - 1).circle(12)
        self.up = m
        self.finish("guard", m, True, fist=BOTH)

    def parry(self):
        """The blow stops on the chain: the trunk gives in and pushes back."""
        m = self.play("hit_body", 8, (4, 20, 6), (20, 30, 8), (30, 60, 16))
        n = len(m); up = self.up.cut(0, 0).hold(n)
        m = m.blend(up, .55, ("clav_l", "arm_l", "fore_l", "hand_l", "clav_r", "arm_r", "fore_r", "hand_r"), hips=False)
        self.finish("parry", self.home(m, 2, 14), fist=BOTH)

    def aside(self):
        for name, mirror in (("step_l", False), ("step_r", True)):
            m = self.play("kick", 0, (2, 26, 20), (26, 32, 6), (124, 140, 16), walk=0, mirror=mirror)
            n = len(m); m = m.yaw(-34 if not mirror else 34)
            m = m.blend(self.still.cut(0, 0).hold(n), .55, UPPER, hips=False)
            self.finish(name, self.home(m, 5, 14), soft=5)

    def hurt(self):
        m = self.play("hit_body", 0, (6, 22, 5), (22, 34, 7), (34, 72, 12))
        m = self.coil(m, self.keys(len(m), (0, 0), (5, 14), (24, 0)))
        self.finish("hurt", self.home(m, 3, 11), soft=5)

    def broken(self):
        m = self.play("hit_stomach", 0, (6, 30, 10), (30, 40, 22), (40, 30, 24), (30, 88, 34))
        m = self.bow(m, self.keys(len(m), (0, 0), (12, 24), (56, 26), (88, 0)))
        self.finish("broken", self.home(m, 5, 24))

    def death(self):
        m = self.play("fall", 20, (30, 60, 22), (60, 88, 22), (88, 104, 14), (104, 150, 26), walk=1.0)
        self.finish("death", self.home(m, 8, 0), soft=5, floor=self.lying)

    def arrive(self):
        """Comes dragging the chains, stops, pulls them to his side and roars. The first 150 ticks walk: go is what he walked."""
        s = self.src["moves_1"]
        m = s.time(rows((640, 940, 230), (940, 1010, 36), (1010, 1130, 50), (1130, 1200, 26)))
        m.hips = m.hips - [m.hips[-1, 0], m.hips[-1, 1], 0]
        n = len(m); m = self.bow(m, self.keys(n, (0, 14), (230, 14), (280, 4)))
        d = self.keys(n, (0, 0), (245, 0), (290, 40), (n - 1, 92))
        m = Move({k: turn((0, 0, 1), d) @ v for k, v in m.turns.items()}, m.hips)
        cry = self.play("angry", 0, (4, 40, 40), (40, 52, 40), (52, 64, 9), (64, 90, 40), (90, 98, 20))
        m = m.join(cry, 24)
        self.finish("arrive", self.home(m, 0, 30), soft=7)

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
