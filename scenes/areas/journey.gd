class_name Journey
extends Node3D
## The way of a new match through the open field, from the hero of the title to the gate of the castle. Everything that the game has is
## explained once, where it is needed: stones of the old guard with a spirit that shows it, a broken cart, a chest, and packs to try it on.
## A lesson goes away when it was done, never by time, and nothing stops the game: who runs past everything still arrives.

## The hero came to the gate.
signal arrived

## After the guard falls, the bars wait a little.
const GATE_SECONDS: float = 1.8
## Nobody walks farther than this from the middle of the field.
const EDGE: float = 470.0
## The cart in the middle of the road: where, and what stands around it: mesh, place from the cart, size, turn.
const CART: Vector2 = Vector2(28.5, -55.5)
const LOAD: Array[Array] = [["wooden_crate_01", Vector2(-1.9, 1.6), 0.80, 20.0], ["wooden_crate_02", Vector2(-2.7, 0.5), 0.72, -35.0], ["old_barrel", Vector2(1.9, 2.2), 0.95, 0.0], ["wooden_crate_01", Vector2(2.5, 0.9), 0.66, 62.0]]
## Beside the road: where, to where the road goes there, and which lesson.
const STONES: Array[Array] = [
	[Vector2(16.6, -28.4), Vector2(0.52, -0.85), Waystone.Rune.DODGE, Lesson.DODGE],
	[Vector2(37.6, -86.0), Vector2(0.10, -1.0), Waystone.Rune.AIM, Lesson.AIM],
	[Vector2(17.0, -152.0), Vector2(0.04, -1.0), Waystone.Rune.SKILLS, Lesson.SKILLS],
	[Vector2(36.5, -201.0), Vector2(0.74, -0.67), Waystone.Rune.POTION, Lesson.POTION],
]
const CHEST: Vector2 = Vector2(108.0, -235.6)
const CHEST_REACH: float = 2.6
const CHEST_COINS: int = 8
const CHEST_GOLD: int = 5
## Who rises from the ground when the hero comes: where the middle of the pack is, and who.
const PACKS: Array[Array] = [
	[Vector2(25.5, -114.0), [Arena.THIEF]],
	[Vector2(14.0, -181.0), [Arena.THIEF, Arena.THIEF, Arena.THIEF]],
	[Vector2(147.0, -274.0), [Arena.THIEF, Arena.THIEF, Arena.THIEF, Arena.EMBER]],
]
const PACK_SEEN: float = 20.0
const PACK_ROOM: float = 2.3
const NEAR: float = 13.0
## Crows on the ground: they fly when the hero comes near.
const CROWS: Array[Vector2] = [Vector2(3.2, -17.0), Vector2(4.6, -18.4), Vector2(2.6, -19.6), Vector2(27.0, -51.0), Vector2(30.6, -52.4), Vector2(33.0, -92.0), Vector2(35.5, -94.0), Vector2(14.0, -150.0), Vector2(12.0, -153.0), Vector2(60.0, -224.0), Vector2(63.0, -226.5), Vector2(152.0, -300.0), Vector2(149.5, -303.0)]
const SCARED: float = 7.5
const WALKED: float = 7.0
const TURNED: float = 1.4
const GUIDE_SECONDS: float = 6.0
## How long what he has just found comes before the other lessons.
const FIND_SECONDS: float = 14.0
const FALL_SECONDS: float = 2.6
const LOW_HEALTH: float = 0.55

enum Lesson { NONE = -1, MOVE, LOOK, DODGE, BREAK, EQUIP, AIM, SKILLS, POTION, CHEST, BAG, ROAD, ENTER }

const WAY: Array[StringName] = [&"move_forward", &"move_left", &"move_back", &"move_right"]
const TITLES: Dictionary[Lesson, StringName] = {
	Lesson.MOVE: &"", Lesson.LOOK: &"", Lesson.DODGE: &"SKILL_DODGE", Lesson.BREAK: &"LESSON_ATTACK", Lesson.EQUIP: &"LESSON_RARITY", Lesson.AIM: &"LESSON_AIM",
	Lesson.SKILLS: &"LESSON_SKILLS", Lesson.POTION: &"SKILL_POTION", Lesson.CHEST: &"LESSON_CHEST", Lesson.BAG: &"LESSON_BAG", Lesson.ROAD: &"", Lesson.ENTER: &"",
}
const ABOUTS: Dictionary[Lesson, StringName] = {
	Lesson.DODGE: &"ABOUT_DODGE", Lesson.BREAK: &"ABOUT_ATTACK", Lesson.EQUIP: &"ABOUT_RARITY", Lesson.AIM: &"ABOUT_AIM", Lesson.SKILLS: &"ABOUT_SKILLS",
	Lesson.POTION: &"ABOUT_POTION", Lesson.CHEST: &"ABOUT_CHEST", Lesson.BAG: &"ABOUT_BAG",
}

