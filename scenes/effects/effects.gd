class_name Effects
extends Node3D
## Impact feedback: sounds, damage numbers, slashes, sparks and ground warnings.

signal shook(strength: float)

const SLASH_SHADER: Shader = preload("res://scenes/effects/slash.gdshader")
const WARNING_SHADER: Shader = preload("res://scenes/effects/warning.gdshader")
const VOICES: int = 16
const SOUNDS: Dictionary[StringName, AudioStream] = {
	&"swing": preload("res://assets/audio/swing.wav"),
	&"swing_heavy": preload("res://assets/audio/swing_heavy.wav"),
	&"hit": preload("res://assets/audio/hit.wav"),
	&"hit_heavy": preload("res://assets/audio/hit_heavy.wav"),
	&"enemy_swing": preload("res://assets/audio/enemy_swing.wav"),
	&"enemy_death": preload("res://assets/audio/enemy_death.wav"),
	&"player_hurt": preload("res://assets/audio/player_hurt.wav"),
	&"dodge": preload("res://assets/audio/dodge.wav"),
	&"lock_on": preload("res://assets/audio/lock_on.wav"),
	&"lock_off": preload("res://assets/audio/lock_off.wav"),
	&"potion": preload("res://assets/audio/potion.wav"),
	&"coin": preload("res://assets/audio/coin.wav"),
	&"level_up": preload("res://assets/audio/level_up.wav"),
	&"equip": preload("res://assets/audio/equip.wav"),
	&"wave": preload("res://assets/audio/wave.wav"),
	&"drop_common": preload("res://assets/audio/drop_common.wav"),
	&"drop_rare": preload("res://assets/audio/drop_rare.wav"),
	&"drop_epic": preload("res://assets/audio/drop_epic.wav"),
	&"drop_legendary": preload("res://assets/audio/drop_legendary.wav"),
}

var _voices: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _last_played: Dictionary[StringName, int] = {}
var _spark: BoxMesh = BoxMesh.new()
var _puff: QuadMesh = QuadMesh.new()
var _puff_growth: Curve = Curve.new()
var _puff_fade: Gradient = Gradient.new()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i: int in VOICES:
		var voice: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	_make_puff()
	_spark.size = Vector3(0.028, 0.028, 0.20)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	_spark.material = material


func play(sound: StringName) -> void:
	# The same sound twice in 30 ms only gets louder, not better.
	var now: int = Time.get_ticks_msec()
	if now - _last_played.get(sound, -1000) < 30:
		return
	_last_played[sound] = now
	var voice: AudioStreamPlayer = _voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	voice.stream = SOUNDS[sound]
	voice.pitch_scale = 1.0 if String(sound).begins_with("drop_") else randf_range(0.92, 1.08)
	voice.play()


func damage_number(where: Vector3, amount: int, critical: bool) -> void:
	_number(where, str(amount) + ("!" if critical else ""), Color(1.0, 0.88, 0.3) if critical else Color.WHITE,
			84 if critical else 56)


func heal_number(where: Vector3, amount: int) -> void:
	_number(where, "+%d" % amount, Color(0.45, 1.0, 0.5), 60)


func slash(where: Vector3, direction: Vector3, radius: float, arc_deg: float, left_to_right: bool) -> void:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SLASH_SHADER
	var arc: MeshInstance3D = _arc(radius, arc_deg, material)
	add_child(arc)
	arc.global_position = where + Vector3.UP * 0.95
	arc.rotation.y = ViewMath.facing_yaw(direction)
	if left_to_right:
		arc.scale.x = -1.0
	var tween: Tween = arc.create_tween()
	tween.tween_method(_set_progress.bind(material), 0.1, 1.0, 0.24)
	tween.tween_callback(arc.queue_free)


## Follows the enemy. The caller frees it if the attack is interrupted.
func ground_warning(enemy: Enemy, radius: float, arc_deg: float, ticks: int) -> Node3D:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = WARNING_SHADER
	var arc: MeshInstance3D = _arc(radius, arc_deg, material)
	enemy.visual.add_child(arc)
	arc.position.y = 0.05
	_fill(arc, material, ticks)
	return arc


## A circle that stays where it was put.
func spot_warning(where: Vector3, radius: float, ticks: int) -> Node3D:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = WARNING_SHADER
	var circle: MeshInstance3D = _arc(radius, 360.0, material)
	circle.position = Vector3(where.x, 0.06, where.z)
	add_child(circle)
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
	lane.position = Vector3(0.0, 0.05, -length * 0.5)
	enemy.visual.add_child(lane)
	_fill(lane, material, ticks)
	return lane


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
	var fire: CPUParticles3D = CPUParticles3D.new()
	var spark: SphereMesh = SphereMesh.new()
	spark.radius = radius * 0.7
	spark.height = radius * 1.4
	spark.radial_segments = 6
	spark.rings = 3
	spark.material = material
	fire.mesh = spark
	fire.amount = 18
	fire.lifetime = 0.35
	fire.local_coords = false
	fire.spread = 180.0
	fire.gravity = Vector3.UP * 1.5
	fire.initial_velocity_max = 0.5
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	fire.scale_amount_curve = shrink
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ember.add_child(fire)
	return ember


