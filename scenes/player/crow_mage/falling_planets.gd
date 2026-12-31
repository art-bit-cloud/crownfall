class_name FallingPlanets
extends SkyRite
## Orbita Final: seven worlds turn around a black sun over the fight, and he throws them one after the other on whoever is under it.
## The last one, with the rings, is the end.

const PLANET: Shader = preload("res://scenes/player/crow_mage/planet.gdshader")
const RINGS: Shader = preload("res://scenes/player/crow_mage/planet_ring.gdshader")
const SMALL: AttackData = preload("res://data/attacks/crow_planet.tres")
## Radius, orbit, two colors, the light of the cracks, the light of the rim, and how much it is made of bands.
const WORLDS: Array[Array] = [
	[0.42, 2.3, Color(0.16, 0.13, 0.13), Color(0.62, 0.54, 0.48), Color.BLACK, Color(0.55, 0.40, 0.36), 0.0],
	[0.52, 3.0, Color(0.05, 0.02, 0.02), Color(0.24, 0.10, 0.07), Color(1.0, 0.22, 0.04), Color(1.0, 0.25, 0.08), 0.0],
	[0.58, 3.7, Color(0.16, 0.30, 0.44), Color(0.72, 0.86, 0.92), Color.BLACK, Color(0.30, 0.62, 1.0), 0.25],
	[0.50, 4.4, Color(0.10, 0.03, 0.20), Color(0.44, 0.18, 0.62), Color(0.42, 0.10, 0.9), Color(0.45, 0.18, 0.75), 0.0],
	[0.72, 5.1, Color(0.34, 0.16, 0.09), Color(0.86, 0.62, 0.40), Color.BLACK, Color(1.0, 0.55, 0.28), 1.0],
	[0.62, 5.8, Color(0.05, 0.13, 0.11), Color(0.22, 0.46, 0.34), Color.BLACK, Color(0.26, 0.85, 0.60), 0.4],
	[1.35, 0.0, Color(0.20, 0.05, 0.08), Color(0.74, 0.34, 0.20), Color.BLACK, Color(1.0, 0.24, 0.14), 1.0],
]
const HIGH: float = 4.9
## How far ahead of him the black sun is, and how far from him a planet looks for somebody.
const AHEAD: float = 6.5
const SEEK: float = 14.0
const BORN_EACH: int = 5
const BORN: int = 22
const EACH: int = 10
const FLIGHT: int = 17
## The last one waits a little more and falls slower.
const LAST_WAIT: int = 14
const LAST_FLIGHT: int = 26
const AFTER: int = 60


class World:
	var mesh: MeshInstance3D
	var paint: ShaderMaterial
	var orbit: MeshInstance3D
	var radius: float
	var far: float
	var leaves: int
	var flight: int
	var from: Vector3
	var goal: Enemy
	var spot: Vector3
	var tail: CPUParticles3D
	var is_down: bool = false


var _middle: Vector3
var _throws: int = 0
var _worlds: Array[World] = []
var _sun: MeshInstance3D
var _lamp: OmniLight3D
var _thrown: int = 0
var _landed: int = 0
var _end: int = 0


func _open(_spot: Vector3) -> void:
	_throws = maxi(attack.startup_ticks - attack.rite_from, 1)
	_middle = player.global_position + way * AHEAD + Vector3.UP * HIGH
	_sun = corona(_middle, 0.01, 1.0)
	_lamp = OmniLight3D.new()
	_lamp.light_color = HOT.lerp(DEEP, 0.3)
	_lamp.omni_range = 15.0
	_lamp.light_energy = 0.0
	add_child(_lamp)
	_lamp.global_position = _middle + Vector3.DOWN * 1.2
	for i: int in WORLDS.size():
		_make(i)
	_end = _worlds[-1].leaves + _worlds[-1].flight + AFTER
	look_up(_worlds[-1].leaves + 8)
	effects.play_at(&"planets_rise", _middle)


func _make(i: int) -> void:
	var data: Array = WORLDS[i]
	var world: World = World.new()
	world.radius = data[0]
	world.far = data[1]
	var is_last: bool = i == WORLDS.size() - 1
	world.leaves = _throws + i * EACH + (LAST_WAIT if is_last else 0)
	world.flight = LAST_FLIGHT if is_last else FLIGHT
	world.paint = paint(PLANET)
	for pair: Array in [[&"low", data[2]], [&"high", data[3]], [&"cracks", data[4]], [&"rim", data[5]]]:
		var color: Color = pair[1]
		world.paint.set_shader_parameter(pair[0], Vector3(color.r, color.g, color.b))
	world.paint.set_shader_parameter(&"bands", data[6])
	world.paint.set_shader_parameter(&"there", 0.0)
	world.mesh = shape(ball(), world.paint, _place(world, i), world.radius)
	if is_last:
		var dust: ShaderMaterial = ShaderMaterial.new()
		dust.shader = RINGS
		dust.set_shader_parameter(&"noise", Vfx.NOISE)
		dust.set_shader_parameter(&"there", 0.0)
		var ring: MeshInstance3D = MeshInstance3D.new()
		ring.name = "Ring"
		ring.mesh = plate()
		ring.material_override = dust
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.mesh.add_child(ring)
		ring.scale = Vector3.ONE * 4.6
		ring.rotation = Vector3(0.42, 0.0, 0.22)
	else:
		var line: ShaderMaterial = paint(SHOCK, HOT.lerp(data[5], 0.5))
		line.set_shader_parameter(&"is_orbit", 1.0)
		line.set_shader_parameter(&"there", 0.0)
		world.orbit = shape(plate(), line, _middle, world.far * 2.0 / 0.97)
		world.orbit.basis = _tilt(i).scaled_local(Vector3.ONE * world.far * 2.0 / 0.97)
	_worlds.append(world)


