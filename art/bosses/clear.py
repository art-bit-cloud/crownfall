"""Keeps the staff out of the body. The body is cut in slices by height; in each slice it reaches so far to each side, and every point of the
staff has to be farther than that. The arm opens and the staff leans just as much as needed, softly in time."""
import numpy as np
from rig import turn, unit

SLICE, SIDES, EVERY = .08, 48, 6
KNOTS = np.concatenate([np.linspace(0, .62, 24), np.linspace(.65, 1, 14)])
SKIP = ("arm_r", "fore_r", "hand_r", "fa_r", "fb_r", "ta_r", "tb_r", "prop_r", "sleever_0", "sleever_1", "dripa_r", "dripb_r")


class Shape:
    """Points of the skin and their bones, to follow the body without Blender."""

    def __init__(self, r):
        o = r.parts[0]; names = {g.index: g.name for g in o.vertex_groups}; me = o.data
        self.rows = {}; self.n = len(me.vertices)
        self.rest = np.array([v.co for v in me.vertices]); own = np.zeros(self.n)
        for v in me.vertices:
            for g in v.groups:
                b = names[g.group]; self.rows.setdefault(b, []).append((v.index, g.weight))
                if b in SKIP:
                    own[v.index] += g.weight
        self.keep = own < .15

    def at(self, r, G, P, frames):
        out = np.zeros((len(frames), self.n, 3))
        for b, l in self.rows.items():
            i = np.array([x[0] for x in l]); w = np.array([x[1] for x in l])[None, :, None]
            out[:, i] += w * (P[b][frames][:, None] + np.einsum("fij,vj->fvi", G[b][frames], self.rest[i] - r.head[b]))
        return out[:, self.keep]


def slices(x):
    """For each frame, height and side: how far the body goes from the middle of the slice."""
    k = len(x); nz = int(4.2 / SLICE); mid = np.zeros((k, nz, 2)); far = np.zeros((k, nz, SIDES))
    for f in range(k):
        z = np.clip((x[f, :, 2] / SLICE).astype(int), 0, nz - 1); c = np.bincount(z, minlength=nz)
        for a in (0, 1):
            lo = np.full(nz, 9.0); hi = np.full(nz, -9.0); np.minimum.at(lo, z, x[f, :, a]); np.maximum.at(hi, z, x[f, :, a])
            mean = np.bincount(z, x[f, :, a], nz) / np.maximum(c, 1); mid[f, :, a] = mean
        d = x[f, :, :2] - mid[f, z]; s = ((np.arctan2(d[:, 1], d[:, 0]) / (2 * np.pi)) % 1 * SIDES).astype(int) % SIDES
        np.maximum.at(far[f], (z, s), np.hypot(d[:, 0], d[:, 1]))
        m = far[f]; m = np.maximum(m, np.maximum(np.roll(m, 1, 1), np.roll(m, -1, 1))); far[f] = m
    return mid, far


def lookup(mid, far, q):
    """How deep each point is under the surface (negative is outside). q: frames x points x 3."""
    k = np.arange(len(q))[:, None]; nz = far.shape[1]; out = np.full(q.shape[:2], -9.0)
    for dz in (-SLICE, 0, SLICE):
        z = np.clip(((q[..., 2] + dz) / SLICE).astype(int), 0, nz - 1); d = q[..., :2] - mid[k, z]
        a = (np.arctan2(d[..., 1], d[..., 0]) / (2 * np.pi)) % 1 * SIDES - .5; i = np.floor(a).astype(int); u = a - i
        R = far[k, z, i % SIDES] * (1 - u) + far[k, z, (i + 1) % SIDES] * u
        out = np.maximum(out, np.where(R > .02, R - np.hypot(d[..., 0], d[..., 1]), -9))
    return out


