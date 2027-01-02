class_name Effects
extends Node3D
## Impact feedback: sounds, damage numbers, slashes, sparks and ground warnings.

signal shook(strength: float)

## Cold light of the dead: not the white and cyan of the hero nor the red of danger.
const NUMBERS: Font = preload("res://ui/number_font.tres")
const GRAVE_LIGHT: Color = Color(0.16, 0.72, 0.52)
const HEAL_LIGHT: Color = Color(0.22, 1.0, 0.42)
## With more than this at once, the rest of the experience comes without strands.
const MOST_WISPS: int = 12
const WARNING_SHADER: Shader = preload("res://scenes/effects/warning.gdshader")
## The red marks of the enemy blows on the ground. The owner took them out: the body of the enemy tells the blow.
## They still exist, unseen, because the attacks count on them. True brings them back.
const SHOWS_WARNINGS: bool = false

## Tells the ground of a place, "stone", "dirt" or "grass". Each area may give its own.
var surface_at: Callable = func(_where: Vector3) -> StringName: return &"stone"

## Where the ground stays broken.
var scars: GroundScars = GroundScars.new()

var _slowed: bool = false
var _sounds: Sounds = Sounds.new()
var _spark: BoxMesh = BoxMesh.new()
var _vfx: Vfx = Vfx.new()
var _cards: FxCards = FxCards.new()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_sounds)
	add_child(_vfx)
	add_child(_cards)
	scars.effects = self
	add_child(scars)
	_spark.size = Vector3(0.028, 0.028, 0.20)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	_spark.material = material


func play(sound: StringName, softer_db: float = 0.0) -> void:
	_sounds.play(sound, softer_db)


func play_at(sound: StringName, where: Vector3, pitch: float = 1.0, from: float = 0.0, louder_db: float = 0.0) -> void:
	_sounds.play_at(sound, where, pitch, from, louder_db)


func murmur(sound: StringName, where: Vector3, pitch: float = 1.0) -> void:
	_sounds.murmur(sound, where, pitch)


## What flies from the mouth of an animal that eats. ahead is where it looks, strength 1 for a bite and less for chewing.
func feed(meal: AnimalData.Meal, where: Vector3, ahead: Vector3, strength: float) -> void:
	if Settings.shows_effects:
		_vfx.feed(meal, where, ahead, strength, Settings.amount(100) * 0.01)


func set_heartbeat(on: bool) -> void:
	_sounds.set_heartbeat(on)


## The sheets of the class that the player took.
func prepare(hero: StringName) -> void:
	_cards.prepare(hero)


func invite(heroes: Array[StringName]) -> void:
	_cards.invite(heroes)


## One picture of the class. See FxCards.
func card(hero: StringName, sheet: StringName, where: Vector3, size: float = 0.0, yaw: float = 0.0, follows: Node3D = null, seconds: float = 0.0) -> FxCards.Card:
	return _cards.show_card(hero, sheet, where, size, yaw, follows, seconds)


func end_card(which: FxCards.Card) -> void:
	_cards.stop(which)


func glow(hero: StringName, where: Vector3, energy: float, seconds: float) -> void:
	_cards.glow(hero, where, energy, seconds)


## A short light without shadow, in any color.
func lamp(where: Vector3, color: Color, energy: float, reach: float, seconds: float) -> void:
	_cards.lamp(where, color, energy, reach, seconds)


## Stars that turn around the head of whoever is dizzy.
func dizzy(who: Node3D, height: float, seconds: float) -> void:
	var ring: Node3D = Node3D.new()
	ring.position.y = height
	for i: int in 5:
		var star: Sprite3D = Sprite3D.new()
		star.texture = Vfx.STAR
		star.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		star.pixel_size = 0.46 / Vfx.STAR.get_width()
		star.modulate = Color(1.0, 0.93, 0.62)
		star.position = Vector3(0.32, 0.0, 0.0).rotated(Vector3.UP, TAU * i / 5.0)
		ring.add_child(star)
	who.add_child(ring)
	var turn: Tween = ring.create_tween()
	turn.tween_property(ring, ^"rotation:y", seconds * 5.0, seconds)
	turn.tween_callback(ring.queue_free)


