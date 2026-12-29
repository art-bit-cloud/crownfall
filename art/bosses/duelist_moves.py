"""The clips of the mirror duelist. Everything comes from the Tripo movement; here: which stretch, how fast, and the hold of the rapier."""
import os
import numpy as np
from mesh import smooth, step
from moves import Move, best_loop, clear_arm, dress, forearm_roll, ground, hold_weapon, limb_rest, read
from rig import cloth, mix, turn, unit
from take import Take
import duelist as body

HERE = os.path.dirname(os.path.abspath(__file__))
S = body.SIZE
SOLES = [(b + t, (np.array((body.CX + w * x, y, z)) * S)) for t, w in (("_l", 1), ("_r", -1)) for b, x, y, z in (("foot", .0135, -.108, 0.004), ("toe", .012, -.17, .003), ("toe", .012, -.2, .003))]
KNEES = [("shin" + t, np.array((body.CX + w * .02, -.045, .262)) * S) for t, w in (("_l", 1), ("_r", -1))]
LEGS = [(a + t, b + t, ra * S, rb * S) for t in ("_l", "_r") for a, b, ra, rb in (("leg", "shin", .052, .050), ("shin", "foot", .042, .032), ("foot", "toe", .032, .024))]
FLOOR = .012 * S
LUNGE_YAW = 22


