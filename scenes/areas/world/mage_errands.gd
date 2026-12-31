class_name MageErrands
extends Node3D
## The errand of the mages of the smoke in the open world. Who helped them once hears the offer; then come the herb, the stolen coal
## and the circle, one after the other, and at the end the hat and the look of the weapon. What was done is kept in Session.errand;
## what is only of this way out (guards, waves, the coal on the ground) begins again.

signal changed

enum Circle { AWAY, READY, WAVES, LOST, LIT }

## Flat places, away from the fires and from the packs of the other branches (ouro-e-missoes, niveis). Some are glades of the battles,
## and are kept from them while they are needed.
const HERB_PLACES: PackedVector2Array = [Vector2(-50.0, 530.0), Vector2(62.0, 626.0), Vector2(74.0, 898.0)]
const COAL_PLACE: Vector2 = Vector2(86.0, 826.0)
const CIRCLE_PLACE: Vector2 = Vector2(-34.0, 694.0)
const GUARDS: Array[Array] = [
	[Arena.THIEF, Arena.THIEF, Arena.EMBER],
	[Arena.ZOMBIE, Arena.ZOMBIE, Arena.THIEF],
	[Arena.MINOTAUR, Arena.THIEF],
]
const COAL_SIDES: Array = [[Arena.CYCLOPS], [Arena.MAGE, Arena.MAGE, Arena.MAGE], 1.6]
const WAVES: Array[Array] = [
	[Arena.THIEF, Arena.THIEF, Arena.THIEF],
	[Arena.ZOMBIE, Arena.THIEF, Arena.THIEF, Arena.ZOMBIE],
	[Arena.MINOTAUR, Arena.THIEF, Arena.EMBER, Arena.THIEF],
]
const WAKES: float = 24.0
const LEAVES: float = 62.0
const PICKS: float = 2.0
const TALKS: float = 4.5
## He waits this long for an answer, and gives up when the hero walks away.
const OFFER_TICKS: int = 60 * 40
const OFFER_REACH: float = 20.0
const CIRCLE_COMES: float = 46.0
const CIRCLE_ROOM: float = 2.3
## Inside it nobody sees the hero.
const SMOKE: float = 5.5
const WAVE_FROM: float = 13.0
const WAVE_EACH: int = 24
const WAVE_REST: int = 150
const GRUDGE_TICKS: int = 240
## What a blow does to the mages of the circle: they must hold while the hero fights.
const HARM_TO_MAGES: float = 0.16
const HERB: String = "res://assets/gear/smoke_herb.glb"
const JOINT: String = "res://scenes/gear/joint_sword.tscn"

var circle: Circle = Circle.AWAY
var wave: int = -1
## The name of what the key does here, or empty.
var near: StringName = &""
var guards: Array[Array] = [[], [], []]
var mages: Array[SmokeMage] = []
var foes: Array[Enemy] = []
## The one who asks and waits for the answer.
var asker: SmokeMage
var coal: Node3D

var _world: OpenWorld
var _player: Player
var _arena: Arena
var _hud: Hud
var _battles: Battles
var _herbs: Array[Node3D] = [null, null, null]
var _beaten: Array[bool] = [false, false, false]
var _joint: Node3D
var _paint: StandardMaterial3D
var _asked: int = 0
var _ticks: int = 0
var _rest: int = 0
var _to_come: Array[PackedScene] = []
var _grudges: Dictionary[Enemy, int] = {}
var _turns: EncounterDirector = EncounterDirector.new()


func begin(world: OpenWorld, player: Player, arena: Arena, hud: Hud, battles: Battles) -> void:
	_world = world
	_player = player
	_arena = arena
	_hud = hud
	_battles = battles
	add_child(_turns)
	battles.helped.connect(_on_helped)
	battles.body_fell.connect(_on_body_fell)
	_prepare()


func errand() -> MageErrand:
	return Session.errand


func _exit_tree() -> void:
	_show_near(&"")