## A blow far from the eye does not shake it.
func _felt(where: Vector3) -> float:
	var eye: Camera3D = get_viewport().get_camera_3d()
	return 1.0 if eye == null else 1.0 - smoothstep(18.0, 40.0, eye.global_position.distance_to(where))


func shake(strength: float) -> void:
	shook.emit(strength)


## A body that hits the floor or a wall. size: 1 is a common skeleton.
func body_fall(where: Vector3, speed: float, size: float) -> void:
	var strength: float = clampf(speed / 7.0, 0.25, 1.0)
	play_at(StringName("footstep_%s" % surface_at.call(where)), where, 0.62 / sqrt(size))
	if strength > 0.55 or size > 1.5:
		play_at(&"brute_step", where, 1.15 / sqrt(size))
	if GameFeel.now().has_dust:
		var floor_place: Vector3 = ground(where)
		for i: int in 4:
			_vfx.dust(floor_place, Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 4.0 + 0.4), Settings.amount(roundi(1.0 + 3.0 * strength)))
	if size > 1.5:
		shake(0.06 * size * strength * _felt(where))


## A moment of slow time at the end of a fight. It is counted in real time and never adds up.
func slow_time(scale: float = GameFeel.now().slow_scale, seconds: float = GameFeel.now().slow_seconds) -> void:
	if _slowed or seconds <= 0.0:
		return
	_slowed = true
	var before: float = Engine.time_scale
	Engine.time_scale = before * scale
	get_tree().create_timer(seconds, true, false, true).timeout.connect(_end_slow_time.bind(before))


func _end_slow_time(before: float) -> void:
	if _slowed:
		_slowed = false
		Engine.time_scale = before


func _exit_tree() -> void:
	if _slowed:
		_slowed = false
		Engine.time_scale = 1.0


## The floor under a point.
func ground(where: Vector3, deep: float = 4.0) -> Vector3:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(where + Vector3.UP * 1.5, where + Vector3.DOWN * deep, HitQuery.WORLD_MASK)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	return hit["position"] if not hit.is_empty() else where


## Green mist that a soul leaves on its way.
func soul_tail() -> CPUParticles3D:
	return Vfx.soul_tail(Settings.amount(22))


## A soul that goes from one place to another and vanishes there.
func soul_way(from: Vector3, to: Node3D, height: float) -> void:
	_vfx.soul_way(from, to, height, Settings.amount(26))


func damage_number(where: Vector3, amount: int, critical: bool) -> void:
	_number(where, str(amount) + ("!" if critical else ""), Color(1.0, 0.70, 0.27) if critical else Color(0.96, 0.91, 0.80),
			104 if critical else 66, Color(0.30, 0.03, 0.02) if critical else Color(0.05, 0.035, 0.03))


func heal_number(where: Vector3, amount: int) -> void:
	_number(where, "+%d" % amount, Color(0.62, 0.90, 0.52), 66)


func slash(where: Vector3, direction: Vector3, radius: float, arc_deg: float, left_to_right: bool, heavy: bool, color: Color = Vfx.ICE, power: float = 1.0) -> void:
	_vfx.slash(where, direction, radius, arc_deg, left_to_right, heavy, color, power)


## The wind behind a dash, while it moves.
func gust(who: Node3D, direction: Vector3, seconds: float) -> void:
	_vfx.gust(who, direction, seconds, Settings.effects_power, Settings.amount(22))


## He leaves as smoke with violet fire in it.
func haunt(who: Node3D, direction: Vector3, seconds: float, color: Color) -> void:
	_vfx.gust(who, direction, seconds, Settings.effects_power * 0.2, 0, color)
	_vfx.shadow_puff(who.global_position + Vector3.UP * 0.4, Settings.amount(18))
	shadow_run(who, seconds)


func shade(visual: CharacterVisual, color: Color, seconds: float, late: float = 0.0) -> void:
	_vfx.shade(visual, color, seconds, Settings.effects_power, late)


## The dark cut of the great scythe.
func reap(where: Vector3, direction: Vector3, radius: float, arc_deg: float, left_to_right: bool, color: Color) -> void:
	_vfx.reap(where, direction, radius, arc_deg, left_to_right, false, color, Settings.effects_power, Settings.amount(26 if arc_deg < 300.0 else 44))
	if arc_deg >= 300.0:
		_vfx.ring(ground(where), radius, color, 0.4, 1.1)
		_vfx.shadow_puff(where, Settings.amount(10))
		shook.emit(0.22)


