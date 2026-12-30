"""Writes what each movement travels (art/tripo/<kind>_paths.json, from whole.py) in the data of the game. python art/paths.py"""
import json
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
# kind: {clip: file of data}
GOES = {"thief": {"attack_chop": "attacks/thief_chop", "attack_sweep": "attacks/thief_sweep", "attack_thrust": "attacks/thief_thrust",
                  "attack_spin": "attacks/thief_spin", "riposte": "attacks/thief_counter", "roll": "tempers/skeleton"},
        "ember": {"roll": "tempers/ember"},
        "zombie": {"attack_" + n: "attacks/zombie_" + n for n in ("claw", "slam", "bite", "vomit", "grab")},
        "minotaur": {**{"attack_" + n: "attacks/minotaur_" + n for n in ("gore", "punch", "backhand", "stomp")}, "roll": "tempers/minotaur"}}
for kind, clips in GOES.items():
    with open(os.path.join(HERE, "tripo", kind + "_paths.json")) as f:
        found = json.load(f)
    for clip, name in clips.items():
        where = os.path.join(HERE, "..", "data", name + ".tres")
        with open(where, encoding="utf8") as f:
            text = f.read()
        text, times = re.subn(r"path = PackedFloat32Array\(.*\)", "path = PackedFloat32Array(%s)" % ", ".join("%g" % y for y in found[clip]), text)
        assert times == 1, where
        with open(where, "w", encoding="utf8", newline="\n") as f:
            f.write(text)
        print("%s: %.2f m in %d ticks" % (name, found[clip][-1], len(found[clip]) - 1))
