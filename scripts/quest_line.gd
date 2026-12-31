class_name QuestLine
extends RefCounted
## The way to the Bispo de Cera: four contracts, one at a time, and then himself. Each one teaches a piece of his fight.
## Once in each match. The prize is taken at the board, and only then the next one comes.

const STEPS: Array[Dictionary] = [
	{"id": &"bells", "title": &"QUEST_BELLS", "about": &"QUEST_BELLS_ABOUT", "need": 3, "gold": 120, "xp": 90},
	{"id": &"candles", "title": &"QUEST_CANDLES", "about": &"QUEST_CANDLES_ABOUT", "need": 1, "gold": 160, "xp": 120},
	{"id": &"wax", "title": &"QUEST_WAX", "about": &"QUEST_WAX_ABOUT", "need": 1, "gold": 200, "xp": 150},
	{"id": &"guard", "title": &"QUEST_GUARD", "about": &"QUEST_GUARD_ABOUT", "need": 1, "gold": 260, "xp": 200},
	{"id": &"bishop", "title": &"QUEST_BISHOP", "about": &"QUEST_BISHOP_ABOUT", "need": 1, "gold": 600, "xp": 400},
]

## Between the prize of one contract and the next one on the board, in seconds of game. The bishop does not wait: the way to him is open.
const REST: float = 300.0
## The enemies of the open world begin at the level of who comes out of the castle, and go up with each contract that is done.
const FIRST_LEVEL: int = 4
const LEVELS_EACH: int = 2
## The Dark Hunt: with the bishop fallen, the portal asks how strong the world comes, in steps up to the last level.
const DARK_STEPS: int = 4
const DARK_LEVELS: int = 4
const DARK_GOLD: float = 0.15
## How much more often each step gives a rare or an epic one.
const DARK_LUCK: float = 0.2

var step: int = 0
var done: int = 0
var rest: float = 0.0
## The step of the Dark Hunt that he chose. Zero is the world as it was.
var dark: int = 0


func is_over() -> bool:
	return step >= STEPS.size()


## Empty when there is nothing left.
func now() -> Dictionary:
	return {} if is_over() else STEPS[step]


## Empty too while the next one has not come.
func id() -> StringName:
	return &"" if is_over() or is_resting() else STEPS[step]["id"]


func is_resting() -> bool:
	return rest > 0.0


## True when the next contract has just come.
func pass_time(seconds: float) -> bool:
	if not is_resting():
		return false
	rest = maxf(rest - seconds, 0.0)
	return not is_resting()


func clock() -> String:
	var left: int = ceili(rest)
	return "%d:%02d" % [left / 60, left % 60]


func enemy_level() -> int:
	return FIRST_LEVEL + raised()


## How many levels the contracts and the Dark Hunt already gave to the enemies.
func raised() -> int:
	return LEVELS_EACH * (step + int(is_done())) + DARK_LEVELS * dark


## The level of the enemies with another step of the Dark Hunt.
func level_with(steps: int) -> int:
	return enemy_level() + DARK_LEVELS * (steps - dark)


func has_beaten_bishop() -> bool:
	return is_over() or STEPS[step]["id"] == &"bishop" and is_done()


func go_dark(steps: int) -> void:
	dark = clampi(steps, 0, DARK_STEPS) if has_beaten_bishop() else 0


func more_gold(gold: int) -> int:
	return roundi(gold * (1.0 + DARK_GOLD * dark))


func enemy_health() -> float:
	return Formulas.wild_health(enemy_level()) / Formulas.wild_health(FIRST_LEVEL)


func enemy_harm() -> float:
	return Formulas.wild_harm(enemy_level()) / Formulas.wild_harm(FIRST_LEVEL)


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
	rest = 0.0 if is_over() or STEPS[step]["id"] == &"bishop" else REST
	return won


func prize(level: int) -> Dictionary:
	var more: float = 1.0 + Missions.GROWTH * (level - 1)
	return {} if is_over() else {"gold": roundi(STEPS[step]["gold"] * more), "xp": roundi(STEPS[step]["xp"] * more)}


## The step is kept by its name, so that another one may come between them.
func to_data() -> Dictionary:
	return {"step": String(STEPS[step]["id"]) if not is_over() else "over", "done": done, "rest": rest, "dark": dark}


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
			if made.done == 0 and made.id() != &"bishop":
				var kept: Variant = data.get("rest", 0.0)
				made.rest = clampf(kept, 0.0, REST) if kept is float or kept is int else 0.0
	var steps: Variant = data.get("dark", 0)
	made.go_dark(int(steps) if steps is float or steps is int else 0)
	return made