func coal_burst(where: Vector3) -> void:
	_burst(where, Vector3.UP, 22, Color(1.0, 0.45, 0.12), 5.0, 90.0)


## Dust and a shake where something heavy hits the floor.
func quake(where: Vector3, radius: float) -> void:
	play(&"hit_heavy")
	shook.emit(0.12 + radius * 0.06)
	for i: int in 10:
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 10.0)
		_burst(Vector3(where.x, 0.15, where.z) + out * radius * 0.5, out, 7, Color(0.62, 0.58, 0.55), radius * 2.2, 25.0)


## Soft puffs kicked up by the feet and by the shoulder in the roll.
func dust(where: Vector3, direction: Vector3, amount: int) -> void:
	var puffs: CPUParticles3D = CPUParticles3D.new()
	puffs.mesh = _puff
	puffs.amount = amount
	puffs.one_shot = true
	puffs.explosiveness = 0.9
	puffs.lifetime = 0.6
	puffs.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	puffs.emission_sphere_radius = 0.25
	puffs.direction = direction + Vector3.UP * 0.25
	puffs.spread = 40.0
	puffs.gravity = Vector3.UP * 0.4
	puffs.initial_velocity_min = 0.6
	puffs.initial_velocity_max = 2.2
	puffs.damping_min = 2.0
	puffs.damping_max = 3.0
	puffs.angle_max = 360.0
	puffs.scale_amount_min = 0.6
	puffs.scale_amount_max = 1.3
	puffs.scale_amount_curve = _puff_growth
	puffs.color_ramp = _puff_fade
	puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puffs.position = where + Vector3.UP * 0.15
	add_child(puffs)
	puffs.emitting = true
	puffs.finished.connect(puffs.queue_free)


func _make_puff() -> void:
	var soft: GradientTexture2D = GradientTexture2D.new()
	soft.width = 64
	soft.height = 64
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color.WHITE)
	soft.gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = soft
	_puff.size = Vector2(0.7, 0.7)
	_puff.material = material
	_puff_growth.add_point(Vector2(0.0, 0.35))
	_puff_growth.add_point(Vector2(1.0, 1.0))
	_puff_fade.set_color(0, Color(0.20, 0.19, 0.20, 0.42))
	_puff_fade.set_color(1, Color(0.16, 0.16, 0.18, 0.0))


func hit_burst(where: Vector3, direction: Vector3, critical: bool) -> void:
	_burst(where, direction, 26 if critical else 14, Color(1.0, 0.95, 0.75), 7.0, 45.0)


func coin_burst(where: Vector3, color: Color, amount: int) -> void:
	_burst(where, Vector3.UP, amount, color, 5.0, 60.0)


func level_up(player: Node3D) -> void:
	play(&"level_up")
	_burst(player.global_position + Vector3.UP * 0.3, Vector3.UP, 60, Color(1.0, 0.86, 0.35), 8.0, 50.0)
	_number(player.global_position + Vector3.UP * 2.6, tr(&"LEVEL_UP"), Color(1.0, 0.86, 0.35), 84)


func _fill(mark: MeshInstance3D, material: ShaderMaterial, ticks: int) -> void:
	var tween: Tween = mark.create_tween()
	tween.tween_method(_set_progress.bind(material), 0.0, 1.0, ticks / 60.0)
	tween.tween_interval(0.12)
	tween.tween_callback(mark.hide)


func _set_progress(value: float, material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"progress", value)


func _number(where: Vector3, text: String, color: Color, size: int) -> void:
	var label: Label3D = Label3D.new()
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
	particles.amount = amount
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


## Fan on the ground plane, centered on -Z.
func _arc(radius: float, arc_deg: float, material: Material) -> MeshInstance3D:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps: int = maxi(ceili(arc_deg / 8.0), 4)
	var half: float = deg_to_rad(arc_deg) * 0.5
	for i: int in steps:
		var corners: Array[Vector2] = [Vector2(i, 0), Vector2(i, 1), Vector2(i + 1, 1), Vector2(i, 0), Vector2(i + 1, 1), Vector2(i + 1, 0)]
		for corner: Vector2 in corners:
			var around: float = corner.x / steps
			var angle: float = lerpf(-half, half, around)
			tool.set_uv(Vector2(around, corner.y))
			tool.add_vertex(Vector3.FORWARD.rotated(Vector3.UP, angle) * radius * corner.y)
	var arc: MeshInstance3D = MeshInstance3D.new()
	arc.mesh = tool.commit()
	arc.material_override = material
	arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return arc