## What the part that is open needs in the world.
func _prepare() -> void:
	_battles.reserved.clear()
	match errand().part:
		MageErrand.Part.HERBS:
			_battles.reserved.assign(HERB_PLACES)
		MageErrand.Part.COAL:
			_battles.reserved.append(COAL_PLACE)
		MageErrand.Part.CIRCLE:
			_battles.reserved.append(CIRCLE_PLACE)
	for i: int in HERB_PLACES.size():
		var is_wanted: bool = errand().part == MageErrand.Part.HERBS and not errand().herbs.has(i)
		if is_wanted and _herbs[i] == null:
			_herbs[i] = _make_herb(i)
		elif not is_wanted and _herbs[i] != null:
			_herbs[i].queue_free()
			_herbs[i] = null
	changed.emit()


## For the list under the small map. Empty when nothing is asked.
func missions() -> Array[Dictionary]:
	match errand().part:
		MageErrand.Part.HERBS:
			var left: Array[Vector2] = []
			for i: int in HERB_PLACES.size():
				if not errand().herbs.has(i):
					left.append(HERB_PLACES[i])
			return [{"title": tr(&"MISSION_HERBS") % [errand().herbs.size(), MageErrand.HERBS], "at": left[0], "is_done": false}]
		MageErrand.Part.COAL:
			var at: Vector2 = COAL_PLACE
			if is_instance_valid(coal):
				var place: Vector3 = _world.to_local(coal.global_position)
				at = Vector2(place.x, place.z)
			return [{"title": &"MISSION_COAL", "at": at, "is_done": false}]
		MageErrand.Part.CIRCLE:
			return [{"title": &"MISSION_CIRCLE", "at": CIRCLE_PLACE, "is_done": false}]
	return []


func _physics_process(_delta: float) -> void:
	if _player == null or HitStop.is_active():
		return
	_ticks += 1
	var here: Vector3 = _world.to_local(_player.global_position)
	var at: Vector2 = Vector2(here.x, here.z)
	var wanted: StringName = &""
	if asker != null:
		wanted = _wait_for_answer()
	if not _player.is_dead():
		match errand().part:
			MageErrand.Part.HERBS:
				_watch_herbs(at)
			MageErrand.Part.COAL:
				_watch_coal()
			MageErrand.Part.CIRCLE:
				if _watch_circle(at):
					wanted = &"MAGE_CIRCLE"
	_show_near(wanted if not _player.is_dead() else &"")


func _show_near(what: StringName) -> void:
	if near == what:
		return
	near = what
	if is_instance_valid(_hud):
		_hud.show_near(what, true)


## The key, while something is near.
func use() -> void:
	match near:
		&"MAGE_ACCEPT":
			errand().accept()
			Session.save_now()
			_arena.effects.play(&"ui_confirm")
			_speak(&"SAY_MAGE_HERBS")
			_let_go(asker, 3.0)
			asker = null
			_prepare()
		&"MAGE_CIRCLE":
			circle = Circle.WAVES
			wave = -1
			_rest = 60
			_arena.effects.play(&"ui_confirm")
			_speak(&"SAY_MAGE_BEGIN")


## When the hero falls. What was won stays; the rest begins again.
func gather() -> void:
	if is_instance_valid(asker):
		_let_go(asker, 0.0)
	asker = null
	for i: int in guards.size():
		_send_guards_away(i)
	_clear_circle()


#region The offer

## The battle is over and he helped. True keeps one of them there.
func _on_helped(mage: SmokeMage) -> void:
	errand().offer()
	if errand().part != MageErrand.Part.OFFERED:
		_battles.let_go(mage)
		return
	asker = mage
	_asked = _ticks
	_speak(&"SAY_MAGE_OFFER")


func _wait_for_answer() -> StringName:
	if not is_instance_valid(asker) or not asker.is_alive():
		asker = null
		return &""
	var far: float = asker.global_position.distance_to(_player.global_position)
	if far > OFFER_REACH or _ticks - _asked > OFFER_TICKS:
		_let_go(asker, 0.0)
		asker = null
		return &""
	return &"MAGE_ACCEPT" if far < TALKS else &""


func _let_go(mage: SmokeMage, seconds: float) -> void:
	if seconds <= 0.0:
		mage.leave_for_good()
		return
	var wait: Tween = mage.create_tween()
	wait.tween_interval(seconds)
	wait.tween_callback(mage.leave_for_good)


func _speak(line: StringName) -> void:
	_arena.enemy_spoke.emit("MAGE", line)


