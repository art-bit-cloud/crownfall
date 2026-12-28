"""The loose ends of the chain of the mace: a second UV says how loose each point is (u) and to which end it belongs (v, 1 to 3, in quarters).
The pivots are in scenes/enemies/vharog/vharog_chain.gd."""
import heapq
import math
from collections import defaultdict

# Where the tip is looked for (x, y, z), the length, and the thinnest radius that is still chain.
ENDS = [((-.08, .44, -.12), .33, .100), ((-.17, .60, .03), .22, .125), ((.23, .82, .02), .27, .165)]


def loosen(thing):
    mesh = thing.data
    places, welded = {}, []
    for v in mesh.vertices:
        welded.append(places.setdefault(tuple(round(c, 4) for c in v.co), len(places)))
    where = {i: p for p, i in places.items()}
    near = defaultdict(set)
    for e in mesh.edges:
        a, b = (welded[i] for i in e.vertices)
        near[a].add(b)
        near[b].add(a)
    loose = {}
    for number, (tip, length, thin) in enumerate(ENDS, 1):
        allowed = {i for i, p in where.items() if math.hypot(p[0], p[2]) > thin}
        start = min(allowed, key=lambda i: math.dist(where[i], tip))
        far, heap = {start: 0.0}, [(0.0, start)]
        while heap:
            d, i = heapq.heappop(heap)
            if d > far[i]:
                continue
            for j in near[i]:
                n = d + math.dist(where[i], where[j])
                if j in allowed and n < length * 1.25 and n < far.get(j, 9):
                    far[j] = n
                    heapq.heappush(heap, (n, j))
        y0 = where[start][1]
        mine = {i: 1 - (where[i][1] - y0) / length for i in far if where[i][1] < y0 + length}
        q = [where[i] for i in mine]
        print("CHAIN", number, len(mine), "tip", where[start], "box", [(round(min(p[k] for p in q), 2), round(max(p[k] for p in q), 2)) for k in range(3)])
        for i, w in mine.items():
            if w > loose.get(i, (0, 0))[0]:
                loose[i] = (min(w, 1.0), number)
    layer = mesh.uv_layers.new(name="Loose")
    for loop in mesh.loops:
        w, number = loose.get(welded[loop.vertex_index], (0, 0))
        layer.data[loop.index].uv = (w, 1 - number / 4)