## What is on the screen now.
var arrival: Arrival = Arrival.new()
var _has_come: bool = false
var _gate_left: float = GATE_SECONDS
var lesson: Lesson = Lesson.NONE
var done: Dictionary[Lesson, bool] = {}

var _field: Field
var _player: Player
var _arena: Arena
var _hud: Hud
var _walked: float = 0.0
var _turned: float = 0.0
var _before: Vector3
var _yaw: float = 0.0
var _crows: Array[Crow] = []
var _stones: Array[Waystone] = []
var _loads: Array[Breakable] = []
var _chest: Node3D
var _is_over: bool = false
var _has_dropped: bool = false
var _worn: Array[ItemInstance] = []
## Skills already used, by the key.
var _used: Array[bool] = [false, false, false, false]
var _packs: Array[Array] = [[], [], []]
var _beaten: Array[bool] = [false, false, false]
## Where he stands up again after a fall.
var _safe: Vector2 = Vector2.ZERO
var _fall_left: float = 0.0
var _guide_left: float = 0.0
var _find_left: float = 0.0
var _lamp: OmniLight3D = OmniLight3D.new()
var _written: String = ""
var intro: MidlandScene


func begin(field: Field, player: Player, arena: Arena, hud: Hud, rig: CameraRig, bars: StoryBars) -> void:
	arrival.setup(field, player, arena, rig, bars)
	arrival.began.connect(_on_story_ended)
	add_child(arrival)
	_field = field
	_player = player
	_arena = arena
	_hud = hud
	_before = player.global_position
	_yaw = player.view_yaw
	arena.effects.surface_at = field.surface_at
	player.visual.stepped.connect(_on_stepped)
	for data: Array in LOAD:
		var crate: Breakable = Breakable.new()
		crate.mesh = load("res://assets/map/meshes/%s.res" % data[0])
		crate.size = data[2]
		crate.effects = arena.effects
		add_child(crate)
		var at: Vector2 = CART + data[1]
		crate.global_position = field.ground_point(at.x, at.y) + Vector3.DOWN * 0.03
		crate.rotation_degrees.y = data[3]
		crate.broken.connect(_on_broken)
		_loads.append(crate)
	for i: int in CROWS.size():
		var crow: Crow = Crow.new()
		crow.beat = i * 1.37
		add_child(crow)
		crow.global_position = field.ground_point(CROWS[i].x, CROWS[i].y)
		crow.rotation.y = i * 2.1
		_crows.append(crow)
	for data: Array in STONES:
		var stone: Waystone = Waystone.new()
		add_child(stone)
		stone.settle(field, data[0], data[1], data[2])
		_stones.append(stone)
	_chest = (load("res://scenes/props/gothic_chest.tscn") as PackedScene).instantiate()
	add_child(_chest)
	_chest.global_position = field.ground_point(CHEST.x, CHEST.y) + Vector3.DOWN * 0.04
	_chest.rotation.y = 0.25
	(_chest.get_node(^"Mesh") as MeshInstance3D).set_surface_override_material(0, load("res://assets/map/field/day_prop_chest.tres"))
	_lamp.light_color = Color(1.0, 0.72, 0.32)
	_lamp.light_energy = 2.2
	_lamp.omni_range = 3.2
	_lamp.position = Vector3(0.0, 1.0, 0.9)
	_chest.add_child(_lamp)
	Session.item_found.connect(_on_item_found)
	_worn = Session.inventory.equipped.duplicate()
	if Session.campaign.has_seen(&"gate"):
		_wait_at_gate()


