"""The clips of the mirror duelist. Everything comes from the Tripo movement; here: which stretch, how fast, and the hold of the rapier."""
import os
import numpy as np
from mesh import smooth, step
from moves import Move, best_loop, clear_arm, dress, ground, hold_weapon, limb_rest, read
from rig import cloth, mix, turn, unit
from take import Take
import duelist as body

HERE = os.path.dirname(os.path.abspath(__file__))
S = body.SIZE
SOLES = [(b + t, (np.array((body.CX + w * x, y, z)) * S)) for t, w in (("_l", 1), ("_r", -1)) for b, x, y, z in (("foot", .0135, -.108, 0.004), ("toe", .012, -.17, .003), ("toe", .012, -.2, .003))]
LEGS = [(a + t, b + t, ra * S, rb * S) for t in ("_l", "_r") for a, b, ra, rb in (("leg", "shin", .052, .050), ("shin", "foot", .042, .032), ("foot", "toe", .032, .024))]
FLOOR = .012 * S
LUNGE_YAW = 22


class Maker:
    def __init__(self, rig):
        self.rig = rig
        self.take = Take(os.path.join(HERE, "..", "tripo", "mirror_duelist_moves_1.glb"))
        self.all = read(self.take).mirror()  # her sword is in the right hand; Tripo lunged with the left
        self.align = limb_rest(rig, self.take)
        h = rig.head
        self.leg = np.linalg.norm(h["shin_l"] - h["leg_l"]) + np.linalg.norm(h["foot_l"] - h["shin_l"])
        self.done = {}

    def finish(self, name, move, blade, loop=False, go=None, open_left=1.0, soft=9):
        """go: how far the clip walks, taken out so that the game moves her."""
        r = self.rig; n = len(move)
        G, hips = dress(r, move, self.align, self.leg, SOLES)
        hips = hips + [r.head["hips"][0], r.head["hips"][1], 0]
        hips = ground(r, G, hips, SOLES, soft)
        wide = [clear_arm(r, G, hips, t, w, .118 * S, .085 * S, -.20 * S, .06 * S).max() for t, w in (("r", -1), ("l", 1))]
        off = hold_weapon(r, G, "r", blade)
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
