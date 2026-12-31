class_name CrownEmbers
extends Node3D
## Queda da Coroa with the whole Dragon: five cracks of ember stay open around the blow, and a second later they explode.

const COUNT: int = 5
const NEAR: float = 1.3
const LONG: float = 4.3
const OPEN_TICKS: int = 12
const WAIT_TICKS: int = 60
const LEAVE_TICKS: int = 50
const HALF_WIDE: float = 1.15

var _powers: GearPowers
var _effects: Effects
var _middle: Vector3
var _way: Vector3
var _rifts: Array[Rift] = []
var _ways: Array[Vector3] = []
var _ticks: int = 0


static func open(powers: GearPowers, hero: Player, way: Vector3) -> void:
	var embers: CrownEmbers = CrownEmbers.new()
	embers._powers = powers
	embers._effects = hero.effects
	embers._way = Vector3(way.x, 0.0, way.z).normalized()
	embers._middle = hero.global_position + embers._way * GearPowers.CROWN.ahead
	hero.effects.add_child(embers)


func _ready() -> void:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for i: int in COUNT:
		var out: Vector3 = _way.rotated(Vector3.UP, TAU * (i + 0.5) / COUNT)
		var long: float = LONG
		while long > 0.8 and not HitQuery.is_clear(space, _middle, _middle + out * (NEAR + long)):
			long -= 0.4
		_ways.append(out)
		_rifts.append(Rift.make(_effects, _middle + out * NEAR, out, long, Color(1.0, 0.17, 0.02)))
	_effects.play_at(&"ember_charge", _middle)


func _physics_process(_delta: float) -> void:
	if HitStop.is_active():
		return
	_ticks += 1
	if _ticks == WAIT_TICKS:
		_explode()
	var part: float = float(_ticks) / WAIT_TICKS
	var heat: float = 0.35 + 0.65 * part * part + 0.18 * sin(_ticks * (0.25 + part * 0.5)) if _ticks < WAIT_TICKS else 1.0 - 0.8 * smoothstep(0.0, LEAVE_TICKS, _ticks - WAIT_TICKS)
	for rift: Rift in _rifts:
		rift.write(rift.long * minf(float(_ticks) / OPEN_TICKS, 1.0), heat, 1.0 - smoothstep(WAIT_TICKS + LEAVE_TICKS * 0.4, WAIT_TICKS + LEAVE_TICKS, _ticks))
	if _ticks >= WAIT_TICKS + LEAVE_TICKS:
		for rift: Rift in _rifts:
			rift.queue_free()
		queue_free()


func _explode() -> void:
	var struck: Array[Enemy] = []
	for i: int in _rifts.size():
		var from: Vector3 = _rifts[i].global_position
		var out: Vector3 = _ways[i]
		var long: float = _rifts[i].long
		for enemy: Enemy in _powers.enemies(from + out * long * 0.5, long * 0.5 + HALF_WIDE):
			var offset: Vector3 = enemy.global_position - from
			var along: float = clampf(offset.dot(out), 0.0, long)
			if struck.has(enemy) or Vector2(offset.x - out.x * along, offset.z - out.z * along).length() > HALF_WIDE + enemy.hurtbox.body_radius:
				continue
			struck.append(enemy)
			_powers.hurt(enemy, GearPowers.EMBER_DAMAGE, _middle, 7.0)
		_blow(from, out, long)
	_effects.play_at(&"ember_burst", _middle, 0.8, 0.0, 4.0)
	_effects.play_at(&"king_slam", _middle)
	_effects.lamp(_middle + Vector3.UP * 1.4, Vfx.FIRE, 7.0, 10.0, 0.55)
	_effects.shake(0.26)


## A wall of fire along the crack.
func _blow(from: Vector3, out: Vector3, long: float) -> void:
	var fire: CPUParticles3D = GearPowers.sized(Vfx.flames(Settings.amount(40), 0.62, 1.15, 1.0))
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fire.emission_box_extents = Vector3(0.22, 0.1, long * 0.5)
	fire.direction = Vector3.UP
	fire.spread = 14.0
	fire.initial_velocity_min = 2.5
	fire.initial_velocity_max = 7.0
	fire.damping_min = 4.0
	fire.damping_max = 8.0
	var smoke: CPUParticles3D = GearPowers.sized(Vfx.smoke(Settings.amount(14), 1.3, 1.6, Color(0.05, 0.035, 0.03, 0.6)))
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	smoke.emission_box_extents = Vector3(0.3, 0.2, long * 0.5)
	smoke.gravity = Vector3.UP * 2.2
	for puff: CPUParticles3D in [smoke, fire]:
		puff.one_shot = true
		puff.explosiveness = 0.88
		_effects.add_child(puff)
		puff.global_position = _effects.ground(from + out * long * 0.5) + Vector3.UP * 0.2
		puff.basis = Basis.looking_at(out)
		puff.emitting = true
		puff.finished.connect(puff.queue_free)
	var coals: ShardBurst = ShardBurst.new(ShardBurst.splinters(Settings.amount(26), Vector3(0.7, 0.2, 0.7), 0.24), Vector3.DOWN * 0.9, 1.0, 7.5, 12.0, Color(1.0, 0.42, 0.12), false)
	_effects.add_child(coals)
	coals.global_position = _effects.ground(from + out * long * 0.55) + Vector3.UP * 0.3
