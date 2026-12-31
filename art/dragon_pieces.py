"""The helm and the gloves of the dragon carry splinters of the pauldrons, which would stay in the air over the chest of another set.
They go to the chest of the dragon: the whole set stays the same, and each piece can be worn alone. Run it after art/bodies.py makes set_lava_*.
Usage: python art/dragon_pieces.py assets/models/set_lava_male.glb assets/models/set_lava_female.glb        Needs only Python."""
import array
import collections
import json
import math
import struct
import sys

KINDS = {5121: ("B", 1), 5123: ("H", 2), 5125: ("I", 4), 5126: ("f", 4)}
PARTS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
# what is higher than this on the gloves belongs to the arm
ELBOW = 1.285
# the axis of the neck, in depth, and how far from it the collar of the helm may go behind the head
NECK, REACH = 0.055, 0.095


def read(path):
    data = open(path, "rb").read()
    size = struct.unpack_from("<I", data, 12)[0]
    return json.loads(data[20:20 + size]), data[20 + size + 8:]


def values(doc, blob, index):
    accessor = doc["accessors"][index]
    view = doc["bufferViews"][accessor["bufferView"]]
    kind, wide = KINDS[accessor["componentType"]]
    parts = PARTS[accessor["type"]]
    assert view.get("byteStride", wide * parts) == wide * parts
    start = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
    found = array.array(kind)
    found.frombytes(blob[start:start + accessor["count"] * parts * wide])
    return found


def islands(points, corners, faces):
    names, same = {}, []
    for v in range(len(points) // 3):
        same.append(names.setdefault(tuple(round(c, 5) for c in points[3 * v:3 * v + 3]), len(names)))
    head = list(range(len(names)))

    def root(x):
        while head[x] != x:
            head[x] = head[head[x]]
            x = head[x]
        return x
    for t in faces:
        for q in (1, 2):
            head[root(same[corners[t + q]])] = root(same[corners[t]])
    groups = collections.defaultdict(list)
    for t in faces:
        groups[root(same[corners[t]])].append(t)
    return list(groups.values())


def face(points, corners, t):
    return tuple(sorted(tuple(round(c, 4) for c in points[3 * corners[t + q]:3 * corners[t + q] + 3]) for q in range(3)))


def tucked(x, y, z):
    """The wide collar of the helm goes in around the neck, so that it fits under any chest. The jaw, in front, stays."""
    far = math.hypot(x, z - NECK)
    side = math.degrees(math.atan2(abs(x), NECK - z))
    share = min(1, max(0, (side - 55) / 45)) * min(1, max(0, (1.75 - y) / 0.05))
    if far <= REACH or share == 0:
        return x, y, z
    pull = 1 - share * (1 - REACH / far)
    return x * pull, y, NECK + (z - NECK) * pull


def mend(path):
    doc, blob = read(path)
    parts = {n["name"]: doc["meshes"][n["mesh"]]["primitives"][0] for n in doc["nodes"] if "mesh" in n}
    chest = parts["Chest"]
    ground = {key: values(doc, blob, index) for key, index in chest["attributes"].items()}
    corners = array.array("I", values(doc, blob, chest["indices"]))
    known = {face(ground["POSITION"], corners, t) for t in range(0, len(corners), 3)}
    fresh = {}
    for name in ("Helm", "Arms"):
        part = parts[name]
        assert part["attributes"].keys() == chest["attributes"].keys()
        own = {key: values(doc, blob, index) for key, index in part["attributes"].items()}
        points, order = own["POSITION"], values(doc, blob, part["indices"])
        stay = [t for t in range(0, len(order), 3) if name == "Helm" or max(points[3 * order[t + q] + 1] for q in range(3)) < ELBOW]
        stay = sorted(t for group in islands(points, order, stay) if len(group) > 400 for t in group)
        kept, moved, renamed = set(stay), 0, {}
        if name == "Helm":
            slim = array.array("f")
            for v in range(0, len(points), 3):
                slim.extend(tucked(*points[v:v + 3]))
            # the chest gets the collar as it was
            kept = {t for t in stay if all(math.dist(slim[3 * order[t + q]:3 * order[t + q] + 3], points[3 * order[t + q]:3 * order[t + q] + 3]) < 0.004 for q in range(3))}
            fresh[part["attributes"]["POSITION"]] = slim
        for t in range(0, len(order), 3):
            if t in kept or face(points, order, t) in known:
                continue
            moved += 1
            for q in range(3):
                v = order[t + q]
                if v not in renamed:
                    renamed[v] = len(ground["POSITION"]) // 3
                    for key in ground:
                        width = PARTS[doc["accessors"][chest["attributes"][key]]["type"]]
                        ground[key].extend(own[key][width * v:width * v + width])
                corners.append(renamed[v])
        fresh[part["indices"]] = array.array("I", (order[t + q] for t in stay for q in range(3)))
        print("%s %s: %d faces leave, %d of them new to the chest" % (path, name, len(order) // 3 - len(stay), moved))
    fresh[chest["indices"]] = corners
    for key, index in chest["attributes"].items():
        fresh[index] = ground[key]
    out, views = bytearray(), []
    for index, accessor in enumerate(doc["accessors"]):
        data = fresh.get(index)
        old = doc["bufferViews"][accessor["bufferView"]]
        if data is None:
            data = values(doc, blob, index) if accessor["type"] in PARTS else None
        if data is None:
            # matrices: the joints of the skin
            start = old.get("byteOffset", 0) + accessor.get("byteOffset", 0)
            data = array.array("f", blob[start:start + accessor["count"] * 64])
        if index in fresh:
            accessor["count"] = len(data) // PARTS[accessor["type"]]
            if accessor["type"] == "SCALAR":
                accessor["componentType"] = 5125
            if "min" in accessor:
                accessor["min"] = [min(data[c::3]) for c in range(3)]
                accessor["max"] = [max(data[c::3]) for c in range(3)]
        accessor.pop("byteOffset", None)
        views.append({"buffer": 0, "byteOffset": len(out), "byteLength": len(data) * data.itemsize, **({"target": old["target"]} if "target" in old else {})})
        accessor["bufferView"] = len(views) - 1
        out += data.tobytes()
        out += b"\0" * (-len(out) % 4)
    for image in doc.get("images", []):
        old = doc["bufferViews"][image["bufferView"]]
        start = old.get("byteOffset", 0)
        views.append({"buffer": 0, "byteOffset": len(out), "byteLength": old["byteLength"]})
        image["bufferView"] = len(views) - 1
        out += blob[start:start + old["byteLength"]]
        out += b"\0" * (-len(out) % 4)
    doc["bufferViews"] = views
    doc["buffers"][0]["byteLength"] = len(out)
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as file:
        file.write(struct.pack("<4sIIII", b"glTF", 2, 28 + len(text) + len(out), len(text), 0x4E4F534A))
        file.write(text)
        file.write(struct.pack("<II", len(out), 0x004E4942))
        file.write(out)


if __name__ == "__main__":
    for item in sys.argv[1:]:
        mend(item)
