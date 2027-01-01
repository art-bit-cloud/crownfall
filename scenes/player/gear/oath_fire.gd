class_name OathFire
extends Node3D
## The blade of the oath burns until its three blows are gone.

const SPOTS: Array[float] = [0.35, 0.7, 1.05, 1.35]

var _hero: Player
var _flames: Array[CPUParticles3D] = []
var _lamp: OmniLight3D = OmniLight3D.new()
var _heat: float = 1.0
var _is_leaving: bool = false
var _age: float = 0.0


func _init(hero: Player) -> void:
	_hero = hero
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	for i: int in SPOTS.size():
		var fire: CPUParticles3D = GearPowers.sized(Vfx.flames(Settings.amount(11), 0.30, 0.34, 0.25))
		fire.local_coords = false
		fire.one_shot = false
		fire.explosiveness = 0.0
		fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		fire.emission_sphere_radius = 0.04
		add_child(fire)
		fire.emitting = true
		_flames.append(fire)
	_lamp.light_color = Vfx.FIRE
	_lamp.omni_range = 4.0
	_lamp.shadow_enabled = false
	add_child(_lamp)
	_follow()
	_hero.effects.play(&"might_rise")
	_hero.effects.play(&"ember_charge", 4.0)
	_hero.effects.lamp(_hero.global_position + Vector3.UP * 1.3, Vfx.FIRE, 3.0, 5.0, 0.45)


func weaken(part: float) -> void:
	_heat = lerpf(0.55, 1.0, part)


func leave() -> void:
	_is_leaving = true
	_age = 0.0
	for fire: CPUParticles3D in _flames:
		fire.emitting = false


func _process(delta: float) -> void:
	_age += delta
	if not is_instance_valid(_hero) or (_is_leaving and _age > 0.6):
		if is_instance_valid(_hero):
			_hero.visual.heat_trails(1.0, Color.WHITE, 0.0)
		queue_free()
		return
	_follow()
	var left: float = maxf(1.0 - _age / 0.3, 0.0) if _is_leaving else 1.0
	_lamp.light_energy = (0.9 + 0.2 * sin(_age * 19.0)) * _heat * left * Settings.effects_power
	_hero.visual.heat_trails(1.0 + 1.3 * _heat * left, Vfx.EMBER, 0.9 * left)


func _follow() -> void:
	for i: int in _flames.size():
		_flames[i].global_position = _hero.visual.blade_point(SPOTS[i])
	_lamp.global_position = _hero.visual.blade_point(0.9)