## The thin cut of a katana.
func razor(where: Vector3, direction: Vector3, radius: float, arc_deg: float, left_to_right: bool, lean: float, color: Color) -> void:
	_vfx.razor(where, direction, radius, arc_deg, left_to_right, lean, color, Settings.effects_power)


## The great scythe falls and its beak breaks the floor.
func fell(where: Vector3, direction: Vector3, radius: float, color: Color) -> void:
	_vfx.reap(where, direction, radius, 170.0, false, true, color, Settings.effects_power, Settings.amount(20))
	var hole: Vector3 = ground(where + direction * radius * 0.62)
	quake(hole, 1.7, &"brute_slam", color)
	_burst(hole + Vector3.UP * 0.1, Vector3.UP - direction * 0.2, 22, Vfx.EMBER, 7.5, 50.0)
	_vfx.shadow_puff(hole, Settings.amount(8))


func cleave(where: Vector3, size: float, lean: float, color: Color) -> void:
	_vfx.cleave(where, size, lean, color, Settings.effects_power)


## The air that a fist or a foot pushes.
## A blow in the back: a thin red cross that closes on the body, and a deeper sound.
func back_blow(where: Vector3, color: Color, is_ambush: bool) -> void:
	play_at(&"hit_heavy", where, 0.72 if is_ambush else 0.9)
	cleave(where, 2.6 if is_ambush else 1.6, PI * 0.5, color)
	if is_ambush:
		_number(where + Vector3.UP * 1.0, tr(&"HIT_AMBUSH"), Color(1.0, 0.22, 0.25), 40)


## A body driven against a wall. out: away from the wall.
func wall_crash(where: Vector3, out: Vector3, speed: float, size: float) -> void:
	var strength: float = clampf(speed / 9.0, 0.4, 1.0)
	play_at(&"brute_step", where, 1.25 / sqrt(maxf(size, 0.5)))
	play_at(&"footstep_stone", where, 0.7)
	_burst(where, out, roundi(14.0 * strength), Color(0.62, 0.59, 0.55), 5.0, 60.0)
	if GameFeel.now().has_dust:
		var along: Vector3 = out.cross(Vector3.UP)
		for way: Vector3 in [out, along + out * 0.4, -along + out * 0.4] as Array[Vector3]:
			_vfx.dust(where, way, Settings.amount(roundi(5.0 * strength)), 0.9)
		_vfx.dust(ground(where) + out * 0.2, out, Settings.amount(4))
	shake(0.16 * strength * _felt(where))


func punch(where: Vector3, direction: Vector3, heavy: bool, color: Color = Vfx.ICE) -> void:
	_vfx.punch(where, direction, heavy, color)


## A heavy blade that ends on the floor: sparks, stone and dust.
func crash(where: Vector3, direction: Vector3) -> void:
	quake(where, 1.2, &"brute_slam")
	_burst(where + Vector3.UP * 0.1, Vector3.UP - direction * 0.3, 18, Color(1.0, 0.86, 0.55), 7.0, 55.0)


## Energy that leaves the point of a staff.
func bolt(from: Vector3, direction: Vector3, reach: float, color: Color) -> void:
	_vfx.bolt(from, direction, reach, color)


## The ground opens under an enemy that rises.
func unearth(where: Vector3, radius: float) -> void:
	_vfx.grave(where, slope(where), radius, 1.5, GRAVE_LIGHT)
	lamp(where + Vector3.UP * 0.4, GRAVE_LIGHT, 0.8, 3.0, 0.9)


## Runes under whoever arrives.
func arrival(where: Vector3, radius: float, color: Color = Vfx.SPIRIT) -> void:
	_vfx.circle(where, radius, color, 1.1)


## Follows the enemy. The caller frees it if the attack is interrupted.
func ground_warning(enemy: Enemy, radius: float, arc_deg: float, ticks: int) -> Node3D:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = WARNING_SHADER
	var arc: MeshInstance3D = Vfx.fan(radius, arc_deg, material)
	enemy.visual.add_child(arc)
	arc.position.y = 0.05
	_lay(arc, enemy)
	arc.visible = SHOWS_WARNINGS
	_fill(arc, material, ticks)
	return arc


