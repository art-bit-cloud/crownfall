class_name RoseThorn
extends Node3D
## Rosa do Cadafalso: the thorn that stays in the body of an enemy, and the bramble that comes out when an ability strikes it.

const LASTS: int = 300
const RED: Color = Color(0.95, 0.05, 0.12)
const PETAL: Color = Color(0.80, 0.03, 0.08)

var host: Enemy
var _effects: Effects
var _ticks: int = 0
var _age: float = 0.0
var _lamp: OmniLight3D = OmniLight3D.new()
var _stem: Node3D = Node3D.new()


func _init(p_host: Enemy, effects: Effects, way: Vector3) -> void:
	host = p_host
	_effects = effects
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_stem)
	# It went in from where the blow came.
	_stem.basis = Basis(Quaternion(Vector3.UP, (-way * 0.45 + Vector3.UP).normalized()))
	for spike: Array in [[Vector3.UP * 0.42, Vector3.UP, 1.30], [Vector3(0.10, 0.38, 0.0), Vector3(1.0, 0.9, 0.1), 0.46], [Vector3(-0.08, 0.56, 0.05), Vector3(-0.8, 0.9, 0.5), 0.40], [Vector3(0.02, 0.72, -0.07), Vector3(0.2, 0.8, -1.0), 0.32]]:
		var piece: MeshInstance3D = MeshInstance3D.new()
		piece.mesh = GroundTeeth.thorn_mesh()
		piece.basis = Basis(Quaternion(Vector3.UP, (spike[1] as Vector3).normalized())).scaled_local(Vector3(minf(spike[2] * 1.3, 1.0), spike[2], minf(spike[2] * 1.3, 1.0)))
		piece.position = spike[0]
		_stem.add_child(piece)
	_lamp.light_color = RED
	_lamp.omni_range = 2.2
	add_child(_lamp)


func _ready() -> void:
	_follow()
	_effects.play_at(&"hit_heavy", global_position, 1.35)
	_petals(12, 3.0)


func renew() -> void:
	_ticks = 1


## The blow that plants it does not burst it.
func is_ready() -> bool:
	return _ticks > 0


func _physics_process(_delta: float) -> void:
	if HitStop.is_active():
		return
	_ticks += 1
	if _ticks > LASTS or not is_instance_valid(host) or not host.is_alive():
		queue_free()


func _process(delta: float) -> void:
	_age += delta
	_follow()
	var coming: float = minf(_age / 0.08, 1.0)
	var beat: float = pow(0.5 + 0.5 * sin(_age * 6.0), 3.0)
	_stem.scale = Vector3.ONE * (0.6 + 0.4 * coming) * (1.0 - smoothstep(LASTS - 24, LASTS, _ticks))
	_lamp.light_energy = (0.7 + 1.1 * beat) * Settings.effects_power


func _follow() -> void:
	if is_instance_valid(host):
		global_position = host.breast() + _stem.basis.y.normalized() * 0.12


func burst(reach: float) -> void:
	var middle: Vector3 = _effects.ground(host.global_position)
	var bramble: GroundTeeth = GroundTeeth.new(GroundTeeth.thorn_mesh(), 0.42)
	for i: int in 26:
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, i * 2.4)
		var far: float = reach * sqrt((i + 0.6) / 26.0)
		bramble.add(_effects.ground(middle + out * far), Vector3.UP + out * randf_range(0.35, 0.95), randf() * TAU, lerpf(1.45, 0.75, far / reach) * randf_range(0.8, 1.15), far / reach * 0.11)
	_effects.add_child(bramble)
	_petals(70, 6.5)
	_effects.lamp(middle + Vector3.UP, RED, 4.5, 5.5, 0.4)
	_effects.play_at(&"breach_close", middle, 0.7)
	_effects.dust(middle, Vector3.UP, 10)
	_effects.shake(0.10)
	queue_free()


func _petals(amount: int, speed: float) -> void:
	var petals: ShardBurst = ShardBurst.new(ShardBurst.splinters(Settings.amount(amount), Vector3(0.35, 0.45, 0.35), 0.17), Vector3.ZERO, 1.1, speed, 3.6, PETAL, false)
	_effects.add_child(petals)
	petals.global_position = global_position
