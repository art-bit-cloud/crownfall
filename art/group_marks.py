"""Draws the marks of the group: the spectral eagle of the guard, the broken crown of the breach and the icons of the buffs.
python art/group_marks.py   writes assets/ui/group/*.svg. Everything is white: the shaders give the color."""
import math, os

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "ui", "group")


def path(points, extra=""):
    return '<path d="M' + " L".join("%.1f %.1f" % p for p in points) + 'Z" %s/>' % extra


def feather(x, y, angle, length, width, notch=0.0):
    """A blade that leaves (x, y): narrow root, belly at two thirds, point bent to the back."""
    c, s = math.cos(angle), math.sin(angle)
    side = [(0.0, 0.32), (0.30, 0.46), (0.62, 0.50), (0.86, 0.34), (1.0, 0.0)]
    pts = [(length * a, width * b) for a, b in side] + [(length * a, -width * b * 0.8) for a, b in reversed(side[:-1])]
    if notch:
        pts.insert(3, (length * 0.80, width * 0.12))
    return [(x + c * u - s * v, y + s * u + c * v) for u, v in pts]


def eagle():
    """Wings open, head turned to its right, as on a coat of arms. 1024 x 768, the middle at x = 512."""
    parts = []
    for side in (-1, 1):
        def put(pts):
            parts.append(path([(512 + side * a, b) for a, b in pts]))
        # the bone of the wing, from the shoulder up to the wrist and out
        arm = [(58, 300), (130, 215), (215, 140), (318, 98), (400, 96)]
        def on_arm(t):
            u = t * (len(arm) - 1)
            i = min(int(u), len(arm) - 2)
            f = u - i
            return (arm[i][0] + (arm[i + 1][0] - arm[i][0]) * f, arm[i][1] + (arm[i + 1][1] - arm[i][1]) * f)
        n = 11
        for i in range(n):  # the long feathers
            t = i / (n - 1)
            x, y = on_arm(0.12 + 0.88 * t)
            put(feather(x, y + 34, math.radians(98 - 74 * t ** 1.35), 250 + 130 * math.sin(math.pi * (0.25 + 0.55 * t)), 50, 1))
        for i in range(9):  # the short ones over them
            t = i / 8
            x, y = on_arm(0.05 + 0.90 * t)
            put(feather(x, y + 8, math.radians(100 - 66 * t), 128 - 26 * t, 38))
        top = [(46, 322), (52, 268), (122, 188), (208, 112), (316, 66), (404, 60), (440, 84), (404, 112), (322, 124), (226, 166), (146, 238), (92, 316)]
        put(top)
        for i in range(4):  # the tail
            put(feather(6 + i * 15, 520, math.radians(88 - i * 13), 205 - i * 14, 40))
        # leg and claws
        put([(34, 500), (78, 520), (112, 566), (100, 580), (62, 552), (30, 536)])
        for k in range(3):
            put(feather(104, 572, math.radians(20 + k * 42), 50, 15))
    # breast in scales
    parts.append(path([(512, 232), (560, 268), (576, 340), (562, 430), (530, 512), (512, 534), (494, 512), (462, 430), (448, 340), (464, 268)]))
    cuts = []
    for row in range(5):
        for col in range(-2, 3):
            x = 512 + (col + (row % 2) * 0.5) * 25
            y = 318 + row * 38
            if abs(x - 512) < 50 - row * 6:
                cuts.append('<path d="M%.0f %.0f q12 26 24 0" fill="none" stroke="#000" stroke-width="5"/>' % (x - 12, y))
    # neck and head, that looks to one side
    head = [(470, 280), (462, 226), (474, 178), (506, 148), (546, 146), (576, 164), (612, 176), (628, 200), (620, 226), (604, 206),
            (578, 206), (560, 218), (556, 246), (566, 282), (512, 306)]
    head_svg = path(head) + '<circle cx="556" cy="178" r="7" fill="#000"/><path d="M582 184 L616 192" stroke="#000" stroke-width="4"/>'
    crest = "".join(path(feather(x, y, math.radians(a), 62, 20)) for x, y, a in [(478, 190, 205), (474, 218, 188), (474, 248, 172)])
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="576" viewBox="-146 10 1316 740">'
            '<g fill="#fff" stroke="#000" stroke-width="6" stroke-linejoin="round">%s%s%s%s</g></svg>' % ("".join(parts), "".join(cuts), crest, head_svg))


def crown():
    """The crown split by a crack that goes through it. The halves lean apart."""
    left = [(38, 196), (20, 78), (70, 122), (96, 46), (122, 108), (118, 140), (134, 158), (112, 196)]
    right = [(218, 196), (236, 78), (186, 122), (164, 40), (140, 100), (138, 132), (152, 152), (132, 196)]
    band_l = [(42, 210), (112, 210), (120, 226), (108, 238), (46, 238)]
    band_r = [(214, 210), (134, 210), (142, 226), (128, 238), (210, 238)]
    g = '<g transform="rotate(-6 60 220)">%s%s<circle cx="20" cy="70" r="11"/><circle cx="96" cy="38" r="11"/></g>' % (path(left), path(band_l))
    h = '<g transform="rotate(5 200 220)">%s%s<circle cx="236" cy="70" r="11"/><circle cx="164" cy="32" r="11"/></g>' % (path(right), path(band_r))
    return '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="-14 -14 284 284"><g fill="#fff">%s%s</g></svg>' % (g, h)


def icon(body):
    return '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128"><g fill="#fff" stroke-linejoin="round" stroke-linecap="round">%s</g></svg>' % body


ICONS = {
    # a shield with a wing cut in it
    "guard": '<path fill-rule="evenodd" d="M64 12 L108 26 V62 C108 90 88 108 64 118 C40 108 20 90 20 62 V26Z M64 24 L31 35 V62 C31 83 46 97 64 106 C82 97 97 83 97 62 V35Z"/>'
             '<path d="M58 44 L38 42 Q40 52 50 56 L41 57 Q46 66 55 67 L49 71 Q56 78 60 74 L64 92 L68 74 Q72 78 79 71 L73 67 Q82 66 87 57 L78 56 Q88 52 90 42 L70 44 L64 36Z"/>',
    # a blade that points up, with two strokes of force
    "might": '<path d="M64 10 L76 26 V78 H52 V26Z"/><path d="M38 82 H90 V92 H70 V116 H58 V92 H38Z"/><path d="M30 60 L42 44 V56 L30 72Z M98 60 L86 44 V56 L98 72Z M30 38 L42 22 V34 L30 50Z M98 38 L86 22 V34 L98 50Z"/>',
    # a winged heel
    "haste": '<path d="M52 24 L78 24 L80 66 Q104 76 112 92 L112 104 H50Z"/><path d="M46 34 L10 26 Q18 42 44 46Z M46 52 L14 50 Q22 64 45 64Z M46 70 L22 72 Q30 83 47 81Z"/>',
    # a drop with a cross
    "mend": '<path fill-rule="evenodd" d="M64 10 C86 40 102 58 102 80 A38 38 0 0 1 26 80 C26 58 42 40 64 10Z M56 58 V74 H40 V88 H56 V104 H72 V88 H88 V74 H72 V58Z"/>',
}

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    files = {"eagle": eagle(), "crown_broken": crown(), **{k: icon(v) for k, v in ICONS.items()}}
    for name, text in files.items():
        with open(os.path.join(OUT, name + ".svg"), "w", newline="\n") as f:
            f.write(text)
    print(", ".join(files))