## A circle that stays where it was put.
func spot_warning(where: Vector3, radius: float, ticks: int) -> Node3D:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = WARNING_SHADER
	var circle: MeshInstance3D = Vfx.fan(radius, 360.0, material)
	circle.position = where + Vector3.UP * 0.06
	add_child(circle)
	circle.quaternion = slope(where)
	circle.visible = SHOWS_WARNINGS
	_fill(circle, material, ticks)
	return circle


## A lane in front of the enemy.
func lane_warning(enemy: Enemy, length: float, width: float, ticks: int) -> Node3D:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = WARNING_SHADER
	material.set_shader_parameter(&"is_lane", true)
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(width, length)
	var lane: MeshInstance3D = MeshInstance3D.new()
	lane.mesh = plane
	lane.material_override = material
	lane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	enemy.visual.add_child(lane)
	_lay(lane, enemy)
	lane.position = lane.basis * Vector3(0.0, 0.0, -length * 0.5) + Vector3.UP * 0.05
	lane.visible = SHOWS_WARNINGS
	_fill(lane, material, ticks)
	return lane


## The marks follow the ramps.
func _lay(mark: Node3D, enemy: Enemy) -> void:
	var yaw: Quaternion = Quaternion(Vector3.UP, enemy.visual.global_rotation.y)
	mark.quaternion = yaw.inverse() * slope(enemy.global_position) * yaw


func slope(where: Vector3) -> Quaternion:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(where + Vector3.UP * 0.5, where + Vector3.DOWN, HitQuery.WORLD_MASK)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	return Quaternion(Vector3.UP, hit["normal"]) if not hit.is_empty() else Quaternion.IDENTITY


## The coal grows in the hand until the throw.
func hand_coal(visual: CharacterVisual, ticks: int) -> Node3D:
	var ember: Node3D = coal(0.2)
	ember.scale = Vector3.ONE * 0.1
	ember.create_tween().tween_property(ember, "scale", Vector3.ONE, ticks / 60.0)
	return visual.attach("hand_r", ember)


static func coal(radius: float) -> Node3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(2.4, 0.75, 0.16)
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	ball.radial_segments = 12
	ball.rings = 6
	ball.material = material
	var ember: MeshInstance3D = MeshInstance3D.new()
	ember.mesh = ball
	ember.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fire: CPUParticles3D = Vfx.flames(16, 0.34, radius * 4.2, 0.5)
	fire.local_coords = false
	ember.add_child(fire)
	return ember


func coal_burst(where: Vector3) -> void:
	# The recording grows before the blast: starts near it.
	play_at(&"ember_burst", where, 1.0, 0.12)
	_burst(where, Vector3.UP, 14, Color(1.0, 0.45, 0.12), 5.0, 90.0)
	_vfx.blast(where)


## Dust, a crack and a shake where something heavy hits the floor.
func quake(where: Vector3, radius: float, sound: StringName = &"", color: Color = Color(0.75, 0.70, 0.64)) -> void:
	if sound != &"":
		play_at(sound, where)
	shook.emit((0.12 + radius * 0.06) * _felt(where))
	var floor_place: Vector3 = Vector3(where.x, where.y + 0.02, where.z)
	_vfx.crack(floor_place, radius)
	_vfx.ring(floor_place, radius * 1.15, color, 0.4, 0.9)
	for i: int in 8:
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0)
		_vfx.dust(floor_place + out * radius * 0.5, out, 3, 1.5)


## The shadow of somebody who is not there: black smoke that runs along the ground with him.
func shadow_run(who: Node3D, seconds: float) -> void:
	var smoke: CPUParticles3D = Vfx.shadow_smoke(Settings.amount(34), 0.42, 1.0)
	smoke.local_coords = false
	smoke.position = Vector3.UP * 0.35
	who.add_child(smoke)
	var tween: Tween = smoke.create_tween()
	tween.tween_interval(seconds)
	tween.tween_callback(func() -> void: smoke.emitting = false)
	tween.tween_interval(0.6)
	tween.tween_callback(smoke.queue_free)