class Maker:
    def __init__(self, rig):
        self.rig = rig
        self.take = Take(os.path.join(HERE, "..", "tripo", "mirror_duelist_moves_1.glb"))
        self.all = read(self.take).mirror()  # her sword is in the right hand; Tripo lunged with the left
        self.two = read(Take(os.path.join(HERE, "..", "tripo", "mirror_duelist_moves_2.glb")))
        self.align = limb_rest(rig, self.take)
        h = rig.head
        self.leg = np.linalg.norm(h["shin_l"] - h["leg_l"]) + np.linalg.norm(h["foot_l"] - h["shin_l"])
        self.done = {}

    def finish(self, name, move, blade, loop=False, go=None, soft=9, knees=False, roll=False):
        """go: how far the clip walks, taken out so that the game moves her."""
        r = self.rig; n = len(move)
        G, hips = dress(r, move, self.align, self.leg, SOLES)
        hips = hips + [r.head["hips"][0], r.head["hips"][1], 0]
        hips = ground(r, G, hips, SOLES + KNEES if knees else SOLES, soft)
        wide = [clear_arm(r, G, hips, t, w, .118 * S, .085 * S, -.20 * S, .06 * S).max() for t, w in (("r", -1), ("l", 1))]
        half = None
        if roll:
            half, ang = forearm_roll(r, G, "r", blade); print("   roll", ang[::10].round())
        off = hold_weapon(r, G, "r", blade, roll=half)
        if off.max() > 20:
            nat = G["fore_r"] @ np.array((0, -1.0, 0)); w = np.broadcast_to(np.asarray(blade, float), (n, 3))
            print("   far:", [(int(f), int(off[f]), nat[f].round(1).tolist(), w[f].round(1).tolist()) for f in range(0, n, 5) if off[f] > 12])
        for b, a in (("fa_r", 30), ("fb_r", 84)):  # around the handle
            G[b] = G["hand_r"] @ turn((0, 1, 0), -a)
        G["ta_r"] = G["hand_r"] @ turn((0, 1, 0), 14); G["tb_r"] = G["hand_r"] @ turn((0, 1, 0), 34)
        if go is not None:
            hips = hips - np.outer(np.arange(n) / (n - 1), go * self.leg)
        P = r.solve(G, hips)
        cloth(r, r.chains, G, P, "hips", LEGS, loop, floor=FLOOR)
        P = r.solve(G, hips)
        if loop:
            for d in (G, P):
                for b in d:
                    d[b][-1] = d[b][0]
        r.bake(name, G, P, loop)
        r.clips[name]["speed"] = round(float(np.linalg.norm(go) * self.leg / (n - 1) * 60), 3) if go is not None else 0
        print("CLIP %-10s %4d ticks  blade off %.0f  arms opened %s  speed %s" % (name, n - 1, off.max(), np.round(wide), r.clips[name]["speed"]))
        self.done[name] = (G, P)

    def left_arm(self, m, go):
        """In the walk of Tripo one arm carried a sword up. That side swings like the other one, half a step later."""
        n = len(m) - 1
        at = (np.arange(n + 1) + n // 2) % n
        o = m.mirror()
        arm = Move({k: v[at] for k, v in o.turns.items()}, o.hips[at])
        return m.blend(arm, 1, ("clav_l", "arm_l", "fore_l", "hand_l"), hips=False)

    def idle(self):
        far, a, n = best_loop(self.all, 640, 815, 110, 150)
        m, _ = self.all.cut(a, a + n + 24).circle(24)
        m = m.time(np.linspace(0, len(m) - 1, 201))
        m.hips -= [m.hips[0, 0], m.hips[0, 1], 0]
        m = m.yaw(-m.facing())
        m = m.calm("hips", .55).carry(self.all, 362, ("arm_r", "fore_r"))
        self.still = m
        self.finish("idle", m, (.10, -1, -.34), True)

    def walk(self):
        far, a, n = best_loop(self.all, 296, 412, 70, 96)
        print("walk loop", a, n, far)
        m, go = self.all.cut(a, a + n + 12).circle(12)
        m.hips -= [m.hips[0, 0], m.hips[0, 1], 0]
        yaw = np.degrees(np.arctan2(go[0], -go[1]))
        w = turn((0, 0, 1), -yaw)
        m = Move({k: w @ v for k, v in m.turns.items()}, m.hips @ w.T); go = w @ go
        m = self.left_arm(m, go)
        self.finish("walk", m, (.12, -1, -.30), True, go)

    def lunge(self):
        # from guard, sinks back slowly, then the hips go, the trunk after them and the sword last
        at = np.concatenate([np.linspace(478, 491, 34), np.linspace(491, 521, 15)[1:], np.linspace(521, 546, 22)[1:], np.linspace(546, 604, 50)[1:]])
        m = self.all.time(at)
        m = m.yaw(LUNGE_YAW)
        start = m.hips[0].copy(); m.hips = m.hips - [start[0], start[1], 0]
        n = len(m); t = np.arange(n)
        back = smooth(t, 2, 30) * (1 - smooth(t, 33, 42))
        m.hips += np.outer(back, [0, .10, -.05])
        still = self.still.cut(0, 0).hold(n)
        m = m.blend(still, np.maximum(1 - smooth(t, 0, 20), smooth(t, n - 26, n - 1)), hips=False)
        lift = still.hips[:, 2] - m.hips[:, 2]
        guard = np.array([.10, -1, -.34]); high = np.array([0, -1, .10]); hit = np.array([.02, -1, -.03])
        a = smooth(t, 4, 30)[:, None]; b = smooth(t, 34, 45)[:, None]; c = smooth(t, 72, n - 6)[:, None]
        blade = unit(guard) * (1 - a) + unit(high) * a
        blade = blade * (1 - b) + unit(hit) * b
        blade = blade * (1 - c) + unit(guard) * c
        self.finish("lunge", m, blade, soft=5)

    GUARD = (.10, -1, -.34)

    def play(self, source, yaw, *legs, walk=0.0):
        """legs: (from frame, to frame, ticks). walk: how much of the travel stays in the clip."""
        at = [np.array([legs[0][0]], float)]
        for a, b, n in legs:
            at.append(np.linspace(a, b, n + 1)[1:])
        m = source.time(np.concatenate(at)).yaw(yaw); m.hips -= [m.hips[0, 0], m.hips[0, 1], 0]; m.hips[:, :2] *= walk
        return m

    def home(self, m, enter, leave):
        n = len(m); t = np.arange(n); w = np.maximum(1 - smooth(t, 0, enter), smooth(t, n - leave, n - 1)) if leave else 1 - smooth(t, 0, enter)
        return m.blend(self.still.cut(0, 0).hold(n), w)

    def blade(self, n, *keys):
        t = np.arange(n); out = np.tile(unit(np.array(keys[0][1], float)), (n, 1))
        for (a, _), (b, d) in zip(keys, keys[1:]):
            k = smooth(t, a, b)[:, None]; out = unit(out * (1 - k) + unit(np.array(d, float)) * k)
        return out

    def slash(self):
        m = self.home(self.play(self.two, 30, (0, 30, 36), (30, 46, 11), (46, 60, 20), (60, 105, 46), walk=1.0), 18, 32); n = len(m)
        self.finish("slash", m, self.blade(n, (0, self.GUARD), (30, (.75, -.25, .75)), (37, (.75, -.25, .75)), (42, (.1, -1, .1)), (48, (-.85, -.5, -.12)), (66, (-.85, -.5, -.12)), (n - 8, self.GUARD)), soft=5, roll=True)

    def riposte(self):
        m = self.home(self.play(self.two, 30, (258, 270, 22), (270, 300, 12), (300, 330, 24), (330, 390, 44), walk=1.0), 14, 32); n = len(m)
        self.finish("riposte", m, self.blade(n, (0, self.GUARD), (20, (.8, -.6, .15)), (24, (.8, -.6, .15)), (35, (-1, -.35, .12)), (56, (-1, -.35, .12)), (n - 8, self.GUARD)), soft=5, roll=True)

    def guard(self):
        """The mirror stance: she waits behind the open hand. Loops."""
        far, a, n = best_loop(self.two, 385, 505, 60, 90)
        m, _ = self.two.cut(a, a + n + 20).circle(20); m = m.time(np.linspace(0, len(m) - 1, 121)).yaw(30); m.hips[:, :2] = 0
        self.finish("guard", m, (.35, -1, .10), True)

    def cast(self):
        m = self.home(self.play(self.two, 30, (510, 560, 44), (560, 625, 40), (640, 700, 18), (700, 750, 50)), 22, 34); n = len(m)
        self.finish("cast", m, self.blade(n, (0, self.GUARD), (40, (-.35, -1, -.35)), (n - 20, (-.35, -1, -.35)), (n - 1, self.GUARD)), roll=True)

    def hurt(self):
        m = self.home(self.play(self.all, 0, (850, 895, 12), (895, 930, 16), (930, 940, 20), walk=.4), 5, 24); n = len(m)
        self.finish("hurt", m, self.blade(n, (0, self.GUARD), (12, (-.4, -1, .1)), (n - 4, self.GUARD)), soft=5)

    def broken(self):
        """The fan breaks: she falls on her knees, stays, and gets up."""
        m = self.home(self.play(self.all, 0, (940, 965, 24), (965, 1022, 40), (1022, 1040, 60), (1040, 1012, 26), (1012, 960, 56), (960, 950, 30)), 16, 34); n = len(m)
        self.finish("broken", m, self.blade(n, (0, self.GUARD), (64, (-.55, -1, -.02)), (150, (-.55, -1, -.02)), (n - 10, self.GUARD)), knees=True)

    def death(self):
        m = self.home(self.play(self.all, 0, (940, 965, 22), (965, 1022, 44), (1022, 1050, 90)), 16, 0); n = len(m)
        self.finish("death", m, self.blade(n, (0, self.GUARD), (66, (-.55, -1, -.02)), (n - 1, (-.6, -1, -.04))), knees=True)
