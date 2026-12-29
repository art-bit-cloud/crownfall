class_name CandleVigil
extends BellRite
## Vigilia: candles light up one after the other around her, and whoever stays inside is healed until the last one goes out.

const CANDLES: PackedScene = preload("res://assets/models/candles.glb")
const FLOOR: Shader = preload("res://scenes/player/bellringer/vigil_floor.gdshader")
const MEND: BuffData = preload("res://data/buffs/vigil.tres")
const COUNT: int = 12
const EACH: int = 2
const EVERY: int = 60
const TOLLS: int = 8
const RISE: int = 14
const END: int = 40
const PULSE: int = 34

var _middle: Vector3
var _stands: Array[Node3D] = []
var _homes: Array[Vector3] = []
var _flames: Array[CPUParticles3D] = []
var _floor: MeshInstance3D
var _paint: ShaderMaterial
var _lamp: OmniLight3D
var _motes: CPUParticles3D
var _last: int = COUNT * EACH + EVERY * TOLLS


func _open(_spot: Vector3) -> void:
	_middle = effects.ground(player.global_position)
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for i: int in COUNT:
		var out: Vector3 = way.rotated(Vector3.UP, -TAU * i / COUNT)
		var far: float = attack.radius * 0.955
		# Where there is a wall, nearer.
		while far > 1.5 and not HitQuery.is_clear(space, _middle, _middle + out * far):
			far -= 0.4
		var stand: Node3D = CANDLES.instantiate() as Node3D
		add_child(stand)
		var home: Vector3 = effects.ground(_middle + out * far)
		stand.rotation.y = i * 2.4
		stand.scale = Vector3.ONE * (1.25 + 0.3 * fposmod(i * 0.618, 1.0))
		stand.global_position = home + Vector3.DOWN
		stand.visible = false
		var flame: CPUParticles3D = Vfx.flames(Settings.amount(5), 0.45, 0.13, 0.12)
		flame.emission_sphere_radius = 0.07
		flame.emitting = false
		add_child(flame)
		flame.global_position = home + Vector3.UP * 0.66
		_stands.append(stand)
		_homes.append(home)
		_flames.append(flame)
	_floor = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * attack.radius * 2.0
	_floor.mesh = plane
	_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paint = paint(FLOOR, 1.0)
	_floor.material_override = _paint
	add_child(_floor)
	_floor.global_position = _middle + Vector3.UP * 0.05
	_floor.rotation.y = ViewMath.facing_yaw(way)
	_lamp = OmniLight3D.new()
	_lamp.light_color = GOLD
	_lamp.omni_range = attack.radius * 1.9
	_lamp.light_energy = 0.0
	add_child(_lamp)
	_lamp.global_position = _middle + Vector3.UP * 1.9
	_motes = MightFlight.sparks(Settings.amount(30), 1.7, GOLD)
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_motes.emission_ring_axis = Vector3.UP
	_motes.emission_ring_radius = attack.radius * 0.92
	_motes.emission_ring_inner_radius = 0.6
	_motes.emission_ring_height = 0.1
	_motes.gravity = Vector3.UP * 0.5
	_motes.initial_velocity_max = 0.3
	_motes.scale_amount_min = 0.4
	_motes.scale_amount_max = 0.8
	add_child(_motes)
	_motes.global_position = _middle + Vector3.UP * 0.2
	_paint.set_shader_parameter(&"lit", 0.0)
	effects.play_at(&"vigil_rise", _middle)


func _tick() -> void:
	for i: int in COUNT:
		_tend(i, ticks - i * EACH)
	var lit: float = clampf(float(ticks) / (COUNT * EACH), 0.0, 1.0)
	var over: float = clampf(float(ticks - _last) / END, 0.0, 1.0)
	_paint.set_shader_parameter(&"lit", lit)
	_paint.set_shader_parameter(&"light", 1.0 - over)
	_lamp.light_energy = 1.5 * lit * (1.0 - over) * (0.92 + 0.08 * sin(ticks * 0.31) * sin(ticks * 0.17))
	var since: int = ticks - COUNT * EACH
	if since >= 0 and since < EVERY * TOLLS:
		_paint.set_shader_parameter(&"pulse", minf(float(since % EVERY) / PULSE, 1.0))
		if since % EVERY == 0:
			_heal()
	else:
		_paint.set_shader_parameter(&"pulse", 1.0)
	if ticks == _last:
		_motes.emitting = false
		effects.play_at(&"vigil_out", _middle)
	if ticks > _last + END + 40:
		queue_free()


## One candle: out of the ground, then the flame, and at the end the smoke of who blew it.
func _tend(i: int, age: int) -> void:
	if age < 0:
		return
	_stands[i].visible = true
	var up: float = 1.0 - pow(1.0 - clampf(float(age) / RISE, 0.0, 1.0), 3.0)
	var down: float = smoothstep(0.0, 1.0, float(ticks - _last - 12 - i) / END)
	_stands[i].global_position = _homes[i] + Vector3.DOWN * (0.85 * (1.0 - up) + 0.9 * down)
	if age == RISE - 4:
		_flames[i].emitting = true
	if ticks == _last + i:
		_flames[i].emitting = false


func _heal() -> void:
	if not is_instance_valid(player):
		return
	effects.play_at(&"vigil_pulse", _middle)
	for node: Node in get_tree().get_nodes_in_group(StatusComponent.GROUP):
		var ally: StatusComponent = node as StatusComponent
		if ally.is_alive() and ally.body().global_position.distance_to(_middle) <= attack.radius:
			ally.take(MEND, player.status)