## They are not here, but their smoke is.
func _speak_from_far(line: StringName) -> void:
	SmokeCloud.puff(_arena.effects, _player.global_position + Vector3.UP * 1.3 + _player.get_facing() * 1.2, 8, 0.7)
	_speak(line)

#endregion
#region The herb

func _make_herb(index: int) -> Node3D:
	var herb: Node3D = (load(HERB) as PackedScene).instantiate()
	add_child(herb)
	herb.global_position = _world.ground_point(HERB_PLACES[index].x, HERB_PLACES[index].y)
	herb.rotation.y = index * 2.1
	herb.scale = Vector3.ONE * 1.4
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color(0.86, 0.95, 0.55)
	light.light_energy = 0.7
	light.omni_range = 4.5
	light.position = Vector3(0.0, 0.7, -0.9)
	light.distance_fade_enabled = true
	light.distance_fade_begin = 45.0
	herb.add_child(light)
	var breath: CPUParticles3D = SmokeLook.wisp(5, 2.6, 0.22, 0.10)
	breath.gravity = Vector3.UP * 0.35
	breath.position.y = 0.95
	herb.add_child(breath)
	return herb


func _watch_herbs(at: Vector2) -> void:
	for i: int in HERB_PLACES.size():
		if errand().herbs.has(i):
			continue
		var far: float = at.distance_to(HERB_PLACES[i])
		if not _beaten[i]:
			if guards[i].is_empty():
				if far < WAKES:
					_raise_guards(i)
			elif not _arena.is_rising(guards[i]) and guards[i].all(func(one: Variant) -> bool: return not _lives(one)):
				_beaten[i] = true
				_arena.effects.play(&"wave_clear")
			elif far > LEAVES:
				_send_guards_away(i)
		elif far < PICKS:
			_take_herb(i)
			return


func _take_herb(index: int) -> void:
	var is_last: bool = errand().find_herb(index)
	Session.save_now()
	_arena.effects.play(&"item_pickup")
	SmokeCloud.puff(_arena.effects, _herbs[index].global_position + Vector3.UP * 0.6, 8, 0.8)
	_hud.say_text(tr(&"HERB_FOUND") % [errand().herbs.size(), MageErrand.HERBS])
	if is_last:
		_speak_from_far(&"SAY_MAGE_COAL")
	_prepare()


func _raise_guards(index: int) -> void:
	var scenes: Array = GUARDS[index]
	var places: PackedVector3Array = []
	for i: int in scenes.size():
		var spot: Vector2 = HERB_PLACES[index] + Vector2(3.2, 0.0).rotated(TAU * i / scenes.size() + 0.4)
		places.append(_arena.to_local(_world.ground_point(spot.x, spot.y)) + Vector3.UP * 0.05)
	_arena.raise_pack(guards[index], scenes, places, Session.quest.enemy_health(), Session.quest.enemy_harm(), Session.quest.enemy_level())


func _send_guards_away(index: int) -> void:
	_arena.forget_pack(guards[index])
	for body: Variant in guards[index]:
		if is_instance_valid(body):
			(body as Enemy).queue_free()
	guards[index] = []

#endregion
#region The coal

## The battle of the coal takes the place of the ones that come by chance, and waits for the hero.
func _watch_coal() -> void:
	if is_instance_valid(coal):
		if coal.global_position.distance_to(_player.global_position) < PICKS:
			_take_coal()
		return
	if _battles.state == Battles.State.FAR and not _battles.is_awaited:
		_battles.finish()
	if _battles.state == Battles.State.NONE:
		_battles.start(COAL_PLACE, COAL_SIDES, true)


func _on_body_fell(body: Enemy) -> void:
	if errand().part != MageErrand.Part.COAL or not _battles.is_awaited or not body is Cyclops or is_instance_valid(coal):
		return
	coal = Node3D.new()
	coal.add_child(SmokeLook.ember(0.17))
	coal.add_child(SmokeLook.wisp(14, 1.6, 0.4, 0.3))
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color(1.0, 0.46, 0.14)
	light.light_energy = 3.0
	light.omni_range = 6.0
	coal.add_child(light)
	add_child(coal)
	coal.global_position = _arena.effects.ground(body.global_position + body.get_facing() * 1.8) + Vector3.UP * 0.45
	_arena.effects.play_at(&"drop_epic", coal.global_position)
	changed.emit()


