class_name DragonFire
extends Node3D
## The fire of the dragon: a jet from the mouth to the ground, and what stays burning there. One light, without shadow.
## It burns who stands where it reaches, some times in a second, and the ground that burns does the same for a while.

const FLIGHT: float = 0.42
const BURN_EVERY: int = 9
const PATCH_TICKS: int = 150
const PATCH_APART: float = 1.5
const PATCH_RADIUS: float = 1.2
## What the ground does, as a share of the jet.
const PATCH_SHARE: float = 0.35
const MOST_PATCHES: int = 14
const DEEPEST: float = 12.0


class Patch:
	var at: Vector3
	var left: int
	var flames: CPUParticles3D


var _dragon: Dragon
var _effects: Effects
var _attack: AttackData
var _jet: CPUParticles3D
var _smoke: CPUParticles3D
var _light: OmniLight3D = OmniLight3D.new()
var _burns: bool = false
var _is_pass: bool = false
var _is_leaving: bool = false
var _ticks: int = 0
var _patches: Array[Patch] = []
var _side: int = 0
var _harm: float = 0.0
var _rival_harm: float = 0.0


func _init(dragon: Dragon) -> void:
	_dragon = dragon
	_effects = dragon.effects


func _ready() -> void:
	_jet = Vfx.flames(Settings.amount(150), FLIGHT, 1.9, 1.0)
	_jet.local_coords = false
	_jet.spread = 5.0
	_jet.gravity = Vector3.UP * 1.5
	_jet.emitting = false
	_jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var grows: Curve = Curve.new()
	grows.add_point(Vector2(0.0, 0.16))
	grows.add_point(Vector2(0.6, 0.8))
	grows.add_point(Vector2(1.0, 1.0))
	_jet.scale_amount_curve = grows
	add_child(_jet)
	_smoke = Vfx.smoke(Settings.amount(26), 1.3, 2.2, Color(0.09, 0.08, 0.08, 0.4))
	_smoke.local_coords = false
	_smoke.gravity = Vector3.UP * 2.2
	_smoke.emitting = false
	add_child(_smoke)
	_light.light_color = Color(1.0, 0.45, 0.12)
	_light.omni_range = 13.0
	_light.light_energy = 0.0
	_light.shadow_enabled = false
	add_child(_light)


func start(attack: AttackData, is_pass: bool) -> void:
	_attack = attack
	_is_pass = is_pass
	_burns = true
	_ticks = 0
	_side = _dragon.side
	_harm = attack.damage * _dragon.damage_mult
	_rival_harm = attack.damage * _dragon.rival_harm
	_effects.play_at(&"ember_throw", _dragon.mouth(), 0.55, 0.0, 4.0)
	_effects.play_at(&"king_swing", _dragon.mouth(), 0.6)
	_effects.shake(0.2)


func stop() -> void:
	_burns = false


## The dragon is gone: what burns goes out, and so does this.
func go_out() -> void:
	_burns = false
	_is_leaving = true


func is_burning() -> bool:
	return _burns


func patches() -> int:
	return _patches.size()


func _physics_process(delta: float) -> void:
	if HitStop.is_active():
		return
	_ticks += 1
	_jet.emitting = _burns
	_smoke.emitting = _burns
	var light: float = 0.0
	if _burns:
		var from: Vector3 = _dragon.mouth()
		var to: Vector3 = reaches(from)
		_jet.global_position = from
		var way: Vector3 = to - from
		_jet.direction = way.normalized()
		_jet.initial_velocity_min = way.length() / FLIGHT * 0.85
		_jet.initial_velocity_max = way.length() / FLIGHT * 1.1
		_smoke.global_position = to + Vector3.UP * 0.6
		_light.global_position = from.lerp(to, 0.75) + Vector3.UP * 0.8
		light = 4.5 + sin(_ticks * 1.7) * 0.8
		# the first flames are still on their way
		if _ticks > FLIGHT * 60.0:
			if _ticks % BURN_EVERY == 0:
				_burn(to, _attack.radius, 1.0)
			if _patches.all(func(one: Patch) -> bool: return one.at.distance_to(to) > PATCH_APART):
				_leave_patch(to)
	elif not _patches.is_empty():
		light = 1.6
	_light.light_energy = lerpf(_light.light_energy, light, 1.0 - exp(-8.0 * delta))
	_light.visible = _light.light_energy > 0.03
	for patch: Patch in _patches.duplicate():
		patch.left -= 1
		if patch.left % 30 == 0 and patch.left > 0:
			_burn(patch.at, PATCH_RADIUS, PATCH_SHARE)
		if patch.left == 40:
			patch.flames.emitting = false
		elif patch.left <= 0:
			patch.flames.queue_free()
			_patches.erase(patch)
	if _is_leaving and _patches.is_empty() and not _light.visible:
		queue_free()


## Where the fire meets the ground: ahead of the dragon, or as far as the mouth points.
func reaches(from: Vector3) -> Vector3:
	var way: Vector3 = _dragon.mouth_way() * Vector3(1.0, 0.0, 1.0)
	way = way.normalized() if way.length() > 0.1 else _dragon.get_facing()
	var far: float = Dragon.FIRE_AHEAD - 2.5 if _is_pass else _attack.reach
	var at: Vector3 = from + way * far
	if _is_pass:
		at = _dragon.on_the_line(at)
		at.y = from.y
	return _dragon.floor_under(at)


func _leave_patch(at: Vector3) -> void:
	if _patches.size() >= MOST_PATCHES:
		return
	var patch: Patch = Patch.new()
	patch.at = at
	patch.left = PATCH_TICKS + randi() % 50
	patch.flames = Vfx.flames(Settings.amount(14), 0.7, 0.95, 0.7)
	patch.flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	patch.flames.emission_sphere_radius = PATCH_RADIUS * 0.7
	patch.flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(patch.flames)
	patch.flames.global_position = at + Vector3.UP * 0.25
	_effects.scars.break_at(at, 0.9, 1.0)
	_patches.append(patch)


func _burn(at: Vector3, radius: float, share: float) -> void:
	var is_there: bool = is_instance_valid(_dragon) and _dragon.is_alive()
	var mask: int = HitQuery.PLAYER_HURTBOX_MASK | (HitQuery.ENEMY_HURTBOX_MASK | HitQuery.FRIEND_HURTBOX_MASK if _side != 0 and is_there else 0)
	for target: Hurtbox in HitQuery.find(get_world_3d().direct_space_state, at, Vector3.FORWARD, radius, 360.0, mask):
		var other: Enemy = target.owner as Enemy
		if other != null and (other.side == 0 or other.side == _side):
			continue
		var way: Vector3 = (target.global_position - at) * Vector3(1.0, 0.0, 1.0)
		var hit: Hit = Hit.new(maxi(roundi((_harm if other == null else _rival_harm) * share), 1), way.normalized() if way.length() > 0.1 else Vector3.FORWARD, _attack.knockback * share)
		hit.burns = true
		hit.source = _dragon if _side != 0 and is_there else null
		target.take(hit)
