"""Scanned stone and earth for the opening, from Poly Haven (https://polyhaven.com, all of it CC0). Goes to art/polyhaven (not in git).
Usage: python art/fetch_field.py [sizes]     sizes: only tells how much it is. Writes art/FIELD_SOURCES.md."""
import hashlib
import json
import os
import sys
import urllib.request

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "polyhaven")
WANTED = {"rocks_ground_02": "4k", "brown_mud_02": "4k", "monastery_stone_floor": "4k", "stone_pathway_02": "4k", "rock_face_03": "4k", "rock_08": "4k"}
MAPS = {"Diffuse": "diff", "nor_gl": "nor_gl", "arm": "arm", "Displacement": "disp"}
MOST = 800e6


def get(url):
    assert url.startswith(("https://api.polyhaven.com/", "https://dl.polyhaven.org/")), url
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch"})).read()


plan = []
for name, size in WANTED.items():
    files = json.loads(get("https://api.polyhaven.com/files/" + name))
    for key, short in MAPS.items():
        one = files[key][size]["jpg"]
        plan.append((name, short, one["url"], one["size"], one["md5"]))
total = sum(p[3] for p in plan)
print("%d files, %.0f MB" % (len(plan), total / 1e6))
assert total < MOST
if "sizes" in sys.argv:
    sys.exit()
lines = ["# Texturas do Poly Haven usadas na abertura", "", "Licença: CC0 (https://polyhaven.com/license). Baixadas com `art/fetch_field.py`.", ""]
for name, short, url, size, md5 in plan:
    folder = os.path.join(OUT, name)
    os.makedirs(folder, exist_ok=True)
    path = os.path.join(folder, "%s_%s_4k.jpg" % (name, short))
    if not os.path.exists(path) or os.path.getsize(path) != size:
        data = get(url)
        assert hashlib.md5(data).hexdigest() == md5, url
        with open(path, "wb") as f:
            f.write(data)
    lines.append("- %s, %s: %s (%.1f MB)" % (name, short, url, size / 1e6))
with open(os.path.join(os.path.dirname(OUT), "FIELD_SOURCES.md"), "w", encoding="utf8") as f:
    f.write("\n".join(lines) + "\n")
print("DONE")
