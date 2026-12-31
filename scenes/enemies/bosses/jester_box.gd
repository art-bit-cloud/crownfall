class_name JesterBox
extends Node3D
## The box with the spring. It falls or is put on the floor, plays its tune and waits. Whoever comes near wakes it: it shakes, and then it
## opens. It knows no friends: the king who stands too near is struck too, and falls on his knees.

signal opened(caught_king: bool)

enum Part { FALL, WAIT, SHAKE, OPEN }

const MODEL: PackedScene = preload("res://assets/models/circus/box.glb")
## The same box in crate, lid and puppet (art/circus_box.py), in the colours of the whole one.
const PARTS: PackedScene = preload("res://assets/models/circus/box_parts.glb")
const SIZE: float = 1.75
## From the middle of the floor of the crate to the origin of the model.
const CORNER: Vector3 = Vector3(0.07, 0.5, -0.14)
const SHUT: float = 2.09
const FALL_TICKS: int = 34
const FALL_FROM: float = 13.0
const NEAR: float = 2.7
const LIFE: int = 420
const SHAKE_TICKS: int = 40
const OPEN_TICKS: int = 60
const REACH: float = 3.1

static var _paint: Material

var part: Part = Part.FALL

var _king: JesterKing
var _damage: int = 0
var _ticks: int = 0
var _body: Node3D
var _lid: Node3D
var _puppet: Node3D
var _tune: AudioStreamPlayer3D
var _light: OmniLight3D = OmniLight3D.new()


## falls: from the dark of the roof, not from his hands.
func setup(king: JesterKing, damage: int, falls: bool) -> void:
	_king = king
	_damage = damage
	part = Part.FALL if falls else Part.WAIT


func _ready() -> void:
	_body = Node3D.new()
	add_child(_body)
	var parts: Node3D = PARTS.instantiate()
	_body.add_child(parts)
	parts.scale = Vector3.ONE * SIZE
	parts.position = CORNER * SIZE
	_lid = parts.get_node(^"Lid")
	_puppet = parts.get_node(^"Puppet")
	if _paint == null:
		var whole: Node = MODEL.instantiate()
		_paint = (whole.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.surface_get_material(0)
		whole.free()
	for part_name: NodePath in [^"Crate", ^"Lid", ^"Puppet"]:
		(parts.get_node(part_name) as MeshInstance3D).material_override = _paint
	_lid.rotation.x = SHUT
	_puppet.hide()
	_body.position.y = FALL_FROM if part == Part.FALL else 0.0
	_light.light_color = Color(1.0, 0.30, 0.14)
	_light.light_energy = 0.0
	_light.omni_range = 6.0
	_light.position.y = 1.2
	add_child(_light)
	add_to_group(&"boxes")
	reset_physics_interpolation()
	if part == Part.WAIT:
		_begin_to_wait()


func _begin_to_wait() -> void:
	part = Part.WAIT
	_ticks = 0
	_body.position.y = 0.0
	_tune = _king.cry(&"music_box", global_position + Vector3.UP, -4.0, 1.5)


func _physics_process(_delta: float) -> void:
	if HitStop.is_active():
		return
	if not is_instance_valid(_king):
		queue_free()
		return
	_ticks += 1
	match part:
		Part.FALL:
			var gone: float = float(_ticks) / FALL_TICKS
			_body.position.y = FALL_FROM * (1.0 - gone * gone)
			if _ticks >= FALL_TICKS:
				_king.effects.dust(global_position, Vector3.UP, 16)
				_king.cry(&"clunk", global_position, 0.0)
				_begin_to_wait()
		Part.WAIT:
			_light.light_energy = 0.7 + 0.3 * sin(_ticks * 0.2)
			if _ticks > 20 and (_ticks > LIFE or _king._living().any(func(foe: Player) -> bool: return _flat(foe) < NEAR)):
				part = Part.SHAKE
				_ticks = 0
				_hush()
				_king.cry(&"creak", global_position, 6.0, 1.7)
		Part.SHAKE:
			var fear: float = float(_ticks) / SHAKE_TICKS
			_body.rotation = Vector3(sin(_ticks * 1.9), 0.0, cos(_ticks * 2.3)) * 0.11 * fear
			_body.scale = Vector3(1.0 + 0.05 * fear, 1.0 - 0.12 * fear, 1.0 + 0.05 * fear)
			_lid.rotation.x = SHUT - absf(sin(_ticks * 0.9)) * 0.35 * fear
			_light.light_energy = 1.0 + 5.0 * fear
			if _ticks >= SHAKE_TICKS:
				_open()
		Part.OPEN:
			var past: float = _ticks / 60.0
			_body.scale = Vector3.ONE
			_lid.rotation.x = -0.35 * exp(-past * 5.0) * cos(past * 18.0) + (SHUT * (1.0 - past / 0.06) if past < 0.06 else 0.0)
			var leap: float = minf(past / 0.07, 1.0) * (1.25 + 1.3 * exp(-past * 3.2) * cos(past * 24.0))
			_puppet.scale = Vector3(1.25, maxf(leap, 0.1), 1.25)
			_light.light_energy = move_toward(_light.light_energy, 0.0, 0.25)
			if _ticks >= OPEN_TICKS:
				_king.effects.shadow_puff(global_position + Vector3.UP * 0.5, 14)
				queue_free()


func _open() -> void:
	part = Part.OPEN
	_ticks = 0
	_body.rotation = Vector3.ZERO
	_puppet.show()
	_light.light_energy = 5.0
	_king.cry(&"spring", global_position + Vector3.UP, 5.0)
	JesterPuff.at(_king.effects, global_position + Vector3.UP * 1.2, 60, 7.0)
	_king.effects.quake(global_position, REACH * 0.7, &"king_slam", Color(0.62, 0.22, 0.16))
	for foe: Player in _king._living():
		if _flat(foe) < REACH + foe.hurtbox.body_radius:
			foe.hurtbox.take(Hit.new(_damage, _king._away(global_position, foe), 9.0, true))
	var caught: bool = _king.is_alive() and not _king.is_gone() and _flat(_king) < REACH
	if caught:
		_king.fool()
	opened.emit(caught)


func _flat(who: Node3D) -> float:
	return Vector2(who.global_position.x - global_position.x, who.global_position.z - global_position.z).length()


func _hush() -> void:
	if is_instance_valid(_tune):
		_tune.queue_free()


func _exit_tree() -> void:
	_hush()
