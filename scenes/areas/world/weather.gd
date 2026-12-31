class_name Weather
extends Node3D
## The weather of the open world: clear, mist, rain and storm, one flowing into the other. Only what is seen and heard: no fight knows it.
## With everything at 0 the valley is exactly as it was approved. The world asks tint() for the air of each picture.
## "--tempo=limpo", "nevoa", "chuva" or "tempestade" holds one of them.

enum Kind { CLEAR, MIST, RAIN, STORM }

const NAMES: Array[String] = ["limpo", "nevoa", "chuva", "tempestade"]
## Of each kind: how closed the sky is, how thick the mist, how much it rains and how strong the wind.
const LOOKS: Array[Vector4] = [Vector4(0.0, 0.0, 0.0, 0.0), Vector4(0.55, 1.0, 0.0, 0.0), Vector4(0.85, 0.42, 0.55, 0.40), Vector4(1.0, 0.55, 1.0, 1.0)]
## What may come after each kind.
const NEXT: Array[Array] = [[Kind.MIST, Kind.RAIN], [Kind.CLEAR, Kind.RAIN], [Kind.CLEAR, Kind.STORM, Kind.MIST], [Kind.RAIN]]
const LASTS: Array[Vector2] = [Vector2(150.0, 240.0), Vector2(80.0, 130.0), Vector2(80.0, 140.0), Vector2(60.0, 100.0)]
const CHANGE_SECONDS: float = 28.0
const SOAK_SECONDS: float = 22.0
const DRY_SECONDS: float = 70.0
## The sky is drawn again only when it changed this much.
const SKY_STEP: float = 0.02
const DROPS: Array[int] = [1400, 3000, 6000, 8000]
const SPLASHES: Array[int] = [0, 300, 800, 1100]
const SHADERS: String = "res://scenes/areas/shaders/"
## In the woods the shadow of a cloud falls over the shadow of the trees: it keeps more light than in the field.
const CLOUD_SHADE: float = 0.20
const SOUNDS: String = "res://assets/audio/weather/"
const BOLT_AWAY: Vector2 = Vector2(210.0, 330.0)
const SOUND_SPEED: float = 160.0

## The first way out is always in the approved light. The next ones find the weather that the last one left.
static var _left: Kind = Kind.CLEAR

var kind: Kind = Kind.CLEAR
## Sky, mist, rain and wind as they are now.
var now: Vector4 = Vector4.ZERO
var wet: float = 0.0
var flash: float = 0.0
var is_held: bool = false

var _from: Vector4 = Vector4.ZERO
var _way: float = 1.0
var _rest: float = 0.0
var _told: Vector4 = Vector4(-1.0, 0.0, 0.0, 0.0)
var _told_wet: float = -1.0
var _told_flash: float = -1.0
var _sky: ShaderMaterial
var _sky_cover: float = -1.0
var _rain: MultiMeshInstance3D
var _splash: MultiMeshInstance3D
var _bolt: MeshInstance3D
var _bolt_paint: ShaderMaterial = ShaderMaterial.new()
var _rain_sound: AudioStreamPlayer
var _wind_sound: AudioStreamPlayer
var _thunder: AudioStreamPlayer
var _next_bolt: float = 5.0
var _flashing: Tween
var _chance: RandomNumberGenerator = RandomNumberGenerator.new()


## sky: the material of the sky of this world alone, never the one that the title uses.
func begin(world: Field, sky: ShaderMaterial) -> void:
	name = "Weather"
	RenderingServer.global_shader_parameter_set(&"field_shade", CLOUD_SHADE)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_sky = sky
	_chance.randomize()
	_rain = _many("world_rain.gdshader", DROPS[-1], world)
	_splash = _many("world_splash.gdshader", SPLASHES[-1], world)
	_bolt = MeshInstance3D.new()
	_bolt_paint.shader = load(SHADERS + "world_bolt.gdshader")
	_bolt_paint.set_shader_parameter(&"power", 0.0)
	_bolt.material_override = _bolt_paint
	_bolt.mesh = _bolt_mesh()
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bolt)
	_rain_sound = _voice(Sounds.looped([load(SOUNDS + "rain_loop.wav"), 0.0, 0.0]))
	_wind_sound = _voice(Sounds.looped([load(SOUNDS + "wind_loop.wav"), 0.0, 0.0]))
	_thunder = _voice(null)
	Settings.graphics_changed.connect(_thin_out)
	_thin_out()
	var first: Kind = _left
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("--tempo=") and word.get_slice("=", 1) in NAMES:
			first = NAMES.find(word.get_slice("=", 1)) as Kind
			is_held = true
	be(first)


