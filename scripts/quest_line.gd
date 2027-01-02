class_name QuestLine
extends RefCounted
## The way to the Bispo de Cera: four contracts, one at a time, and then himself. Each one teaches a piece of his fight.
## Once in each match. After each of the first three something happens in the valley at once, without going back: the church is invaded,
## the inquisitor hunts the hero, the catacombs open. The contract is paid on the spot, and what happened after it is paid at the board.

const STEPS: Array[Dictionary] = [
	{"id": &"bells", "title": &"QUEST_BELLS", "about": &"QUEST_BELLS_ABOUT", "need": 3, "gold": 120, "xp": 90},
	{"id": &"church", "title": &"QUEST_CHURCH", "about": &"QUEST_CHURCH_ABOUT", "need": 1, "gold": 140, "xp": 110, "is_event": true},
	{"id": &"candles", "title": &"QUEST_CANDLES", "about": &"QUEST_CANDLES_ABOUT", "need": 1, "gold": 160, "xp": 120},
	{"id": &"inquisitor", "title": &"QUEST_INQUISITOR", "about": &"QUEST_INQUISITOR_ABOUT", "need": 3, "gold": 190, "xp": 150, "is_event": true},
	{"id": &"wax", "title": &"QUEST_WAX", "about": &"QUEST_WAX_ABOUT", "need": 1, "gold": 200, "xp": 150},
	{"id": &"catacomb", "title": &"QUEST_CATACOMB", "about": &"QUEST_CATACOMB_ABOUT", "need": 1, "gold": 240, "xp": 190, "is_event": true},
	{"id": &"guard", "title": &"QUEST_GUARD", "about": &"QUEST_GUARD_ABOUT", "need": 1, "gold": 260, "xp": 200},
	{"id": &"bishop", "title": &"QUEST_BISHOP", "about": &"QUEST_BISHOP_ABOUT", "need": 1, "gold": 600, "xp": 400},
]

## The least that the enemies of the open world have: the level of who comes out of the castle, and more with each contract that is done.
## They also go up with the hero: WorldLevel.
const FIRST_LEVEL: int = 4
const LEVELS_EACH: int = 2

var step: int = 0
var done: int = 0


func is_over() -> bool:
	return step >= STEPS.size()


## Empty when there is nothing left.
func now() -> Dictionary:
	return {} if is_over() else STEPS[step]


func id() -> StringName:
	return &"" if is_over() else STEPS[step]["id"]


static func index_of(what: StringName) -> int:
	return STEPS.find_custom(func(one: Dictionary) -> bool: return one["id"] == what)


## Something that happens by itself, and not a contract.
func is_event() -> bool:
	return now().get("is_event", false)


## The contract is done, and something begins right after it.
func calls_event() -> bool:
	return is_done() and not is_event() and step + 1 < STEPS.size() and STEPS[step + 1].get("is_event", false)


func enemy_level() -> int:
	return FIRST_LEVEL + raised()


## How many levels the contracts already gave to the enemies.
func raised() -> int:
	var contracts: int = 0
	for i: int in step + int(is_done()):
		if not STEPS[i].get("is_event", false):
			contracts += 1
	return LEVELS_EACH * contracts


func is_done() -> bool:
	return not is_over() and done >= int(STEPS[step]["need"])


func note(what: StringName) -> bool:
	if what != id() or is_over() or is_done():
		return false
	done += 1
	return true


## The prize, and the next step comes. Empty when it is not done yet.
func claim(level: int) -> Dictionary:
	if not is_done():
		return {}
	var won: Dictionary = prize(level)
	step += 1
	done = 0
	return won


func prize(level: int) -> Dictionary:
	var more: float = 1.0 + Missions.GROWTH * (level - 1)
	return {} if is_over() else {"gold": roundi(STEPS[step]["gold"] * more), "xp": roundi(STEPS[step]["xp"] * more)}


## The step is kept by its name, so that another one may come between them.
func to_data() -> Dictionary:
	return {"step": String(STEPS[step]["id"]) if not is_over() else "over", "done": done}


static func from_data(data: Variant) -> QuestLine:
	var made: QuestLine = QuestLine.new()
	if not data is Dictionary:
		return made
	var asked: String = str(data.get("step", ""))
	if asked == "over":
		made.step = STEPS.size()
	for i: int in STEPS.size():
		if String(STEPS[i]["id"]) == asked:
			made.step = i
			made.done = clampi(int(data.get("done", 0)), 0, int(STEPS[i]["need"]))
	return made