func shadow_puff(where: Vector3, amount: int) -> void:
	_vfx.shadow_puff(where, Settings.amount(amount))


## A black bolt with a pale edge, for some moments. It is only a picture: the blow is of who called it.
func thunder(where: Vector3, color: Color) -> void:
	var drawn: ImmediateMesh = ImmediateMesh.new()
	var glow_paint: StandardMaterial3D = StandardMaterial3D.new()
	glow_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	glow_paint.disable_fog = true
	glow_paint.albedo_color = color * 2.2
	var ink: StandardMaterial3D = StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.disable_fog = true
	ink.render_priority = 1
	ink.albedo_color = Color(0.006, 0.006, 0.012)
	var eye: Camera3D = get_viewport().get_camera_3d()
	var side: Vector3 = eye.global_basis.x if eye != null else Vector3.RIGHT
	for branch: int in 4:
		var at: Vector3 = where + (Vector3.UP * randf_range(3.0, 8.0) if branch > 0 else Vector3.ZERO)
		var steps: int = 5 if branch > 0 else 12
		var wide: float = 0.035 if branch > 0 else 0.10
		var lean: float = randf_range(-0.9, 0.9) if branch > 0 else 0.0
		var points: Array[Vector3] = []
		for i: int in steps:
			points.append(at)
			at += Vector3.UP * randf_range(0.8, 1.5) + side * (randf_range(-0.7, 0.7) + lean)
		for paint: StandardMaterial3D in [glow_paint, ink]:
			drawn.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, paint)
			for i: int in steps:
				var thin: float = wide * (1.0 - float(i) / steps * 0.6) * (0.8 if paint == ink else 1.25)
				drawn.surface_add_vertex(points[i] - side * thin)
				drawn.surface_add_vertex(points[i] + side * thin)
			drawn.surface_end()
	var bolt_mesh: MeshInstance3D = MeshInstance3D.new()
	bolt_mesh.mesh = drawn
	bolt_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bolt_mesh)
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_color = color
	lamp.light_energy = 4.0
	lamp.omni_range = 16.0
	add_child(lamp)
	lamp.global_position = where + Vector3.UP * 3.0
	var tween: Tween = lamp.create_tween()
	tween.tween_property(lamp, ^"light_energy", 1.0, 0.07)
	tween.tween_property(lamp, ^"light_energy", 3.0, 0.03)
	tween.tween_callback(bolt_mesh.queue_free)
	tween.tween_property(lamp, ^"light_energy", 0.0, 0.25)
	tween.tween_callback(lamp.queue_free)


## Soft puffs kicked up by the feet and by the shoulder in the roll.
func dust(where: Vector3, direction: Vector3, amount: int) -> void:
	_vfx.dust(where, direction, amount)


func hit_burst(where: Vector3, direction: Vector3, critical: bool, armored: bool = false) -> void:
	_burst(where, direction, 16 if critical else 8, Color(1.0, 0.95, 0.75), 7.0, 45.0)
	_vfx.hit(where, critical, armored)