## At once, for who arrives behind the curtain.
func be(next: Kind) -> void:
	turn_to(next)
	_way = 1.0
	now = LOOKS[next]
	wet = 1.0 if now.z > 0.0 else 0.0
	_tell()


func turn_to(next: Kind) -> void:
	kind = next
	_left = next
	_from = now
	_way = 0.0
	_rest = _chance.randf_range(LASTS[next].x, LASTS[next].y)


func _exit_tree() -> void:
	# the field of the title uses the same materials
	for word: StringName in [&"field_cover", &"field_wind", &"field_wet", &"field_rain", &"field_shade"]:
		RenderingServer.global_shader_parameter_set(word, 0.0)


## True when the air has to be painted again.
func go_on(delta: float) -> bool:
	if _way < 1.0:
		_way = minf(_way + delta / CHANGE_SECONDS, 1.0)
		now = _from.lerp(LOOKS[kind], smoothstep(0.0, 1.0, _way))
	elif not is_held:
		_rest -= delta
		if _rest <= 0.0:
			turn_to(NEXT[kind][_chance.randi() % NEXT[kind].size()])
	wet = move_toward(wet, 1.0 if now.z > 0.12 else 0.0, delta / (SOAK_SECONDS if now.z > 0.12 else DRY_SECONDS))
	var eye: Camera3D = get_viewport().get_camera_3d()
	if eye != null:
		_rain.global_position = eye.global_position
		_splash.global_position = eye.global_position
	if now.w > 0.85:
		_next_bolt -= delta
		if _next_bolt <= 0.0:
			_next_bolt = _chance.randf_range(7.0, 19.0)
			strike()
	return _tell()