def solve(r, shape, G, P, up, foot, reach, loop, ref=None, rounds=700, name=""):
    """Gives for each frame: how much the arm opens and swings ahead (degrees) and how far the foot (or the direction) of the staff moves.
    foot None: the staff is free and up is its direction. reach: metres from the hand to the foot and to the crook."""
    n = len(up); at = np.unique(np.append(np.arange(0, n, EVERY), n - 1)); K = len(at)
    mid, far = slices(shape.at(r, G, P, at))
    s, h, e, own = P["arm_r"][at], P["prop_r"][at], P["fore_r"][at], G["hips"][at]
    f0 = foot[at] if foot is not None else None; u0 = np.broadcast_to(up, (n, 3))[at]
    down = reach[0] if np.ndim(reach[0]) == 0 else reach[0][at][:, None]; crook = reach[1] if np.ndim(reach[1]) == 0 else reach[1][at][:, None]
    margin = np.where(KNOTS < .8, .10, .20); size = np.array([30, 30, .3, .3, .3])
    keep = np.array([.012, .012, .006, .006, .006 if foot is None else 9]); goal = np.zeros(5)
    if ref is not None:
        goal[:2] = ref[:2]

    def cost(v, parts=False):
        a = v * size; W = own @ turn((0, 1, 0), a[:, 0]) @ turn((1, 0, 0), -a[:, 1]) @ np.swapaxes(own, 1, 2)
        hand = s + np.einsum("fij,fj->fi", W, h - s); elbow = s + np.einsum("fij,fj->fi", W, e - s)
        if foot is not None:
            ft = f0 + a[:, 2:5] * [1, 1, 0]; d = unit(hand - ft); low = ft; full = down + crook
            high = low + d * full
        else:
            d = unit(u0 + a[:, 2:5]); low = hand - d * down; high = hand + d * crook
        q = low[:, None] + (high - low)[:, None] * KNOTS[None, :, None]
        deep = lookup(mid, far, q) + margin
        c = 60 * (np.maximum(deep, 0) ** 2).mean(1) + 1.5 * np.maximum(deep - margin, 0).max(1)
        for j, wide in ((s, .30), (s * .75 + elbow * .25, .25), (s * .5 + elbow * .5, .24), (s * .25 + elbow * .75, .25), (elbow, .24), (elbow * .6 + hand * .4, .15)):
            t = np.clip(((j - low) * d).sum(1), 0, 9)[:, None]; c = c + 14 * np.maximum(wide - np.linalg.norm(j - low - d * t, axis=1), 0) ** 2
        c = c + 6 * np.maximum(.01 - low[:, 2], 0) ** 2
        return deep - margin if parts else c + (keep * (v - goal / size) ** 2).sum(1)

    v = np.tile(goal / size, (K, 1)); m = np.zeros_like(v); g2 = np.zeros_like(v); limit = np.array([42, 45, .7, .7, .6]) / size
    for i in range(rounds):
        g = np.zeros_like(v)
        for j in range(5):
            if j == 4 and foot is not None:
                continue
            w = np.zeros(5); w[j] = .02; g[:, j] = (cost(v + w) - cost(v - w)) / .04
        d = np.zeros_like(v); soft = .35
        if loop:
            c = v[:-1]; d[:-1] = 2 * c - np.roll(c, 1, 0) - np.roll(c, -1, 0); d[-1] = d[0]
        else:
            d[1:] += v[1:] - v[:-1]; d[:-1] += v[:-1] - v[1:]
        g = g + soft * d
        m = .9 * m + .1 * g; g2 = .99 * g2 + .01 * g * g
        v = v - .03 * (1 - i / rounds) * m / (np.sqrt(g2) + 1e-4); v = np.clip(v, -limit, limit)
        if loop:
            v[-1] = v[0]
    deep = cost(v, True).max(1)
    print("CLEAR %-9s inside before %.2f after %.2f  arm %s" % (name, cost(np.zeros_like(v), True).max(), deep.max(), np.round((v * size)[:, :2].mean(0))), "worst at", at[deep.argmax()])
    out = np.stack([np.interp(np.arange(n), at, v[:, j] * size[j]) for j in range(5)], 1)
    k = np.hanning(13)[1:-1]; k /= k.sum()
    pad = np.concatenate([out[-6:-1], out, out[1:6]]) if loop else np.pad(out, ((5, 5), (0, 0)), mode="edge")
    return np.stack([np.convolve(pad[:, j], k, "valid") for j in range(5)], 1)
