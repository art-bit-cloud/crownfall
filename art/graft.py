"""Takes some clips of a model and puts them in the place of the ones with the same names in another one with the same skeleton. Nothing else
changes, and a clip that the first does not have goes in as a new one: the clips of hero.glb that art/guard_ahead.py and art/sword_stance.py corrected stay as they are.
Usage: blender -b --factory-startup --python art/graft.py -- old.glb new.glb after.glb relax,walk,..."""
import copy
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from guard_ahead import Model


def main():
    before, donor, after, names = sys.argv[sys.argv.index("--") + 1:]
    old, new = Model(before), Model(donor)
    for name in old.name:
        a, b = (m.nodes[m.name[name]].get("translation", [0, 0, 0]) for m in (old, new))
        assert max(abs(x - y) for x, y in zip(a, b)) < 1e-3, "%s is in another place" % name
    clips = {c["name"]: c for c in new.json["animations"]}
    place = {c["name"]: i for i, c in enumerate(old.json["animations"])}
    for name in names.split(","):
        clip = copy.deepcopy(clips[name])
        blocks = {}
        for sampler in clip["samplers"]:
            for key in ("input", "output"):
                source = sampler[key]
                if source not in blocks:
                    values = new.view(source)
                    blocks[source] = old.add(values)
                    accessor = old.json["accessors"][blocks[source]]
                    accessor["type"] = new.json["accessors"][source]["type"]
                    if key == "input":
                        accessor["min"], accessor["max"] = [float(values.min())], [float(values.max())]
                sampler[key] = blocks[source]
        for channel in clip["channels"]:
            channel["target"]["node"] = old.name[new.nodes[channel["target"]["node"]]["name"]]
        if name in place:
            old.json["animations"][place[name]] = clip
        else:
            old.json["animations"].append(clip)
        print("GRAFT %s: %d channels" % (name, len(clip["channels"])))
    old.save(after)


if __name__ == "__main__":
    main()