## Rotten liquid thrown from the mouth to the ground ahead, for as long as the blow counts, and the stain that it leaves.
func spew(enemy: Enemy, reach: float, ticks: int, color: Color = Color(0.36, 0.34, 0.09), light: Color = Color(0.12, 0.13, 0.02), wet_color: Color = Color(0.10, 0.12, 0.03, 0.8), is_thick: bool = false) -> void:
	const FALL: float = 9.0
	const FLIGHT: float = 0.42
	var jet: CPUParticles3D = CPUParticles3D.new()
	var drop: CapsuleMesh = CapsuleMesh.new()
	drop.radius = 0.024
	drop.height = 0.30
	drop.radial_segments = 6
	drop.rings = 2
	if is_thick:
		# wax comes in lumps, not in threads
		drop.radius = 0.016
		drop.height = 0.15
		drop.radial_segments = 8
		drop.rings = 3
	var skin: StandardMaterial3D = StandardMaterial3D.new()
	skin.albedo_color = color
	skin.roughness = 0.25
	skin.emission_enabled = true
	skin.emission = light
	if is_thick:
		# with no shade on each drop they melt into one stream
		skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		skin.emission_enabled = false
		skin.vertex_color_use_as_albedo = true
		var tones: Gradient = Gradient.new()
		tones.set_color(0, Color(0.62, 0.50, 0.38))
		tones.set_color(1, Color(1.25, 1.15, 0.95))
		jet.color_initial_ramp = tones
	drop.material = skin
	jet.mesh = drop
	jet.amount = Settings.amount(900 if is_thick else 700)
	jet.lifetime = FLIGHT
	jet.local_coords = false
	jet.direction = Vector3(0.0, 0.12, -1.0)
	jet.particle_flag_align_y = true
	jet.spread = 4.0
	jet.initial_velocity_min = reach * 0.66 / FLIGHT
	jet.initial_velocity_max = reach * 0.84 / FLIGHT
	jet.gravity = Vector3.DOWN * FALL
	jet.scale_amount_min = 0.3 if is_thick else 0.4
	jet.scale_amount_max = 1.3
	if is_thick:
		jet.spread = 5.0
		jet.initial_velocity_min = reach * 0.50 / FLIGHT
	jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(jet)
	var stain: MeshInstance3D = MeshInstance3D.new()
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = reach * 0.26
	disc.bottom_radius = disc.top_radius
	disc.height = 0.012
	var wet: StandardMaterial3D = skin.duplicate()
	wet.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.albedo_color = wet_color
	wet.roughness = 0.7
	wet.metallic_specular = 0.15
	wet.emission_enabled = false
	disc.material = wet
	stain.mesh = disc
	stain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stain)
	stain.global_position = ground(enemy.global_position + enemy.get_facing() * reach * 0.62) + Vector3.UP * 0.02
	stain.scale = Vector3(0.2, 1.0, 0.2)
	var spread: Tween = stain.create_tween()
	spread.tween_property(stain, "scale", Vector3(0.8, 1.0, 1.15), ticks / 60.0 + 0.2).set_ease(Tween.EASE_OUT)
	spread.tween_interval(1.2)
	spread.tween_property(wet, "albedo_color:a", 0.0, 0.8)
	spread.tween_callback(stain.queue_free)
	var follow: Tween = jet.create_tween()
	follow.tween_method(_at_mouth.bind(jet, enemy), 0.0, 1.0, ticks / 60.0)
	follow.tween_callback(jet.set.bind(&"emitting", false))
	follow.tween_interval(FLIGHT + 0.1)
	follow.tween_callback(jet.queue_free)


func _at_mouth(_share: float, jet: CPUParticles3D, enemy: Variant) -> void:
	if not is_instance_valid(enemy) or (enemy as Enemy).state != Enemy.State.ATTACK:
		jet.emitting = false
		return
	var facing: Vector3 = (enemy as Enemy).get_facing()
	jet.global_position = (enemy as Enemy).visual.bone_point(&"head") + facing * 0.14 + Vector3.UP * 0.02
	jet.global_basis = Basis.looking_at(facing)


func coin_burst(where: Vector3, color: Color, amount: int) -> void:
	_burst(where, Vector3.UP, amount, color, 5.0, 60.0)


## Experience that leaves the body and enters the hero.
func xp_wisps(from: Vector3, to: Node3D, xp: int) -> void:
	if not Settings.shows_effects or get_tree().get_node_count_in_group(&"xp_wisps") >= MOST_WISPS:
		return
	var wisps: XpWisps = XpWisps.new()
	wisps.add_to_group(&"xp_wisps")
	add_child(wisps)
	wisps.run(from + Vector3.UP * 0.5, to, Settings.amount(clampi(2 + xp / 10, 3, 14)))
	wisps.arrived.connect(func() -> void: _vfx.flare(to.global_position + Vector3.UP * 1.1, 0.7, 0.16, XpWisps.GOLD, 1.1))


## The strand behind gold, an orb or an item on its way to the hero.
func pickup_trail(of: Node3D, color: Color, width: float, head: float) -> void:
	if not Settings.shows_effects:
		return
	var trail: PickupTrail = PickupTrail.new()
	add_child(trail)
	trail.follow(of, color, width, head)


func gold_taken(who: Node3D) -> void:
	if Settings.shows_effects:
		_vfx.flare(who.global_position + Vector3.UP * 1.1, 0.6, 0.14, Vfx.GOLD, 1.0)


