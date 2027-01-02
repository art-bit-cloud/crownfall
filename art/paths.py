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
        "inquisitor": {"attack_" + n: "attacks/inquisitor_" + n for n in ("hand", "rake")},
        "penitent": {"attack_" + n: "attacks/penitent_" + n for n in ("claw", "slam", "spit")},
        "stump": {"attack_" + n: "attacks/stump_" + n for n in ("root", "sweep", "stomp")},
        "crossbow": {"roll": "tempers/crossbow"},
        "minotaur": {**{"attack_" + n: "attacks/minotaur_" + n for n in ("gore", "punch", "backhand", "stomp")}, "roll": "tempers/minotaur"},
        "cyclops": {"attack_" + n: "attacks/cyclops_" + n for n in ("punch", "backhand", "slam", "stomp")}}
# who grew after the clips were made
GROWS = {"cyclops": 1.45}
for kind, clips in GOES.items():
    with open(os.path.join(HERE, "tripo", kind + "_paths.json")) as f:
        found = json.load(f)
    for clip, name in clips.items():
        where = os.path.join(HERE, "..", "data", name + ".tres")
        with open(where, encoding="utf8") as f:
            text = f.read()
        if kind in GROWS:
            # the giant takes longer: as many ticks as the attack has, at an even pace
            ticks = sum(int(re.search(r"%s_ticks = (\d+)" % part, text).group(1)) for part in ("startup", "active", "recovery"))
            track, last = found[clip], len(found[clip]) - 1
            at = [min(t * last / ticks, last) for t in range(ticks + 1)]
            found[clip] = [round((track[int(s)] + (track[min(int(s) + 1, last)] - track[int(s)]) * (s % 1)) * GROWS[kind], 3) for s in at]
        text, times = re.subn(r"path = PackedFloat32Array\(.*\)", "path = PackedFloat32Array(%s)" % ", ".join("%g" % y for y in found[clip]), text)
        assert times == 1, where
        with open(where, "w", encoding="utf8", newline="\n") as f:
            f.write(text)
        print("%s: %.2f m in %d ticks" % (name, found[clip][-1], len(found[clip]) - 1))
