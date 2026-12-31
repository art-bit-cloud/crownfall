class_name Eclipse
extends SkyRite
## Eclipse: a disc falls and opens a circle of shadow under a black sun. Whoever is inside walks at half of the speed and is hurt more.

const FLOOR: Shader = preload("res://scenes/player/crow_mage/eclipse_floor.gdshader")
const FLIGHT: int = 17
const OPENS: int = 16
const STAY: int = 420
const CLOSES: int = 28
const EVERY: int = 6
## What the shadow does, and for how long it stays on who leaves.
const PACE: float = 0.5
const HARM: float = 1.25
const CURSE_TICKS: int = 36
const HIGH: float = 3.5

var _stay: int = STAY
var _from: Vector3
var _middle: Vector3
var _disc: FlyingDisc
var _floor: MeshInstance3D
var _paint: ShaderMaterial
var _sun: MeshInstance3D
var _lamp: OmniLight3D
var _motes: CPUParticles3D
## Instance of the enemy -> its mark. By the number, because he may be gone in the middle.
var _marks: Dictionary[int, MeshInstance3D] = {}


func _open(spot: Vector3) -> void:
	_stay = roundi(STAY * player.status.effect)
	_from = stone()
	_middle = effects.ground(spot, 40.0)
	_disc = FlyingDisc.new(self, _from, way * 10.0, null, 1.1)
	effects.play_at(&"disc_throw", _from, 0.86)
	effects.lamp(_from, DEEP, 2.4, 6.0, 0.25)


func _tick() -> void:
	if ticks <= FLIGHT:
		_fall(float(ticks) / FLIGHT)
		return
	var age: int = ticks - FLIGHT
	var opened: float = 1.0 - pow(1.0 - clampf(float(age) / OPENS, 0.0, 1.0), 3.0)
	var over: float = clampf(float(age - _stay) / CLOSES, 0.0, 1.0)
	_paint.set_shader_parameter(&"open_part", opened * (1.0 - over * over))
	_paint.set_shader_parameter(&"light", 1.0 - over)
	_sun.scale = Vector3.ONE * maxf(2.4 * opened * (1.0 - over) * (1.0 + 0.03 * sin(age * 0.13)), 0.01)
	_lamp.light_energy = 1.5 * opened * (1.0 - over)
	if over <= 0.0 and age % EVERY == 0:
		_hold()
	if age > OPENS and over <= 0.0 and age % 84 == 0:
		effects.play_at(&"eclipse_hum", _middle + Vector3.UP * 2.0)
	if age == _stay:
		_motes.emitting = false
		effects.play_at(&"eclipse_end", _middle)
	_follow_marks()
	if age > _stay + CLOSES + 50:
		queue_free()


## In an arc to the ground.
func _fall(t: float) -> void:
	var before: Vector3 = _disc.at
	_disc.at = _from.lerp(_middle + Vector3.UP * 0.2, t) + Vector3.UP * sin(t * PI) * 1.7
	_disc.velocity = (_disc.at - before) * 60.0
	_disc.age += 1
	_disc._lean()
	if t >= 1.0:
		_disc.end()
		_unfold()


func _unfold() -> void:
	_paint = paint(FLOOR)
	# Before the warnings of the enemies, which stay over it.
	_paint.render_priority = -1
	_floor = shape(plate(), _paint, _middle, 1.0)
	_floor.basis = Basis(effects.slope(_middle)).scaled_local(Vector3.ONE * attack.radius * 2.0 / 0.96)
	_floor.global_position = _middle + Vector3.UP * 0.08
	_floor.reset_physics_interpolation()
	_sun = corona(_middle + Vector3.UP * HIGH, 0.01, 1.0)
	_lamp = OmniLight3D.new()
	_lamp.light_color = HOT.lerp(DEEP, 0.35)
	_lamp.omni_range = attack.radius * 2.0
	_lamp.light_energy = 0.0
	add_child(_lamp)
	_lamp.global_position = _middle + Vector3.UP * (HIGH - 0.4)
	# Ashes that leave the ground to the black sun.
	_motes = MightFlight.sparks(Settings.amount(34), 1.5, HOT.lerp(DEEP, 0.4))
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_motes.emission_ring_axis = Vector3.UP
	_motes.emission_ring_radius = attack.radius * 0.92
	_motes.emission_ring_inner_radius = 0.5
	_motes.emission_ring_height = 0.1
	_motes.gravity = Vector3.UP * 1.6
	_motes.radial_accel_min = -1.6
	_motes.radial_accel_max = -0.8
	_motes.scale_amount_min = 0.35
	_motes.scale_amount_max = 0.8
	add_child(_motes)
	_motes.global_position = _middle + Vector3.UP * 0.15
	_motes.reset_physics_interpolation()
	effects.play_at(&"eclipse_open", _middle)
	shock(_middle, attack.radius * 1.2, 0.5)
	burst(_middle + Vector3.UP * 0.4, 1.0, 22)
	effects.shake(0.24)
	strike(_middle, attack.radius, attack, [], way)
	_hold()


func _hold() -> void:
	for enemy: Enemy in enemies(_middle, attack.radius + 0.4):
		if enemy.is_over(_middle):
			continue
		enemy.curse(CURSE_TICKS, PACE, HARM)
		if not _marks.has(enemy.get_instance_id()):
			_marks[enemy.get_instance_id()] = corona(enemy.global_position, 0.62, 1.0)


## A small black sun over the head of who carries the shadow.
func _follow_marks() -> void:
	for id: int in _marks.keys():
		var enemy: Enemy = instance_from_id(id) as Enemy
		if enemy == null or not enemy.is_alive() or not enemy.is_cursed():
			_marks[id].queue_free()
			_marks.erase(id)
			continue
		_marks[id].global_position = enemy.global_position + Vector3.UP * (enemy.data.height + 0.55)
