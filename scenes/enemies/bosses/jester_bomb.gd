class_name JesterBomb
extends Node3D
## A ball that the king juggles to the hero. It jumps once on the floor, burns to the end and bursts. It knows no friends either.

const FLIGHT: int = 50
const HEIGHT: float = 4.6
const HOP: int = 14
const FUSE: int = 30
const REACH: float = 2.4
const WIDE: float = 0.27

static var _iron: StandardMaterial3D
static var _fire: StandardMaterial3D

var _king: JesterKing
var _damage: int = 0
var _from: Vector3
var _to: Vector3
var _ticks: int = 0
var _ball: Node3D
var _light: OmniLight3D


static func ball() -> Node3D:
	if _iron == null:
		_iron = StandardMaterial3D.new()
		_iron.albedo_color = Color(0.10, 0.018, 0.022)
		_iron.metallic = 0.5
		_iron.roughness = 0.34
		_fire = StandardMaterial3D.new()
		_fire.albedo_color = Color(1.0, 0.62, 0.22)
		_fire.emission_enabled = true
		_fire.emission = Color(1.0, 0.42, 0.10)
		_fire.emission_energy_multiplier = 7.0
	var body: Node3D = Node3D.new()
	var round_mesh: SphereMesh = SphereMesh.new()
	round_mesh.radius = WIDE
	round_mesh.height = WIDE * 2.0
	round_mesh.radial_segments = 28
	round_mesh.rings = 14
	var neck: CylinderMesh = CylinderMesh.new()
	neck.top_radius = 0.07
	neck.bottom_radius = 0.085
	neck.height = 0.12
	var spark: SphereMesh = SphereMesh.new()
	spark.radius = 0.055
	spark.height = 0.11
	for piece: Array in [[round_mesh, 0.0, _iron], [neck, WIDE + 0.03, _iron], [spark, WIDE + 0.15, _fire]]:
		var mesh: MeshInstance3D = MeshInstance3D.new()
		mesh.mesh = piece[0]
		mesh.position.y = piece[1]
		mesh.material_override = piece[2]
		body.add_child(mesh)
	return body


func setup(king: JesterKing, damage: int, from: Vector3, to: Vector3) -> void:
	_king = king
	_damage = damage
	_from = from
	_to = to


func _ready() -> void:
	_ball = ball()
	add_child(_ball)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.45, 0.16)
	_light.light_energy = 1.2
	_light.omni_range = 4.5
	_ball.add_child(_light)
	global_position = _from
	reset_physics_interpolation()


func _physics_process(_delta: float) -> void:
	if HitStop.is_active():
		return
	if not is_instance_valid(_king):
		queue_free()
		return
	_ticks += 1
	if _ticks <= FLIGHT:
		var gone: float = float(_ticks) / FLIGHT
		global_position = _from.lerp(_to + Vector3.UP * WIDE, gone) + Vector3.UP * HEIGHT * 4.0 * gone * (1.0 - gone)
		_ball.rotation.x += 0.19
		if _ticks == FLIGHT:
			_king.cry(&"clunk", global_position, -3.0, 1.35)
			_king.effects.dust(_to, Vector3.UP, 5)
		return
	var past: int = _ticks - FLIGHT
	if past <= HOP:
		var hop: float = float(past) / HOP
		global_position.y = _to.y + WIDE + 0.7 * 4.0 * hop * (1.0 - hop)
		_ball.rotation.x = lerp_angle(_ball.rotation.x, 0.25, 0.25)
	var fear: float = float(past) / FUSE
	_light.light_energy = 1.2 + 4.0 * fear * (0.6 + 0.4 * sin(_ticks * 1.4))
	_ball.scale = Vector3.ONE * (1.0 + 0.22 * fear + 0.05 * sin(_ticks * 1.4) * fear)
	if past >= FUSE:
		_burst()


func _burst() -> void:
	_king.cry(&"boom", global_position, -4.0, 1.4)
	_king.effects.coal_burst(global_position)
	_king.effects.quake(_to, REACH * 0.65, &"", Color(0.78, 0.30, 0.14))
	JesterPuff.at(_king.effects, global_position + Vector3.UP * 0.4, 20, 5.0)
	for foe: Player in _king._living():
		if _flat(foe) < REACH + foe.hurtbox.body_radius:
			foe.hurtbox.take(Hit.new(_damage, _king._away(global_position, foe), 7.0, true))
	if not _king.is_copy() and _king.is_alive() and not _king.is_gone() and _king.copies.is_empty() and _king.state != Enemy.State.HURT and _flat(_king) < REACH:
		_king.fool()
	queue_free()


func _flat(who: Node3D) -> float:
	return Vector2(who.global_position.x - global_position.x, who.global_position.z - global_position.z).length()
