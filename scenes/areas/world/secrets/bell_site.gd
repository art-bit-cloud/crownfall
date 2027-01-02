class_name BellSite
extends SecretSite
## A cursed bell, half sunk in the ground. Each toll calls a stronger wave and makes the prize grow. The hero says when it is enough:
## he takes what the chest has, or tolls again. If he falls or runs away, everything is lost.

const BELL: PackedScene = preload("res://assets/models/bosses/bell.glb")
const SOUND: AudioStream = preload("res://assets/audio/sfx/boss_bell.wav")
const CHEST: String = "res://scenes/props/gothic_chest.tscn"
const CHEST_PAINT: String = "res://assets/map/field/day_prop_chest.tres"
const SIZE: float = 4.6
const REACH: float = 3.0
const CHEST_REACH: float = 2.4
const CHEST_OFF: Vector2 = Vector2(4.6, 1.6)
const ROOM: float = 7.0
const GLOW: Color = Color(1.0, 0.30, 0.12)
const WAVES: Array[Array] = [
	[Arena.THIEF, Arena.THIEF, Arena.THIEF],
	[Arena.ZOMBIE, Arena.THIEF, Arena.ZOMBIE, Arena.THIEF],
	[Arena.MINOTAUR, Arena.THIEF, Arena.EMBER, Arena.THIEF],
	[Arena.DEVOURER, Arena.ZOMBIE, Arena.THIEF, Arena.EMBER, Arena.THIEF],
	[Arena.OVERSEER, Arena.THIEF, Arena.THIEF, Arena.THIEF],
]
## What the chest has after each wave, in all, and the rarity of the item that comes with it. -1: no item.
const GOLD: PackedInt32Array = [30, 70, 130, 210, 320]
const RARITIES: PackedInt32Array = [-1, -1, Rarity.UNCOMMON, Rarity.UNCOMMON, Rarity.RARE]
const HARDER: float = 0.12

## How many waves fell since the first toll.
var won: int = 0
var is_calling: bool = false

var _bell: Node3D
var _chest: Node3D
var _light: OmniLight3D


func _build() -> void:
	add_to_group(&"cursed")
	_bell = Node3D.new()
	add_child(_bell)
	var body: Node3D = BELL.instantiate()
	body.scale = Vector3.ONE * SIZE
	body.position.y = 0.30 * SIZE
	_bell.add_child(body)
	_bell.rotation = Vector3(0.0, 0.7, 0.24)
	_rock("b", Vector2(-1.1, 0.3), 1.1, 0.9)
	_rock("d", Vector2(0.5, -1.1), 0.8, 3.1)
	_light = _lamp(GLOW, 0.8, 5.5, 0.5)
	var solid: StaticBody3D = StaticBody3D.new()
	solid.collision_layer = 1
	solid.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var ball: CylinderShape3D = CylinderShape3D.new()
	ball.radius = 0.8
	ball.height = 2.4
	shape.shape = ball
	shape.position.y = 0.8
	solid.add_child(shape)
	add_child(solid)
	_chest = (load(CHEST) as PackedScene).instantiate()
	(_chest.get_node(^"Mesh") as MeshInstance3D).set_surface_override_material(0, load(CHEST_PAINT))
	add_child(_chest)
	_place_chest(false)


func _place_chest(is_up: bool) -> void:
	_chest.global_position = world.ground_point(at.x + CHEST_OFF.x, at.y + CHEST_OFF.y) + Vector3.DOWN * (0.04 if is_up else 1.6)
	_chest.rotation.y = -2.0
	_chest.visible = is_up
	(_chest.get_node(^"Shape") as CollisionShape3D).set_deferred(&"disabled", not is_up)


func _tick(distance: float) -> void:
	near = &""
	if won == 0 and not is_calling:
		near = &"BELL_RING" if distance < REACH else &""
		return
	if distance > LEAVES:
		gather()
		return
	if is_calling:
		if _is_clear():
			_win()
		return
	var here: Vector3 = _chest.global_position - player.global_position
	if Vector2(here.x, here.z).length() < CHEST_REACH:
		near = &"BELL_TAKE"
	elif distance < REACH and won < WAVES.size():
		near = &"BELL_AGAIN"


func use() -> void:
	if near == &"BELL_TAKE":
		_take()
	elif near != &"":
		_toll()


func _toll() -> void:
	near = &""
	is_calling = true
	foes.clear()
	_ring(0.72 - 0.05 * won)
	arena.effects.quake(global_position, 2.6, &"", GLOW)
	var swing: Tween = _bell.create_tween()
	for i: int in 5:
		swing.tween_property(_bell, ^"rotation:z", 0.24 + (0.13 if i % 2 == 0 else -0.10) * (1.0 - i * 0.18), 0.16).set_trans(Tween.TRANS_SINE)
	swing.tween_property(_bell, ^"rotation:z", 0.24, 0.2)
	_light.create_tween().tween_property(_light, ^"light_energy", 1.4 + won * 0.8, 0.8)
	hud.say_text(tr(&"BELL_WAVE") % [won + 1, WAVES.size()])
	var power: float = 1.0 + HARDER * won
	_call(WAVES[won], at, ROOM, power, power)


func _win() -> void:
	is_calling = false
	won += 1
	arena.effects.play(&"wave_clear")
	if won == 1:
		_place_chest(true)
		arena.effects.unearth(_chest.global_position, 0.9)
	hud.say_text(tr(&"BELL_PRIZE") % WorldLevel.gold(GOLD[won - 1]))


func _take() -> void:
	var where: Vector3 = _chest.global_position + Vector3.UP * 0.1
	arena.effects.play_at(&"inventory_open", where)
	var rarity: int = RARITIES[won - 1]
	_pay(where, GOLD[won - 1], prize(rarity) if rarity >= 0 else null)
	_light.create_tween().tween_property(_light, ^"light_energy", 0.0, 1.0)
	finish()


func gather() -> void:
	super()
	if is_done:
		return
	if won > 0:
		hud.say_text(tr(&"BELL_LOST"))
	won = 0
	is_calling = false
	_light.light_energy = 0.8
	_place_chest(false)


func _ring(pitch: float) -> void:
	var voice: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	voice.stream = SOUND
	voice.bus = &"SFX"
	voice.unit_size = 24.0
	voice.max_distance = 160.0
	voice.pitch_scale = pitch
	add_child(voice)
	voice.position.y = 1.2
	voice.finished.connect(voice.queue_free)
	voice.play()
