"""Finds how near the root of the wings gets to the back, for each set and with the weapon on the back, from the dumps of tools/wing_fit.gd.
The body and the wings become two maps of depth, seen from behind. The middle of the wings may sink a little in the plates; the rest may not.
Usage: blender -b --factory-startup --python art/wing_seat.py -- sink dump_without_ending ...
The dumps have the moments idle:0 and relax+:0. It prints the gap of now, and the best move up and back."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import wing_fit

CELL = 0.012
WIDE, HIGH = 140, 200
X = (np.arange(WIDE) + 0.5) * CELL - 0.84
Y = (np.arange(HIGH) + 0.5) * CELL
MIDDLE = np.abs(X)[:, None] < 0.1


def depth(points, farthest):
    """Behind the hero is +Z: the body gives its last point in each cell, the wings the first one."""
    t = points.reshape(-1, 3, 3)
    many = [points, t.mean(1)] + [t[:, a] * (1 - k) + t[:, b] * k for a, b in ((0, 1), (1, 2), (2, 0)) for k in (0.25, 0.5, 0.75)]
    p = np.concatenate(many)
    ix, iy = ((p[:, 0] + 0.84) / CELL).astype(int), (p[:, 1] / CELL).astype(int)
    ok = (ix >= 0) & (ix < WIDE) & (iy >= 0) & (iy < HIGH)
    out = np.full(WIDE * HIGH, -9.0 if farthest else 9.0)
    (np.maximum if farthest else np.minimum).at(out, (ix * HIGH + iy)[ok], p[ok, 2])
    return out.reshape(WIDE, HIGH)


def main():
    words = sys.argv[sys.argv.index("--") + 1:]
    sink = float(words[0])
    for path in words[1:]:
        for moment, parts in wing_fit.load(path).items():
            shape = np.concatenate([v for k, v in parts.items() if k != "wing" and "Legs" not in k and (k != "weapon" or "+" in moment)])
            plates = np.concatenate([v for k, v in parts.items() if k not in ("wing", "weapon") and "Legs" not in k])
            solid, back, best = depth(shape, True), depth(plates, True), []
            for up in np.arange(-0.2, 0.21, 0.02):
                wing = depth(parts["wing"] + np.array([0, up, 0], np.float32), False)
                both = (wing < 5) & (solid > -5)
                gap = wing - solid
                middle, out = gap[both & MIDDLE & (Y[None] > 1.0)], gap[both & ~MIDDLE]
                if not len(middle) or not len(out):
                    continue
                move = max(-sink - np.percentile(middle, 1), -0.01 - np.percentile(out, 0.5))
                root = (wing - back)[(wing < 5) & (back > -5) & MIDDLE & (Y[None] > 1.15) & (Y[None] < 1.65)]
                best.append((float(np.median(root)) + move, up, move, float(np.median(root))))
            if not best:
                continue
            now = min(best, key=lambda b: abs(b[1]))
            print("SEAT %s %s gap now %.3f (at this height back %.3f), best %.3f with up %.2f back %.3f" % (os.path.basename(path)[5:], moment, now[3], now[2], *min(best)[:3]), flush=True)


if __name__ == "__main__":
    main()
