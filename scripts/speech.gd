class_name Speech
extends RefCounted
## Picks what a boss or a Capataz says. It never repeats the last line of the same moment.

const LINES: int = 4

static var _last: Dictionary[String, int] = {}


static func pick(voice: String, moment: String) -> StringName:
	var group: String = "SAY_%s_%s" % [voice, moment]
	var line: int = (_last[group] + 1 + randi() % (LINES - 1)) % LINES if _last.has(group) else randi() % LINES
	_last[group] = line
	return "%s_%d" % [group, line + 1]