func _take_coal() -> void:
	SmokeCloud.puff(_arena.effects, coal.global_position, 8, 0.7)
	coal.queue_free()
	coal = null
	errand().bring_coal()
	Session.save_now()
	_arena.effects.play(&"item_pickup")
	_hud.say_text(tr(&"COAL_FOUND"))
	_speak_from_far(&"SAY_MAGE_CIRCLE")
	_prepare()

#endregion
#region The circle

## True when the key begins it.
func _watch_circle(at: Vector2) -> bool:
	var far: float = at.distance_to(CIRCLE_PLACE)
	if far > LEAVES and circle != Circle.AWAY and circle != Circle.LIT:
		_clear_circle()
	match circle:
		Circle.AWAY:
			if far < CIRCLE_COMES and _battles.state in [Battles.State.NONE, Battles.State.FAR]:
				_make_circle()
		Circle.READY:
			_bring_mages()
			return far < TALKS and mages.size() == 3
		Circle.WAVES:
			_run_waves(at)
		Circle.LOST:
			# who undid the circle is still there: the mages come back when the hero is done with them
			if not foes.any(_lives):
				_clear_circle()
	return false


static func make_joint(is_lit: bool) -> Node3D:
	var joint: Node3D = (load(JOINT) as PackedScene).instantiate()
	var body: MeshInstance3D = joint.get_node(^"Right")
	var paint: StandardMaterial3D = body.get_surface_override_material(0).duplicate()
	paint.emission_enabled = is_lit
	body.set_surface_override_material(0, paint)
	return joint


func _make_circle() -> void:
	circle = Circle.READY
	_battles.is_off = true
	# without fire until the end
	_joint = make_joint(false)
	_paint = (_joint.get_node(^"Right") as MeshInstance3D).get_surface_override_material(0)
	add_child(_joint)
	# planted on the ground with the point to the sky
	_joint.global_position = _world.ground_point(CIRCLE_PLACE.x, CIRCLE_PLACE.y)
	_joint.rotation = Vector3(PI * 0.5, 0.0, 0.10)
	_grow(0.45, 0.01)