func orb_taken(who: Node3D) -> void:
	_absorb(who, HEAL_LIGHT, 2, 0.5)
	if Settings.shows_effects:
		_vfx.ring(ground(who.global_position), 0.9, HEAL_LIGHT, 0.4, 0.8)


## The better the item, the more light enters the hero.
func item_taken(who: Node3D, rarity: int) -> void:
	if not Settings.shows_effects:
		return
	var color: Color = LootSignal.tone(rarity)
	var chest: Vector3 = who.global_position + Vector3.UP * 1.1
	_absorb(who, color, 2 + rarity, 0.45 + 0.08 * rarity)
	_vfx.flare(chest, 1.1 + 0.35 * rarity, 0.2 + 0.03 * rarity, color, 1.6)
	coin_burst(chest, Rarity.COLORS[rarity], 8 + 6 * rarity)
	if rarity >= Rarity.UNCOMMON:
		_vfx.ring(ground(who.global_position), 1.0 + 0.4 * rarity, color, 0.45, 1.2)
	if rarity >= Rarity.RARE:
		lamp(chest, color, 1.6, 4.0, 0.5)
	if rarity == Rarity.EPIC:
		_vfx.circle(ground(who.global_position), 1.7, color, 1.3)


func _absorb(who: Node3D, color: Color, amount: int, seconds: float) -> void:
	if not Settings.shows_effects:
		return
	var swirl: AbsorbSwirl = AbsorbSwirl.new()
	add_child(swirl)
	swirl.run(who, color, Settings.amount(amount), seconds)


func level_up(player: Node3D) -> void:
	play(&"level_up")
	_vfx.circle(player.global_position, 1.8, Vfx.GOLD, 1.2)
	_burst(player.global_position + Vector3.UP * 0.3, Vector3.UP, 60, Color(1.0, 0.86, 0.35), 8.0, 50.0)
	_number(player.global_position + Vector3.UP * 2.6, tr(&"LEVEL_UP"), Color(1.0, 0.86, 0.35), 84)


func _fill(mark: MeshInstance3D, material: ShaderMaterial, ticks: int) -> void:
	var tween: Tween = mark.create_tween()
	tween.tween_method(_set_progress.bind(material), 0.0, 1.0, ticks / 60.0)
	tween.tween_interval(0.12)
	tween.tween_callback(mark.hide)


func _set_progress(value: float, material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"progress", value)


func _number(where: Vector3, text: String, color: Color, size: int, edge: Color = Color(0.05, 0.035, 0.03)) -> void:
	var label: Label3D = Label3D.new()
	label.font = NUMBERS
	label.outline_modulate = edge
	label.text = text
	label.modulate = color
	label.font_size = size
	label.outline_size = 16
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = true
	label.pixel_size = 0.0009
	add_child(label)
	label.global_position = where + Vector3(randf_range(-0.35, 0.35), randf_range(0.0, 0.3), 0.0)
	label.scale = Vector3.ONE * 1.5
	var tween: Tween = label.create_tween()
	tween.tween_property(label, "scale", Vector3.ONE, 0.1)
	tween.parallel().tween_property(label, "position:y", label.position.y + 0.9, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.25).set_delay(0.45)
	tween.parallel().tween_property(label, "outline_modulate:a", 0.0, 0.25).set_delay(0.45)
	tween.tween_callback(label.queue_free)


func _burst(where: Vector3, direction: Vector3, amount: int, color: Color, speed: float, spread: float) -> void:
	var particles: CPUParticles3D = CPUParticles3D.new()
	particles.mesh = _spark
	particles.amount = Settings.amount(amount)
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.lifetime = 0.4
	particles.direction = direction + Vector3.UP * 0.4
	particles.spread = spread
	particles.initial_velocity_min = speed * 0.4
	particles.initial_velocity_max = speed
	particles.gravity = Vector3.DOWN * 14.0
	particles.particle_flag_align_y = true
	particles.scale_amount_min = 0.5
	particles.scale_amount_max = 1.2
	particles.color = color
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.position = where
	add_child(particles)
	particles.emitting = true
	particles.finished.connect(particles.queue_free)