func _tell() -> bool:
	if now == _told and wet == _told_wet and flash == _told_flash:
		return false
	if now != _told:
		RenderingServer.global_shader_parameter_set(&"field_cover", now.x)
		RenderingServer.global_shader_parameter_set(&"field_wind", now.w)
		RenderingServer.global_shader_parameter_set(&"field_rain", now.z)
		(_rain.multimesh.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter(&"rain", now.z)
		(_splash.multimesh.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter(&"rain", now.z)
		_thin_out()
		_sound(_rain_sound, now.z, -9.0)
		_sound(_wind_sound, now.w, -10.0)
		if absf(now.x - _sky_cover) >= SKY_STEP or _way >= 1.0:
			_sky_cover = now.x
			_sky.set_shader_parameter(&"cover", now.x)
	if wet != _told_wet:
		RenderingServer.global_shader_parameter_set(&"field_wet", wet)
	_told = now
	_told_wet = wet
	_told_flash = flash
	return true


## Over the air that the place already has.
func tint(air: Environment, sun: DirectionalLight3D) -> void:
	var cover: float = now.x
	var mist: float = now.y
	air.fog_density += mist * 0.0115
	air.fog_light_color = air.fog_light_color.lerp(Color(0.40, 0.44, 0.47), cover * 0.92)
	air.fog_light_energy = lerpf(0.98, 0.66, cover * cover)
	air.fog_sun_scatter *= 1.0 - cover
	air.fog_sky_affect = lerpf(air.fog_sky_affect, 0.92, mist * 0.75)
	air.volumetric_fog_density += mist * 0.010
	air.background_energy_multiplier = lerpf(air.background_energy_multiplier, 0.92, cover) + flash * 0.9
	air.ambient_light_energy = lerpf(air.ambient_light_energy, 3.0, cover) + flash * 0.9
	air.ambient_light_color = OpenWorld.SHADE.lerp(Color(0.44, 0.47, 0.49), cover)
	air.adjustment_saturation = lerpf(air.adjustment_saturation, 0.80, cover)
	sun.light_energy = sun.light_energy * lerpf(1.0, 0.20, cover) + flash * 1.3
	# with no sun in the sky there are no hard shadows
	sun.shadow_opacity = clampf(1.0 - cover * 0.75 + flash * 0.5, 0.0, 1.0)
	sun.light_color = sun.light_color.lerp(Color(0.74, 0.82, 0.92), cover)


## A bolt far away in front of the camera, two or three pulses of light, and the thunder when the sound arrives.
func strike() -> void:
	var eye: Camera3D = get_viewport().get_camera_3d()
	if eye == null:
		return
	var away: float = _chance.randf_range(BOLT_AWAY.x, BOLT_AWAY.y)
	var ahead: Vector3 = -eye.global_basis.z
	var yaw: float = atan2(ahead.x, ahead.z) + _chance.randf_range(-0.55, 0.55)
	_bolt.mesh = _bolt_mesh()
	_bolt.global_position = Vector3(eye.global_position.x, eye.global_position.y - 20.0, eye.global_position.z) + Vector3(sin(yaw), 0.0, cos(yaw)) * away
	_bolt.global_rotation = Vector3(0.0, yaw + PI, 0.0)
	if _flashing != null:
		_flashing.kill()
	_flashing = create_tween()
	_flashing.tween_method(_shine, flash, 1.0, 0.05)
	_flashing.tween_method(_shine, 1.0, 0.25, 0.07)
	_flashing.tween_method(_shine, 0.25, 0.75, 0.05)
	_flashing.tween_method(_shine, 0.75, 0.0, 0.42)
	_flashing.tween_interval(maxf(away / SOUND_SPEED - 0.6, 0.0))
	_flashing.tween_callback(_roar.bind(remap(away, BOLT_AWAY.x, BOLT_AWAY.y, -3.0, -9.0)))


func _shine(power: float) -> void:
	flash = power
	_bolt_paint.set_shader_parameter(&"power", power)


func _roar(volume: float) -> void:
	_thunder.stream = load(SOUNDS + "thunder_%d.wav" % _chance.randi_range(1, 3))
	_thunder.volume_db = volume
	_thunder.pitch_scale = _chance.randf_range(0.90, 1.08)
	_thunder.play()


func _sound(voice: AudioStreamPlayer, share: float, full_db: float) -> void:
	voice.volume_db = full_db + linear_to_db(maxf(share, 0.001))
	if share > 0.01 and not voice.playing:
		voice.play(_chance.randf() * voice.stream.get_length())
	elif share <= 0.01 and voice.playing:
		voice.stop()


func _voice(stream: AudioStream) -> AudioStreamPlayer:
	var voice: AudioStreamPlayer = AudioStreamPlayer.new()
	voice.bus = &"Ambience"
	voice.stream = stream
	add_child(voice)
	return voice


## With no rain one drop is still drawn, folded: the card already knows its shader when the rain comes, and the picture does not stop.
func _thin_out() -> void:
	var level: int = Settings.graphics_quality
	_rain.multimesh.visible_instance_count = DROPS[level] if now.z > 0.0 else 1
	_splash.multimesh.visible_instance_count = maxi(SPLASHES[level], 1) if now.z > 0.0 else 1


func _many(shader: String, count: int, world: Field) -> MultiMeshInstance3D:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = load(SHADERS + shader)
	paint.set_shader_parameter(&"height_map", load(world.maps + "height.res"))
	paint.set_shader_parameter(&"map_middle", world.land.get_center())
	paint.set_shader_parameter(&"map_size", world.land.size)
	paint.set_shader_parameter(&"field_at", Field.AWAY)
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = Vector2.ONE
	sheet.material = paint
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = sheet
	many.instance_count = count
	for i: int in count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = many
	node.custom_aabb = AABB(Vector3.ONE * -30.0, Vector3.ONE * 60.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


## A crooked ribbon from the clouds to the ground, with two branches.
func _bolt_mesh() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk: PackedVector3Array = _ribbon(tool, Vector3(_chance.randf_range(-20.0, 20.0), 150.0, 0.0), Vector3.ZERO, 16, 1.0)
	for i: int in 2:
		var root: Vector3 = trunk[_chance.randi_range(3, 9)]
		_ribbon(tool, root, root + Vector3(_chance.randf_range(18.0, 40.0) * (1.0 if i == 0 else -1.0), _chance.randf_range(-55.0, -30.0), 0.0), 7, 0.45)
	return tool.commit()


func _ribbon(tool: SurfaceTool, from: Vector3, to: Vector3, joints: int, wide: float) -> PackedVector3Array:
	var line: PackedVector3Array = []
	for i: int in joints + 1:
		var bend: float = 0.0 if i == 0 or i == joints else 1.0
		line.append(from.lerp(to, float(i) / joints) + Vector3(_chance.randf_range(-5.0, 5.0), _chance.randf_range(-2.0, 2.0), 0.0) * bend)
	for i: int in joints:
		var side: Vector3 = Vector3.RIGHT * wide * lerpf(0.85, 0.30, float(i) / joints)
		for corner: Vector3 in [line[i] - side, line[i] + side, line[i + 1] + side, line[i] - side, line[i + 1] + side, line[i + 1] - side]:
			tool.add_vertex(corner)
	return line