## Who already saw the guard come out goes on in front of him, and not at the beginning of the road.
func _wait_at_gate() -> void:
	_has_come = true
	_beaten.fill(true)
	for what: Lesson in Lesson.values():
		if what not in [Lesson.NONE, Lesson.ENTER, Lesson.EQUIP, Lesson.BAG]:
			done[what] = true
	arrival.resume()


## The first look at the land. Behind the curtain, before the person takes the hero.
func show_land(rig: CameraRig, bars: StoryBars) -> void:
	intro = MidlandScene.new()
	intro.setup(_field, _crows, _player, rig, bars)
	add_child(intro)
	_hud.hide()
	intro.ended.connect(func() -> void:
		Session.campaign.see(&"intro")
		Session.save_now()
		_on_story_ended()
		intro.queue_free()
		intro = null)
	await intro.play()


func _exit_tree() -> void:
	if _player != null and _player.visual.stepped.is_connected(_on_stepped):
		_player.visual.stepped.disconnect(_on_stepped)


func _physics_process(delta: float) -> void:
	if _player == null or _is_over or intro != null or arrival.is_running or (_has_come and not arrival.is_done):
		return
	if _player.is_dead():
		_fall_left = FALL_SECONDS if _fall_left <= 0.0 else _fall_left - delta
		if _fall_left <= 0.0 or _fall_left == FALL_SECONDS:
			_write(Lesson.NONE)
		if _fall_left <= 0.0:
			_stand_up()
		return
	var here: Vector3 = _field.to_local(_player.global_position)
	var at: Vector2 = Vector2(here.x, here.z)
	if maxf(absf(at.x), absf(at.y)) > EDGE:
		_player.global_position = _field.to_global(Vector3(clampf(at.x, -EDGE, EDGE), here.y, clampf(at.y, -EDGE, EDGE)))
	for crow: Crow in _crows:
		if crow.global_position.distance_to(_player.global_position) < SCARED:
			crow.fly()
	_watch_hero()
	_watch_packs(at)
	if not done.has(Lesson.CHEST) and at.distance_to(CHEST) < CHEST_REACH:
		_open_chest()
	for i: int in STONES.size():
		if done.has(STONES[i][3]):
			_stones[i].finish()
		elif at.distance_to(STONES[i][0]) < NEAR + 5.0:
			_stones[i].wake(_player.hero)
			_safe = STONES[i][0] - (STONES[i][1] as Vector2).orthogonal() * 3.0
		else:
			_stones[i].rest()
	_guide_left -= delta
	_find_left -= delta
	_write(_choose(at))
	if not _has_come and arrival.is_reached(_player.global_position):
		_come()
		return
	if arrival.is_beaten() and _gate_left > 0.0:
		_gate_left -= delta
		if _gate_left <= 0.0:
			arrival.open_gate()
	if arrival.is_done and arrival.is_at_door(_player.global_position):
		_is_over = true
		_write(Lesson.NONE)
		arrived.emit()


## The story of the gate. What he did not beat on the way stays behind.
func _come() -> void:
	_has_come = true
	_write(Lesson.NONE)
	_beaten.fill(true)
	_guide_left = 0.0
	_find_left = 0.0
	_hud.hide()
	arrival.play()


func _on_story_ended() -> void:
	if arrival.is_done and Session.campaign.see(&"gate"):
		Session.save_now()
	_hud.show()
	_before = _player.global_position
	_yaw = _player.view_yaw


## What the hero did by himself counts, wherever he did it.
func _watch_hero() -> void:
	_walked += Vector2(_player.global_position.x - _before.x, _player.global_position.z - _before.z).length()
	_before = _player.global_position
	if not done.has(Lesson.MOVE) and _walked > WALKED:
		_finish(Lesson.MOVE)
		_turned = 0.0
	_turned += absf(angle_difference(_yaw, _player.view_yaw))
	_yaw = _player.view_yaw
	if done.has(Lesson.MOVE) and not done.has(Lesson.LOOK) and _turned > TURNED:
		_finish(Lesson.LOOK)
		_guide_left = GUIDE_SECONDS
	if _player.state == Player.State.DODGE:
		_finish(Lesson.DODGE)
	if _player.has_lock():
		_finish(Lesson.AIM)
	if _player.potion_ticks > 0:
		_finish(Lesson.POTION)
	var skills: Array[AttackData] = _player.hero.skills()
	var left: int = 0
	for i: int in skills.size():
		_used[i] = _used[i] or _player.skill_ticks[i] > 0
		left += 0 if _used[i] else 1
	if left == 0:
		_finish(Lesson.SKILLS)
	if Session.inventory.equipped[ItemData.Slot.WEAPON] != _worn[ItemData.Slot.WEAPON]:
		_finish(Lesson.EQUIP)
	if done.has(Lesson.CHEST) and Session.inventory.equipped[ItemData.Slot.ARMOR] != _worn[ItemData.Slot.ARMOR]:
		_finish(Lesson.BAG)


