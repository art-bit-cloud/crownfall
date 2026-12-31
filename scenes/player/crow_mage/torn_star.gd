class_name TornStar
extends SkyRite
## Estrela Arrancada: the staff ties a star with a thread of light and pulls it out of the sky, over whoever is in front of him.

const STAR: Shader = preload("res://scenes/player/crow_mage/star.gdshader")
const GOLD: Color = Color(1.0, 0.52, 0.20)
## Where it waits: far ahead and high, so that the camera sees it come.
const AWAY: float = 13.0
const HIGH: float = 8.6
const SIZE: float = 1.05
## Until this tick it only shakes, tied.
const TIED: int = 13
## The last ticks go straight to the ground.
const SURE: int = 7
const AFTER: int = 46

var _hit: int = 0
var _goal: Enemy
var _spot_now: Vector3
var _home: Vector3
var _star: MeshInstance3D
var _halo: MeshInstance3D
var _thread: MeshInstance3D
var _tail: CPUParticles3D
var _lamp: OmniLight3D


func _open(_spot: Vector3) -> void:
	# When the staff touches the ground.
	_hit = maxi(attack.startup_ticks - attack.rite_from, TIED + SURE + 2)
	_goal = aimed(attack.aim_range)
	_spot_now = effects.ground(_goal.global_position if _goal != null else player.global_position + way * 5.0, 40.0)
	_home = _spot_now + way * AWAY + way.cross(Vector3.UP) * 3.5 + Vector3.UP * HIGH
	_star = shape(ball(), paint(STAR), _home, 0.05)
	_halo = corona(_home, 0.4, 0.0, GOLD, 0.10)
	_tail = tail(1.3, 46, 0.5, GOLD)
	_tail.global_position = _home
	_tail.reset_physics_interpolation()
	_lamp = OmniLight3D.new()
	_lamp.light_color = GOLD
	_lamp.omni_range = 16.0
	_lamp.light_energy = 0.0
	add_child(_lamp)
	_lamp.global_position = _home
	var light: StandardMaterial3D = StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.disable_fog = true
	light.albedo_color = Color(1.5, 0.42, 0.20) * Settings.effects_power
	var rod: CylinderMesh = CylinderMesh.new()
	rod.top_radius = 0.012
	rod.bottom_radius = 0.030
	rod.height = 1.0
	rod.radial_segments = 6
	rod.rings = 1
	_thread = shape(rod, light, _home, 1.0)
	look_up(_hit + 14)
	effects.play_at(&"star_pull", player.global_position)


func _tick() -> void:
	if ticks < _hit:
		if is_broken():
			_let_it_go()
			return
		_pull()
	elif ticks == _hit:
		_fall()
	elif ticks > _hit + AFTER:
		queue_free()


func _pull() -> void:
	if ticks < _hit - SURE and is_instance_valid(_goal) and _goal.is_alive():
		_spot_now = effects.ground(_goal.global_position, 40.0)
	var born: float = smoothstep(0.0, 1.0, float(ticks) / TIED)
	var t: float = clampf(float(ticks - TIED) / (_hit - TIED), 0.0, 1.0)
	# It resists, gives in, and then nothing holds it.
	var shake: Vector3 = Vector3(sin(ticks * 2.3), cos(ticks * 1.9), sin(ticks * 1.3)) * 0.16 * (1.0 - t) * born
	var at: Vector3 = _home.lerp(_spot_now, pow(t, 2.3)) + shake
	_star.global_position = at
	_star.scale = Vector3.ONE * maxf(SIZE * (0.45 * born + 0.55 * t), 0.02)
	_star.rotation.y = ticks * 0.12
	_halo.global_position = at
	_halo.scale = Vector3.ONE * (0.5 + 6.5 * born + 1.5 * sin(ticks * 0.9) * (1.0 - t))
	_tail.global_position = at
	_lamp.global_position = at
	_lamp.light_energy = 3.2 * born
	var from: Vector3 = stone()
	var line: Vector3 = at - from
	_thread.visible = ticks < _hit - 3
	_thread.global_position = from + line * 0.5
	var up: Vector3 = line.normalized()
	var side: Vector3 = up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
	var thick: float = 1.0 + 0.7 * sin(ticks * 1.7)
	_thread.basis = Basis(side * thick, up * line.length(), side.cross(up) * thick)


func _fall() -> void:
	for gone: Node3D in [_star, _halo, _thread, _lamp]:
		gone.queue_free()
	let_go(_tail)
	var at: Vector3 = _spot_now
	effects.play_at(&"star_hit", at)
	effects.quake(at, attack.radius * 0.85, &"", GOLD)
	effects.scars.break_at(at, attack.radius * 0.62, 2.4)
	shock(at, attack.radius * 1.5, 0.6, GOLD, HOT)
	burst(at + Vector3.UP * 0.5, 1.7, 60, GOLD)
	effects.lamp(at + Vector3.UP * 1.4, GOLD, 7.0, 15.0, 0.6)
	effects.shake(0.6)
	var flash: MeshInstance3D = corona(at + Vector3.UP * 0.9, 9.0, 0.0, GOLD, 0.06)
	var gone_out: Tween = flash.create_tween()
	gone_out.tween_property(flash, ^"scale", Vector3.ONE * 0.1, 0.32).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	gone_out.tween_callback(flash.hide)
	strike(at, attack.radius, attack, [], way)


## Somebody stopped him: the thread breaks and the star stays where it was.
func _let_it_go() -> void:
	let_go(_tail)
	queue_free()
