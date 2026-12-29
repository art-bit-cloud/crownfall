class_name NightSmoke
extends NinjaRite
## Fumaca: a cloud that stays on the ground. Whoever fights beside her is faster and hits harder in it, and no enemy sees who is inside.
## A boss loses her only for moments. The cloud is thick at the rim and low in the middle, so that who plays sees everything.

const REACH: float = 5.5
const LASTS: int = 480
const EVERY: int = 10
## Of each turn of the boss, how long he is blind.
const BOSS_TURN: int = 240
const BOSS_BLIND: int = 90
const GROWS: int = 18
## Stay a little after leaving.
const LINGERS: int = 30
## The color of the smoke, of the rim and of the light: far from the orange that warns of a blow.
const NIGHT: Color = Color(0.25, 0.22, 0.33)
const MOON: Color = Color(0.62, 0.52, 1.0)
const PACE: float = 1.25
const POWER: float = 1.3
const HASTE: String = "res://data/buffs/haste.tres"
const MIGHT: String = "res://data/buffs/might.tres"

var _clouds: Array[CPUParticles3D] = []
var _rim: MeshInstance3D
var _paint: StandardMaterial3D
var _light: OmniLight3D
var _was_inside: bool = false


func _open(_spot: Vector3) -> void:
	top_level = true
	global_position = effects.ground(player.global_position)
	_clouds.append(_cloud(260, REACH - 1.3, REACH + 0.2, 4.2, 1.0, 0.58))
	_clouds.append(_cloud(110, 0.6, REACH - 1.2, 3.4, 0.10, 0.30))
	# It opens from her feet to the rim.
	var burst: CPUParticles3D = _cloud(24, 0.0, 1.6, 3.4, 0.3, 0.40)
	burst.transparency = 0.0
	burst.preprocess = 0.0
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.lifetime = 0.9
	burst.direction = Vector3.RIGHT
	burst.spread = 180.0
	burst.flatness = 0.9
	burst.initial_velocity_min = 6.0
	burst.initial_velocity_max = 11.0
	burst.damping_min = 7.0
	burst.damping_max = 11.0
	_paint = StandardMaterial3D.new()
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_paint.albedo_color = Color(MOON, 0.45)
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = REACH - 0.03
	ring.outer_radius = REACH
	ring.rings = 72
	ring.ring_segments = 6
	_rim = MeshInstance3D.new()
	_rim.mesh = ring
	_rim.material_override = _paint
	_rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rim.position.y = 0.05
	_rim.scale = Vector3(0.05, 1.0, 0.05)
	add_child(_rim)
	_light = OmniLight3D.new()
	_light.light_color = MOON
	_light.light_energy = 1.4
	_light.omni_range = REACH + 1.5
	_light.position.y = 2.0
	add_child(_light)
	effects.shake(0.3)
	effects.play_at(&"brute_slam", global_position, 1.3)
	effects.play_at(&"spin", global_position, 0.6)


func _cloud(amount: int, inner: float, outer: float, size: float, high: float, thick: float) -> CPUParticles3D:
	var cloud: CPUParticles3D = Vfx.shadow_smoke(Settings.amount(amount), 2.2, size)
	cloud.one_shot = false
	cloud.explosiveness = 0.0
	cloud.randomness = 0.4
	cloud.damping_min = 0.0
	cloud.damping_max = 0.2
	cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	cloud.emission_ring_axis = Vector3.UP
	cloud.emission_ring_height = high
	cloud.emission_ring_radius = outer
	cloud.emission_ring_inner_radius = inner
	cloud.direction = Vector3.UP
	cloud.spread = 80.0
	cloud.initial_velocity_min = 0.1
	cloud.initial_velocity_max = 0.45
	cloud.gravity = Vector3(0.0, 0.12, 0.0)
	var ramp: Gradient = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.7, 1.0])
	ramp.colors = PackedColorArray([Color(NIGHT, 0.0), Color(NIGHT, thick), Color(NIGHT * 0.8, thick * 0.8), Color(NIGHT * 0.7, 0.0)])
	cloud.color_ramp = ramp
	cloud.angular_velocity_min = -14.0
	cloud.angular_velocity_max = 14.0
	# Full from the first moment, and shown little by little: a particle that was not born yet is a black stain in the middle.
	cloud.preprocess = cloud.lifetime
	cloud.position.y = 0.25
	cloud.transparency = 1.0
	add_child(cloud)
	cloud.emitting = true
	return cloud


func _exit_tree() -> void:
	if is_instance_valid(player):
		player.leave_mist()


func _tick() -> void:
	if not is_instance_valid(player) or ticks > LASTS + 150:
		queue_free()
		return
	var grown: float = 1.0 - pow(1.0 - minf(float(ticks) / GROWS, 1.0), 3.0)
	_rim.scale = Vector3(grown, 1.0, grown)
	if ticks <= GROWS:
		for cloud: CPUParticles3D in _clouds:
			cloud.transparency = 1.0 - grown
	if ticks >= LASTS:
		if ticks == LASTS:
			for cloud: CPUParticles3D in _clouds:
				cloud.emitting = false
		var gone: float = clampf(1.0 - (ticks - LASTS) / 40.0, 0.0, 1.0)
		_paint.albedo_color.a = 0.45 * gone
		_light.light_energy = 1.4 * gone
		return
	# The last second and a half warns.
	_paint.albedo_color.a = 0.45 if ticks < LASTS - 90 else 0.25 + 0.20 * sin(ticks * 0.35)
	if ticks % EVERY == 0:
		_blind()
		_help()


func is_inside(where: Vector3) -> bool:
	return Vector2(where.x - global_position.x, where.z - global_position.z).length() < REACH and absf(where.y - global_position.y) < 2.5


func _blind() -> void:
	var hides_her: bool = is_inside(player.global_position)
	for enemy: Enemy in enemies(global_position, 30.0):
		if not hides_her and not is_inside(enemy.global_position):
			continue
		if enemy is King and ticks % BOSS_TURN >= BOSS_BLIND:
			continue
		# Out of the cloud they only know that she is in it.
		enemy.blind(EVERY + 4, global_position)


## The buffs of the group when the game has them; without them, the same two on the Ninja herself.
func _help() -> void:
	if player.has_node(^"StatusComponent") and ResourceLoader.exists(HASTE):
		if ticks % 60 != EVERY:
			return
		var own: Node = player.get_node(^"StatusComponent")
		for ally: Node in get_tree().get_nodes_in_group(&"allies"):
			if ally.call("is_alive") and is_inside((ally.call("body") as Node3D).global_position):
				ally.call("take", load(HASTE), own)
				ally.call("take", load(MIGHT), own)
		return
	var inside: bool = is_inside(player.global_position)
	if inside:
		player.enter_mist(EVERY + LINGERS, PACE, POWER)
		if not _was_inside:
			player.visual.flash(Color(MOON, 0.45), 8, true)
			effects.play(&"sword_draw")
	_was_inside = inside