## Each orbit leans to its own side, a little.
func _tilt(i: int) -> Basis:
	return Basis(way.cross(Vector3.UP), 0.30 + 0.05 * sin(i * 2.1)) * Basis(way, 0.09 * sin(i * 1.3))


func _place(world: World, i: int) -> Vector3:
	if world.far <= 0.0:
		return _middle + Vector3.UP * 1.9 + way * 3.0
	var turn: float = i * 2.4 + ticks * (0.075 - i * 0.007)
	return _middle + _tilt(i) * (Vector3(cos(turn), 0.0, sin(turn)) * world.far)


func _tick() -> void:
	if ticks < _throws and is_broken():
		effects.play_at(&"eclipse_end", _middle)
		queue_free()
		return
	var out: float = smoothstep(0.0, 1.0, float(ticks) / BORN)
	var over: float = smoothstep(0.0, 1.0, float(ticks - _worlds[-1].leaves) / 20.0)
	_sun.scale = Vector3.ONE * maxf(3.0 * out * (1.0 - over), 0.01)
	_lamp.light_energy = 2.4 * out * (1.0 - over)
	for i: int in _worlds.size():
		var world: World = _worlds[i]
		if world.is_down:
			continue
		var born: float = clampf(float(ticks - i * BORN_EACH) / BORN, 0.0, 1.0)
		if ticks < world.leaves:
			world.paint.set_shader_parameter(&"there", born)
			world.mesh.global_position = _place(world, i)
			world.mesh.rotation.y = ticks * 0.03
			if world.orbit != null:
				(world.orbit.material_override as ShaderMaterial).set_shader_parameter(&"there", born)
			else:
				_ring_of(world).set_shader_parameter(&"there", born)
		else:
			if ticks == world.leaves:
				_throw(world)
			_fly(world, clampf(float(ticks - world.leaves) / world.flight, 0.0, 1.0))
	if ticks > _end:
		queue_free()


func _ring_of(world: World) -> ShaderMaterial:
	return (world.mesh.get_node(^"Ring") as MeshInstance3D).material_override as ShaderMaterial


func _throw(world: World) -> void:
	world.from = world.mesh.global_position
	world.paint.set_shader_parameter(&"there", 1.0)
	if world.orbit != null:
		var line: ShaderMaterial = world.orbit.material_override as ShaderMaterial
		var fades: Tween = world.orbit.create_tween()
		fades.tween_method(func(value: float) -> void: line.set_shader_parameter(&"there", value), 1.0, 0.0, 0.3)
		fades.tween_callback(world.orbit.hide)
	var center: Vector3 = player.global_position if is_instance_valid(player) else _middle + Vector3.DOWN * HIGH
	var under: Array[Enemy] = nearest(center, SEEK)
	var is_last: bool = world == _worlds[-1]
	# The last one goes to the middle of them, the others to one each.
	if not under.is_empty():
		world.goal = under[0 if is_last else _thrown % under.size()]
		world.spot = world.goal.global_position
	else:
		var out: Vector3 = way.rotated(Vector3.UP, _thrown * 2.4) * (0.0 if is_last else 1.2 + 0.5 * _thrown)
		world.spot = _middle + Vector3.DOWN * HIGH + out
	world.spot = effects.ground(world.spot, 40.0)
	world.tail = tail(world.radius * 1.5, 26, 0.4)
	world.tail.global_position = world.from
	world.tail.reset_physics_interpolation()
	_thrown += 1
	effects.play_at(&"planet_fall", world.from, 0.72 if is_last else 0.92 + 0.04 * _thrown)


func _fly(world: World, t: float) -> void:
	if t < 0.7 and is_instance_valid(world.goal) and world.goal.is_alive():
		world.spot = effects.ground(world.goal.global_position, 40.0)
	var at: Vector3 = world.from.lerp(world.spot, t * t) + Vector3.UP * sin(t * PI) * 0.8
	var step: Vector3 = at - world.mesh.global_position
	world.mesh.global_position = at
	world.tail.global_position = at
	world.paint.set_shader_parameter(&"heat", smoothstep(0.1, 0.8, t))
	if step.length() > 0.01:
		world.paint.set_shader_parameter(&"way", step.normalized())
	if t >= 1.0:
		_land(world)


func _land(world: World) -> void:
	world.is_down = true
	world.mesh.queue_free()
	let_go(world.tail)
	var is_last: bool = world == _worlds[-1]
	var blow: AttackData = attack if is_last else SMALL
	var at: Vector3 = world.spot
	effects.play_at(&"planet_last" if is_last else &"planet_hit", at, 1.0 if is_last else 0.90 + 0.05 * (_landed % 4))
	effects.quake(at, blow.radius * 0.75, &"", HOT)
	effects.scars.break_at(at, blow.radius * 0.55, 3.0 if is_last else 1.2)
	shock(at, blow.radius * 1.35, 0.7 if is_last else 0.45)
	burst(at + Vector3.UP * 0.4, 2.0 if is_last else 1.1, 70 if is_last else 22)
	effects.lamp(at + Vector3.UP * 1.2, HOT, 7.0 if is_last else 3.4, 16.0 if is_last else 8.0, 0.6 if is_last else 0.3)
	effects.shake(0.85 if is_last else 0.26)
	if is_last:
		var flash: MeshInstance3D = corona(at + Vector3.UP * 1.0, 11.0, 0.0, HOT, 0.06)
		var gone: Tween = flash.create_tween()
		gone.tween_property(flash, ^"scale", Vector3.ONE * 0.1, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		gone.tween_callback(flash.hide)
	strike(at, blow.radius, blow, [], way)
	_landed += 1
