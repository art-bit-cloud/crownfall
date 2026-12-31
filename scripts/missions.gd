class_name Missions
extends RefCounted
## The board of the Sky Lobby: three missions at a time, what was done of each one, and what they pay.
## The prize is taken at the board; then another mission takes its place, in turns.

const OPEN: int = 3
## need: how many times. gold and xp: at level 1; each level pays GROWTH more. The battles only exist in the branch "batalhas": with them, turn it on.
const ALL: Dictionary[StringName, Dictionary] = {
	&"packs": {"title": &"MISSION_PACKS", "about": &"MISSION_PACKS_ABOUT", "need": 3, "gold": 60, "xp": 40, "ready": true},
	&"leader": {"title": &"MISSION_LEADER", "about": &"MISSION_LEADER_ABOUT", "need": 1, "gold": 80, "xp": 60, "ready": true},
	&"battle": {"title": &"MISSION_BATTLE", "about": &"MISSION_BATTLE_ABOUT", "need": 1, "gold": 70, "xp": 50, "ready": false},
	&"slay": {"title": &"MISSION_SLAY", "about": &"MISSION_SLAY_ABOUT", "need": 15, "gold": 60, "xp": 50, "ready": true},
	&"ruin": {"title": &"MISSION_RUIN", "about": &"MISSION_RUIN_ABOUT", "need": 1, "gold": 50, "xp": 40, "ready": true},
	&"chest": {"title": &"MISSION_CHEST", "about": &"MISSION_CHEST_ABOUT", "need": 1, "gold": 40, "xp": 30, "ready": true},
	&"deep": {"title": &"MISSION_DEEP", "about": &"MISSION_DEEP_ABOUT", "need": 1, "gold": 100, "xp": 80, "ready": true},
}
const GROWTH: float = 0.2

## The ones on the board and how much of each was done.
var open: Array[StringName] = []
var done: Dictionary[StringName, int] = {}
## The last one that came to the board, so that the turn goes on after a save.
var _last: StringName = &""


func _init() -> void:
	_fill()


func is_done(id: StringName) -> bool:
	return done.get(id, 0) >= int(ALL[id]["need"])


func any_done() -> bool:
	return open.any(is_done)


## Something of this kind happened. True when it counted for a mission of the board.
func note(id: StringName) -> bool:
	if not id in open or is_done(id):
		return false
	done[id] = done.get(id, 0) + 1
	return true


## Takes it off the board and brings the next. Empty when it is not done yet.
func claim(id: StringName, level: int) -> Dictionary:
	if not id in open or not is_done(id):
		return {}
	var place: int = open.find(id)
	var next: StringName = _next()
	done.erase(id)
	open[place] = next
	_last = next
	return prize(id, level)


static func prize(id: StringName, level: int) -> Dictionary:
	var more: float = 1.0 + GROWTH * (level - 1)
	return {"gold": roundi(ALL[id]["gold"] * more), "xp": roundi(ALL[id]["xp"] * more)}


func to_data() -> Dictionary:
	var counts: Dictionary = {}
	for id: StringName in done:
		counts[String(id)] = done[id]
	return {"open": open.map(func(id: StringName) -> String: return String(id)), "done": counts, "last": String(_last)}


## What does not exist any more is left out, and the board is filled again.
static func from_data(data: Variant) -> Missions:
	var made: Missions = Missions.new()
	if not data is Dictionary or not data.get("open") is Array:
		return made
	made.open.clear()
	for word: Variant in data["open"]:
		var id: StringName = StringName(str(word))
		if _is_ready(id) and not id in made.open and made.open.size() < OPEN:
			made.open.append(id)
	var counts: Variant = data.get("done")
	if counts is Dictionary:
		for id: StringName in made.open:
			var count: int = clampi(int(counts.get(String(id), 0)), 0, int(ALL[id]["need"]))
			if count > 0:
				made.done[id] = count
	made._last = StringName(str(data.get("last", "")))
	made._fill()
	return made


static func _is_ready(id: StringName) -> bool:
	return ALL.has(id) and ALL[id]["ready"]


func _fill() -> void:
	while open.size() < OPEN:
		_last = _next()
		open.append(_last)


func _next() -> StringName:
	var ids: Array = ALL.keys()
	var from: int = ids.find(_last)
	for i: int in ids.size():
		var id: StringName = ids[(from + 1 + i) % ids.size()]
		if _is_ready(id) and not id in open:
			return id
	return &""
