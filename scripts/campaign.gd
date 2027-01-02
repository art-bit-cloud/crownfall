class_name Campaign
extends RefCounted
## The hunt of the seven kings: only the facts. What follows from them (the light of the crown, what is open) is asked, never written.
## It belongs to the world and not to the hero, so that a second player may one day come with his own hero to the world of the first.

## Where the story is, and where a saved match goes on: the way to the castle, its halls, the throne of the first king, the way down that he hid, and the hunt from the Captive Sky.
const CHAPTERS: Array[StringName] = [&"road", &"hall", &"throne", &"dungeon", &"hunt"]
const KINGS: int = 7
const FIRST_KING: StringName = &"king_1"
## The Bispo de Cera.
const BISHOP: StringName = &"king_2"
## The king of the circus, and what the hero takes from him (Session.gifts).
const JESTER: StringName = &"king_3"
const MASK: StringName = &"jester_mask"
const DAGGERS: StringName = &"jester_daggers"
## The Duelista de Espelhos, and Vharog, Senhor do Pântano.
const DUELIST: StringName = &"king_4"
const SWAMP: StringName = &"king_5"
## The kings whose way is already in the game.
const READY: Array[StringName] = [FIRST_KING, BISHOP, JESTER]
## The ones who have a name. The last two are still to be told, and stay in the shadow.
const NAMED: Array[StringName] = [FIRST_KING, BISHOP, JESTER, DUELIST, SWAMP]
## What the hero knows of a king: nothing, that he exists, the way to him, that he fell.
enum Standing { UNKNOWN, HEARD, OPEN, FALLEN }

var chapter: StringName = &"road"
## Who fell, and whose part of the crown is lit. The king falls at his throne; the part is lit when the hero comes to the crown.
var fallen: Array[StringName] = []
var crown: Array[StringName] = []
## Places that the portal opens, and scenes that were already seen.
var regions: Array[StringName] = []
var seen: Array[StringName] = []
## The level of the hero when each king fell.
var levels: Dictionary[StringName, int] = {}
## The last fire where he stood in this way out, in meters of the open world. INF: he is in the Sky Lobby.
var rest_at: Vector2 = Vector2.INF


## A number of king is only a name. It says nothing of who comes first.
static func is_king(id: StringName) -> bool:
	return String(id).begins_with("king_") and String(id).trim_prefix("king_").is_valid_int() \
			and int(String(id).trim_prefix("king_")) in range(1, KINGS + 1)


## The match of before the hunt: its hero already lived under the castle, so nothing is asked of him again.
static func from_before() -> Campaign:
	var old: Campaign = Campaign.new()
	old.chapter = &"hunt"
	old.fallen = [FIRST_KING]
	old.crown = [FIRST_KING]
	old.regions = [&"world"]
	old.seen = [&"intro", &"gate", &"crown_1"]
	return old


func has_fallen(king: StringName) -> bool:
	return king in fallen


## The gate of the circus is on the portal after the Bispo de Cera, until its king falls.
func hears_circus() -> bool:
	return has_fallen(BISHOP) and not has_fallen(JESTER)


## The chapters come one after the other, and each one has a king. Empty when all of them fell.
func king_now() -> StringName:
	for number: int in range(1, KINGS + 1):
		if not has_fallen(StringName("king_%d" % number)):
			return StringName("king_%d" % number)
	return &""


func standing(king: StringName) -> Standing:
	if has_fallen(king):
		return Standing.FALLEN
	var now: StringName = king_now()
	if king == now:
		return Standing.OPEN if king in READY else Standing.HEARD
	# once the hunt began, whoever comes after the king of now is already spoken of
	var is_next: bool = now in READY and now != FIRST_KING and String(king) == "king_%d" % (int(String(now).trim_prefix("king_")) + 1)
	return Standing.HEARD if is_next and king in NAMED else Standing.UNKNOWN


## Some king fell and his part of the crown was not lit yet: that is seen in the lobby.
func owes_light() -> bool:
	return fallen.any(func(king: StringName) -> bool: return king not in crown)


## True when it is the first time.
func fell(king: StringName, hero_level: int = 0) -> bool:
	if not is_king(king) or not _add(fallen, king):
		return false
	if hero_level > 0:
		levels[king] = hero_level
	return true


## Only the part of a king that fell.
func light(king: StringName) -> bool:
	return has_fallen(king) and _add(crown, king)


func open(region: StringName) -> bool:
	return _add(regions, region)


func has_seen(scene: StringName) -> bool:
	return scene in seen


func see(scene: StringName) -> bool:
	return _add(seen, scene)


func go_to(next: StringName) -> void:
	assert(next in CHAPTERS)
	chapter = next


func to_data() -> Dictionary:
	return {"chapter": String(chapter), "fallen": fallen.map(_word), "crown": crown.map(_word), "regions": regions.map(_word), "seen": seen.map(_word),
			"levels": levels.duplicate(), "rest_at": [rest_at.x, rest_at.y] if rest_at.is_finite() else []}


## What does not make sense is left out, and nobody stays closed out of his match because of it.
static func from_data(data: Variant) -> Campaign:
	if not data is Dictionary:
		return from_before()
	var made: Campaign = Campaign.new()
	for id: StringName in _names(data.get("fallen")):
		made.fell(id)
	for id: StringName in _names(data.get("crown")):
		made.light(id)
	for id: StringName in _names(data.get("regions")):
		made.open(id)
	for id: StringName in _names(data.get("seen")):
		made.see(id)
	if data.get("levels") is Dictionary:
		for id: Variant in data["levels"]:
			var level: Variant = data["levels"][id]
			if made.has_fallen(StringName(str(id))) and (level is float or level is int):
				made.levels[StringName(str(id))] = clampi(int(level), 1, Formulas.MAX_LEVEL)
	var at: Variant = data.get("rest_at")
	if at is Array and at.size() == 2 and at.all(func(one: Variant) -> bool: return one is float or one is int):
		made.rest_at = Vector2(at[0], at[1])
	var asked: StringName = StringName(str(data.get("chapter", "")))
	made.chapter = asked if asked in CHAPTERS else (&"hunt" if made.has_fallen(FIRST_KING) else &"road")
	return made


static func _names(list: Variant) -> Array[StringName]:
	var names: Array[StringName] = []
	if list is Array:
		for one: Variant in list:
			if one is String:
				names.append(StringName(one))
	return names


static func _add(list: Array[StringName], one: StringName) -> bool:
	if one == &"" or one in list:
		return false
	list.append(one)
	return true


static func _word(one: StringName) -> String:
	return String(one)
