class_name QuestSite
extends WaxSource
## A place of the open world where a quest of the bishop happens, instead of the pack that lives there. It wakes when the hero comes near,
## rests when he goes far, and says finished once.

signal finished

const STAFF: PackedScene = preload("res://assets/models/bosses/staff.glb")
const BELL: PackedScene = preload("res://assets/models/bosses/bell.glb")
const CANDLE: PackedScene = preload("res://scenes/enemies/bosses/wax_candle.tscn")
const AMBER: Color = Color(1.0, 0.60, 0.27)
const FOE_ROOM: float = 3.6
const HAND_WAIT: int = 56
const HAND_DAMAGE: float = 90.0
const CANDLE_HEALTH: float = 0.6
const HEAL_EVERY: int = 40

var is_awake: bool = false
var is_done: bool = false
var foes: Array[Enemy] = []
var candles: Array[WaxCandle] = []

var _player: Player
var _arena: Arena
var _hud: Hud
var _bell: Node3D
var _staff: Node3D
var _ticks: int = 0


func begin(player: Player, arena: Arena, hud: Hud) -> void:
	_player = player
	_arena = arena
	_hud = hud
	effects = arena.effects
	harm = Arena.wave_damage(arena.wave) * Session.quest.enemy_harm()
	_dress()


func _exit_tree() -> void:
	_send_away()


## Of a mission that is told by its share. Empty: only the number of the quest.
func words() -> String:
	return ""


func wake_at() -> float:
	return 21.0


func _dress() -> void:
	pass


func _wake() -> void:
	pass


## Each tick while it is awake.
func _go_on() -> void:
	pass


func _physics_process(delta: float) -> void:
	super(delta)
	if _player == null or is_done or HitStop.is_active() or _player.is_dead():
		return
	var far: float = Vector2(_player.global_position.x - global_position.x, _player.global_position.z - global_position.z).length()
	if not is_awake:
		if far < wake_at():
			is_awake = true
			_ticks = 0
			_wake()
	elif far > Expedition.PACK_LEAVES:
		rest()
	else:
		_ticks += 1
		_go_on()


## As before the hero came: he left, or he fell.
func rest() -> void:
	is_awake = false
	_send_away()
	clean()


func _send_away() -> void:
	for foe: Variant in foes + candles:
		if is_instance_valid(foe):
			(foe as Enemy).remove_from_group(&"enemies")
			(foe as Enemy).queue_free()
	foes.clear()
	candles.clear()


func _finish() -> void:
	is_done = true
	for candle: Variant in candles:
		if is_instance_valid(candle) and (candle as WaxCandle).is_alive():
			(candle as WaxCandle).perish()
	clean()
	finished.emit()


## In a circle around the middle, out of the floor.
func call_foes(scenes: Array, health: float = 1.0, power: float = 1.0) -> void:
	for i: int in scenes.size():
		var turn: float = TAU * i / scenes.size() + 0.4 + foes.size()
		var where: Vector3 = _floor(Vector3(FOE_ROOM, 0.0, 0.0).rotated(Vector3.UP, turn))
		var foe: Enemy = _arena.spawn_enemy(_arena.to_local(where) + Vector3.UP * 0.05, scenes[i],
				health * Session.quest.enemy_health(), power * Session.quest.enemy_harm())
		if foe != null:
			foe.seat = turn
			foe.died.connect(func(_who: Enemy) -> void: Session.note_mission(&"slay"))
			foes.append(foe)


func all_down() -> bool:
	return foes.all(func(foe: Variant) -> bool: return not is_instance_valid(foe) or not (foe as Enemy).is_alive())


func _floor(offset: Vector3) -> Vector3:
	return effects.ground(global_position + offset + Vector3.UP * 2.0)


# --- the bell on the staff ---------------------------------------------------

## The staff of the bishop, left standing in the ground, with its bell.
func _plant(offset: Vector3) -> void:
	_staff = Node3D.new()
	add_child(_staff)
	_staff.position = offset
	var wood: Node3D = STAFF.instantiate()
	_staff.add_child(wood)
	# it was made lying along +Z, with the hand in the middle
	wood.rotation.x = -PI * 0.5
	wood.position.y = 1.55
	_bell = BELL.instantiate()
	_staff.add_child(_bell)
	_bell.position = wood.transform * BossClips.BELL
	Ink.draw(wood)
	Ink.draw(_bell)
	var glow: OmniLight3D = OmniLight3D.new()
	glow.name = "Glow"
	glow.light_color = AMBER
	glow.light_energy = 1.4
	glow.omni_range = 6.0
	glow.position = Vector3(0.0, 2.9, 0.5)
	_staff.add_child(glow)


func ring(pitch: float = 1.0) -> void:
	chime(&"bell", _bell.global_position, pitch, 3.0)
	var swing: Tween = _bell.create_tween()
	for lean: float in [0.6, -0.5, 0.38, -0.25, 0.12, 0.0] as Array[float]:
		swing.tween_property(_bell, ^"rotation:z", lean, 0.2).set_trans(Tween.TRANS_SINE)


## The bell speaks, and then the hand comes out under whoever stood still.
func _toll() -> void:
	ring()
	hand(_player.global_position + _player.velocity * 0.25, HAND_DAMAGE, HAND_WAIT)


func _bury_staff() -> void:
	ring(0.7)
	effects.quake(_staff.global_position, 1.2, &"", Color(0.85, 0.66, 0.40))
	(_staff.get_node(^"Glow") as OmniLight3D).light_energy = 0.0
	var sink: Tween = _staff.create_tween()
	sink.tween_property(_staff, ^"position:y", _staff.position.y - 4.0, 2.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	sink.tween_callback(_staff.hide)


# --- the candles that heal ---------------------------------------------------

func _light_candles(count: int, away: float) -> void:
	for i: int in count:
		var candle: WaxCandle = CANDLE.instantiate()
		candle.setup(_player, _arena.director, effects, CANDLE_HEALTH * Arena.wave_health(_arena.wave) * Session.quest.enemy_health(), harm)
		candle.is_minion = true
		candle.position = to_local(_floor(Vector3(away, 0.0, 0.0).rotated(Vector3.UP, TAU * i / count + 0.9)))
		add_child(candle)
		candles.append(candle)


func burning() -> Array:
	return candles.filter(func(one: Variant) -> bool: return is_instance_valid(one) and (one as WaxCandle).is_alive())


## Each flame that is still lit gives him life back, and it is seen going.
func _heal(who: Enemy, share: float) -> void:
	if _ticks % HEAL_EVERY != 0 or not is_instance_valid(who) or not who.is_alive() or who.health.health >= who.health.max_health:
		return
	var lit: Array = burning()
	if lit.is_empty():
		return
	var amount: int = roundi(who.health.max_health * share * lit.size())
	who.health.heal(amount)
	effects.heal_number(who.global_position + Vector3.UP * who.data.height, amount)
	for candle: WaxCandle in lit:
		effects.soul_way(candle.global_position + Vector3.UP * 1.5, who, who.data.height * 0.6)
