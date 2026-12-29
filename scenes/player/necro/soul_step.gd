class_name SoulStep
extends Node3D
## The dodge of the Necromante: his body stays behind, dead, and falls to pieces, while he goes ahead as a flock of souls.

const GONE: int = 3
const BACK: int = 17
const SOULS: int = 5
const HUSK_STANDS: int = 14
const HUSK_TICKS: int = 54

var _player: Player
var _way: Vector3
var _ticks: int = 0
var _souls: Array[CPUParticles3D] = []
var _husk: Node3D
var _meshes: Array[MeshInstance3D] = []


func begin(player: Player, way: Vector3) -> void:
	_player = player
	_way = way
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	_husk = NecroPaint.husk_of(player.visual)
	var place: Transform3D = _husk.transform
	add_child(_husk)
	_husk.global_transform = place
	_meshes = NecroPaint.dress(_husk, 0.8, 0.10)
	NecroPaint.tell(_meshes, &"heat", 0.9)
	for i: int in SOULS:
		var soul: CPUParticles3D = player.effects.soul_tail()
		soul.scale_amount_min = 0.22
		soul.scale_amount_max = 0.42
		soul.lifetime = 0.34
		soul.amount = maxi(soul.amount / 2, 5)
		soul.color_ramp = _ghost()
		add_child(soul)
		_souls.append(soul)
	_fly()
	reset_physics_interpolation()
	player.effects.glow(Rite.HERO, player.global_position + Vector3.UP, 1.6, 0.25)


func _physics_process(_delta: float) -> void:
	if HitStop.is_active():
		return
	_ticks += 1
	var is_going: bool = is_instance_valid(_player) and _player.state == Player.State.DODGE and _ticks < BACK
	if is_going:
		_player.visual.visible = _ticks < GONE
		_fly()
	elif not _souls.is_empty():
		_arrive()
	var fallen: float = clampf(float(_ticks - HUSK_STANDS) / (HUSK_TICKS - HUSK_STANDS), 0.0, 1.0)
	NecroPaint.tell(_meshes, &"burst", fallen * 0.8)
	NecroPaint.tell(_meshes, &"dissolve", fallen)
	if _ticks >= HUSK_TICKS + 20:
		queue_free()


## Thin, so that the dead body behind them is seen.
static func _ghost() -> Gradient:
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(0.10, 0.80, 0.38, 0.42))
	ramp.set_color(1, Color(0.02, 0.30, 0.14, 0.0))
	return ramp


## They turn around the way, wide in the middle of it and together at the end.
func _fly() -> void:
	var share: float = clampf(float(_ticks) / BACK, 0.0, 1.0)
	var across: Vector3 = _way.cross(Vector3.UP)
	var middle: Vector3 = _player.global_position + Vector3.UP * 1.05
	for i: int in _souls.size():
		var turn: float = TAU * i / _souls.size() + _ticks * 0.42
		var wide: float = 0.25 + 0.75 * sin(share * PI)
		_souls[i].global_position = middle + (across * cos(turn) + Vector3.UP * sin(turn) * 0.8) * wide + _way * sin(i * 2.1) * 0.7 * sin(share * PI)


func _arrive() -> void:
	for soul: CPUParticles3D in _souls:
		soul.emitting = false
	_souls.clear()
	if not is_instance_valid(_player):
		return
	_player.visual.visible = true
	_player.visual.flash(Color(0.12, 0.7, 0.32, 0.3), 5, true)
	_player.effects.card(Rite.HERO, &"dodge", _player.global_position + Vector3.UP, 2.6)
	_player.effects.glow(Rite.HERO, _player.global_position + Vector3.UP, 1.8, 0.25)
