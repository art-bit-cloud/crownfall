class_name WaxWave
extends Node3D
## The ring of the great bell: it runs over the floor and has to be dodged through.

const SPEED: float = 7.5
const REACH: float = 15.0
const THICK: float = 0.45

var _boss: GrandBoss
var _damage: int = 0
var _far: float = 1.0
var _struck: Array[Hurtbox] = []
var _ring: MeshInstance3D = MeshInstance3D.new()
var _paint: ShaderMaterial = ShaderMaterial.new()


func setup(boss: GrandBoss, damage: int, start: float) -> void:
	_boss = boss
	_damage = damage
	_far = start


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_paint.shader = preload("res://scenes/enemies/bosses/wax.gdshader")
	_paint.set_shader_parameter(&"is_wave", true)
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.94
	ring.outer_radius = 1.045
	ring.rings = 160
	ring.ring_segments = 10
	ring.material = _paint
	_ring.mesh = ring
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)


func _physics_process(delta: float) -> void:
	if HitStop.is_active():
		return
	_far += SPEED * delta
	var fades: float = clampf((REACH - _far) / 2.5, 0.0, 1.0)
	# As tall as a step near him, and lower as it goes.
	_ring.scale = Vector3(_far, 7.0 * fades, _far)
	if _far >= REACH:
		queue_free()
		return
	for victim: Hurtbox in HitQuery.find(get_world_3d().direct_space_state, global_position, Vector3.FORWARD, _far + 1.0, 360.0, HitQuery.PLAYER_HURTBOX_MASK):
		var way: Vector3 = victim.global_position - global_position
		way.y = 0.0
		if absf(way.length() - _far) > THICK or _struck.has(victim):
			continue
		# Whoever dodges through it is safe for good.
		_struck.append(victim)
		victim.take(Hit.new(_damage, way.normalized(), 5.0, true))