func _on_item_found(_item: ItemInstance, _gain: int) -> void:
	_find_left = FIND_SECONDS


func _finish(what: Lesson) -> void:
	if done.has(what):
		return
	done[what] = true
	if what == lesson:
		_arena.effects.play(&"ui_confirm")


## What helps now comes first: the potion when he is hurt, then what he has just found, then what is beside him.
func _choose(at: Vector2) -> Lesson:
	# beside a stone of something else only when it is serious
	var share: float = float(_player.health.health) / _player.health.max_health
	if not done.has(Lesson.POTION) and share < (LOW_HEALTH * 0.6 if not done.has(Lesson.SKILLS) and at.distance_to(STONES[2][0]) < NEAR + 20.0 else LOW_HEALTH):
		return Lesson.POTION
	if _find_left > 0.0 and not done.has(Lesson.EQUIP) and Session.inventory.best_for(ItemData.Slot.WEAPON) != null:
		return Lesson.EQUIP
	if _find_left > 0.0 and not done.has(Lesson.BAG) and done.has(Lesson.CHEST) and Session.inventory.best_for(ItemData.Slot.ARMOR) != null:
		return Lesson.BAG
	# at the castle only what helps in the fight is said, and then the way in
	if _has_come:
		return Lesson.ENTER if _gate_left <= 0.0 else Lesson.NONE
	for data: Array in STONES:
		if not done.has(data[3]) and at.distance_to(data[0]) < NEAR:
			return data[3]
	# the skills are tried on the pack, which is a little ahead of the stone
	if not done.has(Lesson.SKILLS) and _fights(1, at):
		return Lesson.SKILLS
	if not done.has(Lesson.AIM) and _fights(0, at):
		return Lesson.AIM
	if not done.has(Lesson.BREAK) and at.distance_to(CART) < NEAR:
		return Lesson.BREAK
	if not done.has(Lesson.CHEST) and at.distance_to(CHEST) < NEAR + 3.0:
		return Lesson.CHEST
	if not done.has(Lesson.MOVE):
		return Lesson.MOVE
	if not done.has(Lesson.LOOK):
		return Lesson.LOOK
	return Lesson.ROAD if _guide_left > 0.0 else Lesson.NONE


## The pack is up and he is still there.
func _fights(index: int, at: Vector2) -> bool:
	return not _packs[index].is_empty() and not _beaten[index] and at.distance_to(PACKS[index][0]) < PACK_SEEN + 6.0


## Only when something in it changed: another lesson, another device, a skill that was used.
func _write(next: Lesson) -> void:
	var hints: Array[Array] = _hints(next)
	var now: String = "%d %s" % [next, hints]
	if now == _written:
		return
	var is_new: bool = next != lesson
	_written = now
	lesson = next
	_hud.show_lesson(TITLES.get(next, &""), hints, ABOUTS.get(next, &""), is_new)


