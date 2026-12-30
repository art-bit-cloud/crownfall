class_name Pickup
extends Node3D
## Gold, orb or item. Jumps out of the enemy, waits a little and flies to the player.

enum Kind { GOLD, ORB, ITEM }

const MAGNET_RANGE: float = 4.0
const COLLECT_RANGE: float = 0.7
const ORB_HEAL: float = 0.15
## An item floats over the bodies on the ground, so that it can be seen.
const HOVER: float = 0.95
const REST: float = 0.35
const COIN: PackedScene = preload("res://assets/models/coin.glb")
const ORB: PackedScene = preload("res://assets/models/orb.glb")

var kind: Kind
var amount: int = 0
var item: ItemInstance
var player: Player
var effects: Effects
## Height of the ground where it falls.
var ground: float = 0.0

var _velocity: Vector3
var _ticks: int = 0
var _landed_ticks: int = 0
var _fly_speed: float = 0.0
var _is_flying: bool = false
var _model: Node3D
var _signal: LootSignal


func _ready() -> void:
	var angle: float = randf() * TAU
	_velocity = Vector3(cos(angle), 0.0, sin(angle)) * randf_range(1.2, 3.0) + Vector3.UP * randf_range(6.0, 8.0)
	match kind:
		Kind.GOLD:
			_model = COIN.instantiate()
		Kind.ORB:
			_model = ORB.instantiate()
		Kind.ITEM:
			var scene: PackedScene = Session.hero.drop if item.data.slot == ItemData.Slot.WEAPON and Session.hero.drop != null else item.data.scene
			_model = scene.instantiate()
			_model.scale = Vector3.ONE * 1.25
			RarityGlow.paint(_model, item.rarity)
			effects.play(Rarity.SOUNDS[item.rarity])
	add_child(_model)


func _physics_process(delta: float) -> void:
	_ticks += 1
	_model.rotation.y += 4.0 * delta
	if _is_flying:
		if _signal != null:
			_signal.close()
			_signal = null
			if Settings.shows_effects:
				add_child(LootSignal.tail(item.rarity))
		_fly(delta)
		return
	if _landed_ticks == 0:
		_velocity += Vector3.DOWN * 22.0 * delta
		position += _velocity * delta
		if position.y <= ground + REST:
			position.y = ground + REST
			_landed_ticks = 1
			if kind == Kind.ITEM:
				_add_signal()
		return
	_landed_ticks += 1
	if kind == Kind.ITEM:
		var rise: float = ease(minf(_landed_ticks / 18.0, 1.0), 0.35)
		position.y = ground + lerpf(REST, HOVER, rise) + sin(_landed_ticks * 0.05) * 0.04 * rise
	var near: bool = global_position.distance_to(player.global_position) < MAGNET_RANGE
	if kind == Kind.ITEM:
		_is_flying = _landed_ticks > (72 if item.rarity == Rarity.LEGENDARY else 36)
	else:
		_is_flying = near and _landed_ticks > 6


## Sends it to the player no matter the distance.
func attract() -> void:
	_landed_ticks = maxi(_landed_ticks, 1)
	_is_flying = true


func collect() -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	match kind:
		Kind.GOLD:
			effects.play(&"coin")
			Session.add_gold(amount)
		Kind.ORB:
			effects.play(&"item_pickup")
			player.heal(ORB_HEAL)
		Kind.ITEM:
			effects.play(&"item_pickup")
			effects.coin_burst(player.global_position + Vector3.UP, Rarity.COLORS[item.rarity], 20)
			Session.collect(item)


func _fly(delta: float) -> void:
	if player.is_dead():
		return
	_fly_speed = minf(_fly_speed + 40.0 * delta, 26.0)
	var goal: Vector3 = player.global_position + Vector3.UP
	global_position = global_position.move_toward(goal, _fly_speed * delta)
	if global_position.distance_to(goal) < COLLECT_RANGE:
		collect()


## The light stays where the item fell, even when the item floats and flies.
func _add_signal() -> void:
	_signal = LootSignal.new()
	_signal.top_level = true
	add_child(_signal)
	_signal.global_position = Vector3(global_position.x, global_position.y - REST, global_position.z)
	_signal.reset_physics_interpolation()
	_signal.setup(item.rarity, effects.slope(global_position), HOVER)
