class_name ChestSite
extends SecretSite
## A forgotten chest. Some are only that. Others are a trap: it opens when nobody around it stands any more, and has more inside.

const SCENE: String = "res://scenes/props/gothic_chest.tscn"
const PAINT: String = "res://assets/map/field/day_prop_chest.tres"
const REACH: float = 2.6
const ROOM: float = 6.0
const TRAP: Array[Array] = [
	[Arena.THIEF, Arena.THIEF, Arena.THIEF, Arena.THIEF, Arena.EMBER],
	[Arena.ZOMBIE, Arena.ZOMBIE, Arena.THIEF, Arena.THIEF],
	[Arena.MINOTAUR, Arena.ZOMBIE, Arena.EMBER],
]
const GLOW: Color = Color(1.0, 0.78, 0.45)
const GOLD: int = 45
const TRAP_GOLD: int = 90

var is_trap: bool = false
var is_sprung: bool = false

var _chest: Node3D


func _build() -> void:
	_chest = (load(SCENE) as PackedScene).instantiate()
	(_chest.get_node(^"Mesh") as MeshInstance3D).set_surface_override_material(0, load(PAINT))
	add_child(_chest)
	_chest.position.y = -0.04
	_chest.rotation.y = randf() * TAU
	_lamp(GLOW, 0.5, 3.4, 1.3)
	_rock("c", Vector2(-1.2, 0.6), 1.0, 1.4)


func _tick(distance: float) -> void:
	near = &""
	if is_sprung:
		if distance > LEAVES:
			gather()
		elif _is_clear():
			_open(TRAP_GOLD, Rarity.UNCOMMON)
	elif distance < REACH:
		near = &"CHEST_OPEN"


func use() -> void:
	near = &""
	if not is_trap:
		_open(GOLD, Rarity.COMMON)
		return
	is_sprung = true
	arena.effects.play(&"wave")
	hud.say_text(tr(&"CHEST_TRAP"))
	_call(TRAP.pick_random(), at, ROOM)


func _open(gold: int, rarity: int) -> void:
	var where: Vector3 = _chest.global_position + Vector3.UP * 0.1
	arena.effects.play_at(&"inventory_open", where)
	_pay(where, gold, prize(rarity))
	finish()


func gather() -> void:
	super()
	is_sprung = false