## Each one: what is written on the button, the text, and if it was done.
func _hints(what: Lesson) -> Array[Array]:
	var pad: bool = Settings.using_controller
	match what:
		Lesson.MOVE:
			return [["L" if pad else "".join(WAY.map(Settings.prompt)), &"LESSON_MOVE", false]]
		Lesson.LOOK:
			return [["R" if pad else "Mouse", &"LESSON_LOOK", false]]
		Lesson.DODGE:
			return [[Settings.prompt(&"dodge"), &"LESSON_DODGE", false]]
		Lesson.BREAK:
			return [[Settings.prompt(&"attack"), &"LESSON_BREAK", false]]
		Lesson.EQUIP:
			return [[Settings.prompt(&"equip" if _hud.has_card() else &"inventory"), &"LESSON_EQUIP" if _hud.has_card() else &"LESSON_OPEN_BAG", false]]
		Lesson.AIM:
			return [[Settings.prompt(&"lock"), &"LESSON_LOCK", false]]
		Lesson.SKILLS:
			var all: Array[Array] = []
			if pad:
				all = [[Settings.prompt(&"next_skill"), &"LESSON_PICK", false], [Settings.prompt(&"use_skill"), &"LESSON_USE", false]]
			for i: int in _player.hero.skills().size():
				all.append(["" if pad else Settings.key_or_button(Player.SKILLS[i]), _player.hero.key_of(i), _used[i]])
			return all
		Lesson.POTION:
			return [[Settings.prompt(&"potion"), &"LESSON_POTION", false]]
		Lesson.CHEST:
			return [["", &"LESSON_OPEN", false]]
		Lesson.BAG:
			return [[Settings.prompt(&"inventory"), &"LESSON_OPEN_BAG", false]]
		Lesson.ROAD:
			return [["", &"LESSON_ROAD", false]]
		Lesson.ENTER:
			return [["", &"LESSON_ENTER", false]]
	return []


func _watch_packs(at: Vector2) -> void:
	for i: int in PACKS.size():
		if _beaten[i]:
			continue
		if _packs[i].is_empty():
			if at.distance_to(PACKS[i][0]) < PACK_SEEN:
				_raise(i)
		elif not _arena.is_rising(_packs[i]) and _packs[i].all(func(enemy: Variant) -> bool: return not is_instance_valid(enemy) or not (enemy as Enemy).is_alive()):
			_beaten[i] = true
			_arena.effects.play(&"wave_clear")


func _raise(index: int) -> void:
	var scenes: Array = PACKS[index][1]
	var places: PackedVector3Array = []
	for i: int in scenes.size():
		var off: Vector2 = Vector2(PACK_ROOM if scenes.size() > 1 else 0.0, 0.0).rotated(TAU * i / scenes.size())
		var place: Vector2 = PACKS[index][0] + off
		places.append(_arena.to_local(_field.ground_point(place.x, place.y)) + Vector3.UP * 0.05)
	_arena.raise_pack(_packs[index], scenes, places)


## A fall costs only the way from the last stone. The pack that was not beaten rises again.
func _stand_up() -> void:
	_arena.clear_enemies()
	if arrival.is_done:
		arrival.again()
		_before = _player.global_position
		return
	for i: int in _packs.size():
		if not _beaten[i]:
			_packs[i] = []
	_player.respawn(_field.ground_point(_safe.x, _safe.y))
	_before = _player.global_position


func _open_chest() -> void:
	_finish(Lesson.CHEST)
	create_tween().tween_property(_lamp, ^"light_energy", 0.0, 1.2)
	_worn[ItemData.Slot.ARMOR] = Session.inventory.equipped[ItemData.Slot.ARMOR]
	var where: Vector3 = _chest.global_position + Vector3.UP * 0.1
	_arena.effects.play_at(&"inventory_open", where)
	for i: int in CHEST_COINS:
		_arena.drop(Pickup.Kind.GOLD, where, CHEST_GOLD)
	_arena.drop(Pickup.Kind.ITEM, where, 0, _find_of(ItemData.Slot.ARMOR, &"armor", Rarity.EPIC, 6))


## The first one always has a better weapon. The others have gold.
func _on_broken(where: Vector3) -> void:
	_finish(Lesson.BREAK)
	if not _has_dropped:
		_has_dropped = true
		_arena.drop(Pickup.Kind.ITEM, where, 0, _find_of(ItemData.Slot.WEAPON, &"sword_balanced", Rarity.RARE, 4))
	else:
		_arena.drop(Pickup.Kind.GOLD, where, 6)


## The same kind of thing that he wears, or the plain one, a little stronger and of a better rarity.
static func _find_of(slot: ItemData.Slot, id: StringName, rarity: int, more: int) -> ItemInstance:
	var now: ItemInstance = Session.inventory.equipped[slot]
	var power: int = now.power if now != null else Session.inventory.equipped[ItemData.Slot.WEAPON].power
	return ItemInstance.new(now.data if now != null else Session.CATALOG.find(id), rarity, power + more)


func _on_stepped(is_running: bool) -> void:
	_arena.effects.play_at(StringName("footstep_%s" % _field.surface_at(_player.global_position)), _player.global_position, 1.0 if is_running else 0.92)