## It is rolled a little longer after each wave.
func _grow(size: float, seconds: float) -> void:
	var grow: Tween = _joint.create_tween().set_parallel()
	grow.tween_property(_joint, ^"scale", Vector3.ONE * size, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	grow.tween_property(_joint, ^"position:y", _world.to_local(_world.ground_point(CIRCLE_PLACE.x, CIRCLE_PLACE.y)).y + 0.30 * size, seconds)


func _bring_mages() -> void:
	if mages.size() == 3 or _ticks % 6 != 0:
		return
	var spot: Vector2 = CIRCLE_PLACE + Vector2(CIRCLE_ROOM, 0.0).rotated(TAU * mages.size() / 3.0 + 0.5)
	var where: Vector3 = _world.ground_point(spot.x, spot.y)
	var body: SmokeMage = _arena.spawn_enemy(_arena.to_local(where) + Vector3.UP * 0.05, Arena.MAGE,
			Session.quest.enemy_health(), Session.quest.enemy_harm(), false, Session.quest.enemy_level()) as SmokeMage
	if body == null:
		return
	body._change_state(Enemy.State.CHASE)
	body.side = 1
	body.befriend()
	body.meet(where)
	SmokeCloud.puff(_arena.effects, where + Vector3.UP, 12, 1.4)
	mages.append(body)


func _run_waves(at: Vector2) -> void:
	if _ticks % 90 == 0:
		SmokeCloud.leave(_arena.effects, _world.ground_point(CIRCLE_PLACE.x, CIRCLE_PLACE.y), SMOKE * 0.8, 170, 0)
	mages.assign(mages.filter(_lives))
	if mages.is_empty():
		_lose()
		return
	if not _to_come.is_empty():
		if _ticks % WAVE_EACH == 0:
			_bring_foe()
		return
	foes.assign(foes.filter(_lives))
	var is_hidden: bool = at.distance_to(CIRCLE_PLACE) < SMOKE
	for foe: Enemy in foes:
		_choose_for(foe, is_hidden)
	if not foes.is_empty():
		return
	_rest -= 1
	if _rest > 0:
		return
	if wave >= WAVES.size() - 1:
		_light()
		return
	wave += 1
	_rest = WAVE_REST
	_to_come.assign(WAVES[wave])
	_arena.effects.play(&"wave")
	_hud.say_text(tr(&"CIRCLE_WAVE") % [wave + 1, WAVES.size()])
	_grow(0.45 + 0.35 * wave, 1.2)


func _bring_foe() -> void:
	var angle: float = TAU * _to_come.size() / WAVES[wave].size() + wave * 0.9
	var spot: Vector2 = CIRCLE_PLACE + Vector2(WAVE_FROM, 0.0).rotated(angle)
	var body: Enemy = _arena.spawn_enemy(_arena.to_local(_world.ground_point(spot.x, spot.y)) + Vector3.UP * 0.05, _to_come[0],
			Session.quest.enemy_health(), Session.quest.enemy_harm(), true, Session.quest.enemy_level())
	if body == null:
		return
	_to_come.pop_front()
	body.side = 2
	body.rival_harm = HARM_TO_MAGES * Session.quest.enemy_health()
	body.hurtbox.hit_taken.connect(func(hit: Hit) -> void:
		if hit.source == null:
			_grudges[body] = _ticks + GRUDGE_TICKS)
	foes.append(body)


## They come for the circle. The hero is only another one to them while he is out of the smoke, near or after a blow of his.
func _choose_for(foe: Enemy, is_hidden: bool) -> void:
	if foe.state not in [Enemy.State.CHASE, Enemy.State.WAIT, Enemy.State.HURT]:
		return
	var is_seen: bool = not is_hidden and (_grudges.get(foe, 0) > _ticks or foe.global_position.distance_to(_player.global_position) < 5.0)
	if is_seen:
		foe.fight(null, _arena.director)
		return
	if foe.has_rival():
		return
	var best: SmokeMage = null
	for mage: SmokeMage in mages:
		if best == null or mage.global_position.distance_to(foe.global_position) < best.global_position.distance_to(foe.global_position):
			best = mage
	foe.fight(best, _turns)


func _lose() -> void:
	circle = Circle.LOST
	_speak_from_far(&"SAY_MAGE_LOST")
	_arena.effects.play(&"ui_denied")
	_to_come.clear()


func _light() -> void:
	circle = Circle.LIT
	_grow(1.5, 1.6)
	_paint.emission_enabled = true
	_speak(&"SAY_MAGE_DONE")
	var point: Node3D = _joint.get_node(^"Right/Tip")
	point.add_child(SmokeLook.wisp(30, 2.4, 0.6, 0.35))
	_arena.effects.play(&"level_up")
	var end: Tween = create_tween()
	end.tween_interval(3.4)
	end.tween_callback(_pay)
	end.tween_interval(4.5)
	end.tween_callback(_clear_circle)


func _pay() -> void:
	var prizes: Array[StringName] = errand().finish()
	if prizes.is_empty():
		return
	for prize: StringName in prizes:
		Session.win_gift(prize)
	Session.save_now()
	_arena.effects.play(&"drop_legendary")
	_hud.say_text(tr(&"GIFTS_WON") if prizes.has(MageErrand.JOINT) else tr(&"GIFT_HAT_WON"), 5.0)
	_speak(&"SAY_MAGE_PRIZE")
	_prepare()


func _clear_circle() -> void:
	if circle == Circle.AWAY:
		return
	circle = Circle.AWAY
	wave = -1
	_to_come.clear()
	_grudges.clear()
	for mage: Variant in mages:
		if _lives(mage):
			(mage as SmokeMage).leave_for_good()
	mages.clear()
	for foe: Variant in foes:
		if is_instance_valid(foe):
			(foe as Enemy).queue_free()
	foes.clear()
	if _joint != null:
		SmokeCloud.puff(_arena.effects, _joint.global_position + Vector3.UP * 1.2, 14, 1.6)
		_joint.queue_free()
		_joint = null
	_battles.is_off = false

#endregion


static func _lives(one: Variant) -> bool:
	return is_instance_valid(one) and (one as Enemy).is_alive()
