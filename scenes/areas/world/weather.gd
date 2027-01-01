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
const CHANGE_SECONDS: float = 36.0
## When each part moves inside a change: sky, mist, rain, wind. The sky closes before the first drop, and the rain stops before the sky opens.
const WORSE: Array[Vector2] = [Vector2(0.0, 0.75), Vector2(0.0, 0.9), Vector2(0.35, 1.0), Vector2(0.1, 0.8)]
const BETTER: Array[Vector2] = [Vector2(0.3, 1.0), Vector2(0.2, 1.0), Vector2(0.0, 0.65), Vector2(0.1, 0.9)]
const SOAK_SECONDS: float = 22.0
const DRY_SECONDS: float = 70.0
## The puddles fill after the ground is wet, and stay when it is dry again.
const FILL_SECONDS: float = 45.0
const DRAIN_SECONDS: float = 170.0
## Metres of each second that the strongest wind adds to the clouds.
const SAIL_SPEED: float = 9.0
## The sky is drawn again only when it changed this much.
const SKY_STEP: float = 0.02
## Metres of each second that a storm adds to the gusts over the grass.
const RUN_SPEED: float = 7.0
const DROPS: Array[int] = [1400, 3000, 6000, 8000]
const SPLASHES: Array[int] = [0, 300, 900, 1400]
## For each level of the graphics: the mist of the ground in volume (the first level has only its far sheets), the shafts of light, and the small shapes of the clouds.
const HAS_LOW_MIST: Array[bool] = [false, true, true, true]
const HAS_SHAFTS: Array[bool] = [false, false, true, true]
const CLOUD_DETAIL: Array[int] = [0, 1, 2, 2]
## From how far the sheets are seen: nearer where there is no mist in volume.
const SHEETS_FROM: Array[float] = [22.0, 45.0, 55.0, 55.0]
const MOST_SHEETS: int = 70
const SHADERS: String = "res://scenes/areas/shaders/"
## In the woods the shadow of a cloud falls over the shadow of the trees: it keeps more light than in the field.
const CLOUD_SHADE: float = 0.20
const SOUNDS: String = "res://assets/audio/weather/"
const BOLT_AWAY: Vector2 = Vector2(210.0, 330.0)
const SOUND_SPEED: float = 160.0
## Against the way of the clouds: field_cloud adds it to the place that it reads.
const SAIL_WAY: Vector2 = Vector2(0.92, 0.39)

## The first way out is always in the approved light. The next ones find the weather that the last one left.
static var _left: Kind = Kind.CLEAR

var kind: Kind = Kind.CLEAR
## Sky, mist, rain and wind as they are now.
var now: Vector4 = Vector4.ZERO
var wet: float = 0.0
## The water in the hollows of the ground.
var pool: float = 0.0
## The rain of this moment: it swells and thins around what the kind asks.
var fall: float = 0.0
## What the plants, the cloths and the leaves feel. 0: the breeze of the clear days; below it the calm of the mist, 1 a storm. It never stands still.
var wind: float = 0.0
var flash: float = 0.0
var is_held: bool = false
## How much mist lies between the mountains. The world tells its ranges.
var bank: float = 0.0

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
var _next_glimmer: float = 8.0
var _far_flash: float = 0.0
var _glimmering: Tween
var _far_thunder: AudioStreamPlayer
var _clock: float = 0.0
var _sail: Vector2 = Vector2.ZERO
## The way that the gusts made over their own, in metres.
var _run: float = 0.0
var _clouds: ShaderMaterial
var _low_mist: FogVolume
var _low: ShaderMaterial
var _sheets: MultiMeshInstance3D
var _sheet_paint: ShaderMaterial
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
	_far_thunder = _voice(null)
	_clouds = _roof()
	_lay_mist(world)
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
	pool = wet
	_pour()
	_tell()
	# the next picture paints the air too
	_told.x = -1.0


func turn_to(next: Kind) -> void:
	kind = next
	_left = next
	_from = now
	_way = 0.0
	_rest = _chance.randf_range(LASTS[next].x, LASTS[next].y)


func _exit_tree() -> void:
	# the field of the title uses the same materials
	for word: StringName in [&"field_cover", &"field_wind", &"field_wet", &"field_rain", &"field_shade", &"field_pool", &"field_run"]:
		RenderingServer.global_shader_parameter_set(word, 0.0)
	RenderingServer.global_shader_parameter_set(&"field_sail", Vector2.ZERO)


## True when the air has to be painted again.
func go_on(delta: float) -> bool:
	if _way < 1.0:
		_way = minf(_way + delta / CHANGE_SECONDS, 1.0)
		now = _between(_from, LOOKS[kind], _way)
	elif not is_held:
		_rest -= delta
		if _rest <= 0.0:
			turn_to(NEXT[kind][_chance.randi() % NEXT[kind].size()])
	wet = move_toward(wet, 1.0 if now.z > 0.12 else 0.0, delta / (SOAK_SECONDS if now.z > 0.12 else DRY_SECONDS))
	pool = move_toward(pool, wet if now.z > 0.12 else 0.0, delta / (FILL_SECONDS if now.z > 0.12 else DRAIN_SECONDS))
	_clock += delta
	_sail += SAIL_WAY * now.w * SAIL_SPEED * delta
	_run += wind * RUN_SPEED * delta
	_pour()
	var eye: Camera3D = get_viewport().get_camera_3d()
	if eye != null:
		_rain.global_position = eye.global_position
		_splash.global_position = eye.global_position
	if now.w > 0.85:
		_next_bolt -= delta
		if _next_bolt <= 0.0:
			_next_bolt = _chance.randf_range(7.0, 19.0)
			strike()
	if now.x > 0.7 and now.z > 0.35:
		_next_glimmer -= delta
		if _next_glimmer <= 0.0:
			_next_glimmer = _chance.randf_range(6.0, 15.0) * lerpf(2.2, 1.0, now.w)
			glimmer()
	return _tell()


## Each part of the weather in its own time.
static func _between(from: Vector4, to: Vector4, way: float) -> Vector4:
	var times: Array[Vector2] = WORSE if to.z > from.z or (to.z == from.z and to.x > from.x) else BETTER
	var mixed: Vector4
	for i: int in 4:
		mixed[i] = lerpf(from[i], to[i], smoothstep(times[i].x, times[i].y, way))
	return mixed


## What changes in every picture while it rains, and does not touch the light of the place.
func _pour() -> void:
	var swell: float = 0.80 + 0.16 * sin(_clock * 0.23) + 0.12 * sin(_clock * 0.61 + 1.7) + 0.07 * sin(_clock * 1.37)
	fall = clampf(now.z * swell, 0.0, 1.0)
	var breath: float = 0.55 * sin(_clock * 0.13) + 0.30 * sin(_clock * 0.31 + 2.0) + 0.15 * sin(_clock * 0.83 + 4.0)
	wind = clampf(now.w * 0.95 + now.z * (1.0 - now.w) * 0.2 - now.y * (1.0 - now.w) * (1.0 - now.z) * 0.38 + breath * lerpf(0.16, 0.26, now.w), -0.55, 1.2)
	RenderingServer.global_shader_parameter_set(&"field_wind", wind)
	RenderingServer.global_shader_parameter_set(&"field_run", _run)
	RenderingServer.global_shader_parameter_set(&"field_rain", fall)
	RenderingServer.global_shader_parameter_set(&"field_pool", pool)
	RenderingServer.global_shader_parameter_set(&"field_sail", _sail)
	(_rain.multimesh.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter(&"rain", fall)
	(_splash.multimesh.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter(&"rain", fall)
	if now.z > 0.0 and _rain_sound.playing:
		_rain_sound.volume_db = -9.0 + linear_to_db(maxf(fall, 0.001))


func _tell() -> bool:
	if now == _told and wet == _told_wet and flash == _told_flash:
		return false
	if now != _told:
		RenderingServer.global_shader_parameter_set(&"field_cover", now.x)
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
	air.fog_light_energy = lerpf(0.98, 0.66, cover * cover) + mist * (1.0 - now.z) * 0.22
	air.volumetric_fog_albedo = Color(1.0, 0.95, 0.86).lerp(Color(0.86, 0.90, 0.92), cover)
	air.fog_sun_scatter *= 1.0 - cover
	air.fog_sky_affect = lerpf(air.fog_sky_affect, 0.92, mist * 0.75)
	air.volumetric_fog_density += mist * 0.0085
	# with no sun to light it, the mist shines with the light of the whole sky
	air.volumetric_fog_ambient_inject = cover * 0.28 + mist * 0.18
	air.background_energy_multiplier = lerpf(air.background_energy_multiplier, 0.92, cover) + flash * 0.9
	air.ambient_light_energy = lerpf(air.ambient_light_energy, 3.0, cover) + flash * 0.9
	air.ambient_light_color = OpenWorld.SHADE.lerp(Color(0.44, 0.47, 0.49), cover)
	air.adjustment_saturation = lerpf(air.adjustment_saturation, 0.80, cover)
	sun.light_energy = sun.light_energy * lerpf(1.0, 0.20, cover) + flash * 1.3
	# behind closed clouds the sun is no lamp in the mist, nor a white mark on the water
	sun.light_volumetric_fog_energy = lerpf(1.0, 0.45, cover)
	sun.light_specular = lerpf(1.0, 0.2, cover)
	# with no sun in the sky there are no hard shadows
	sun.shadow_opacity = clampf(1.0 - cover * 0.75 + flash * 0.5, 0.0, 1.0)
	sun.light_color = sun.light_color.lerp(Color(0.74, 0.82, 0.92), cover)
	air.volumetric_fog_density *= Settings.mist
	_paint_mist(air, sun)


## The mist on the ground, the one between the mountains and the clouds take their light from the air of the moment.
func _paint_mist(air: Environment, sun: DirectionalLight3D) -> void:
	# the wet ground breathes when the rain ends
	var breath: float = clampf(wet * (1.0 - now.z * 1.6), 0.0, 1.0)
	bank = clampf(0.22 + now.y * 0.75 + breath * 0.45, 0.0, 1.0)
	var low: float = (0.055 + now.y * 0.12 + breath * 0.15) * (1.0 - now.w * 0.5) * Settings.mist
	_low.set_shader_parameter(&"low", low)
	_low.set_shader_parameter(&"shafts", 0.0075 * (1.0 - smoothstep(0.2, 0.8, now.x)) * Settings.mist if HAS_SHAFTS[Settings.graphics_quality] else 0.0)
	_low.set_shader_parameter(&"to_sun", sun.global_basis.z)
	var light: Color = air.ambient_light_color.srgb_to_linear() * air.ambient_light_energy * 0.30 + sun.light_color.srgb_to_linear() * sun.light_energy * 0.055
	_sheet_paint.set_shader_parameter(&"color", Vector3(light.r, light.g, light.b))
	_sheet_paint.set_shader_parameter(&"thick", clampf(bank * 0.8, 0.0, 0.62) * Settings.mist)
	_clouds.set_shader_parameter(&"cover", now.x)
	_clouds.set_shader_parameter(&"mist", now.y)
	_clouds.set_shader_parameter(&"power", air.background_energy_multiplier - flash * 0.9)
	_clouds.set_shader_parameter(&"flash", flash)
	_clouds.set_shader_parameter(&"to_sun", sun.global_basis.z)
	var warm: Color = sun.light_color.srgb_to_linear()
	_clouds.set_shader_parameter(&"sun_light", Vector3(warm.r, warm.g, warm.b))


## The air low in the sky, and whether the Fracture of the Crown is behind the clouds.
func veil(haze: Vector3, is_cracked: bool) -> void:
	_clouds.set_shader_parameter(&"haze", haze)
	_clouds.set_shader_parameter(&"cracked", 1.0 if is_cracked else 0.0)


## Light inside the clouds far away, behind the mountains, with a thin bolt and a low thunder that comes late. The valley stays as it is.
func glimmer() -> void:
	var eye: Camera3D = get_viewport().get_camera_3d()
	if eye == null:
		return
	var ahead: Vector3 = -eye.global_basis.z
	var yaw: float = atan2(ahead.x, ahead.z) + _chance.randf_range(-0.9, 0.9)
	_clouds.set_shader_parameter(&"far_at", Vector3(sin(yaw), 0.0, cos(yaw)))
	_clouds.set_shader_parameter(&"far_seed", _chance.randf_range(0.0, 90.0))
	if _glimmering != null:
		_glimmering.kill()
	_glimmering = create_tween()
	_glimmering.tween_method(_glow, _far_flash, 0.8, 0.06)
	_glimmering.tween_method(_glow, 0.8, 0.2, 0.09)
	_glimmering.tween_method(_glow, 0.2, 1.0, 0.05)
	_glimmering.tween_method(_glow, 1.0, 0.0, 0.6)
	_glimmering.tween_interval(_chance.randf_range(3.0, 6.0))
	_glimmering.tween_callback(_grumble)


func _glow(power: float) -> void:
	_far_flash = power
	_clouds.set_shader_parameter(&"far_flash", power)


func _grumble() -> void:
	_far_thunder.stream = load(SOUNDS + "thunder_%d.wav" % _chance.randi_range(1, 3))
	_far_thunder.volume_db = _chance.randf_range(-20.0, -15.0)
	_far_thunder.pitch_scale = _chance.randf_range(0.55, 0.70)
	_far_thunder.play()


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
	_low_mist.visible = HAS_LOW_MIST[level] and Settings.mist > 0.0
	_sheets.visible = Settings.mist > 0.0
	_sheet_paint.set_shader_parameter(&"nearest", SHEETS_FROM[level])
	_clouds.set_shader_parameter(&"detail", CLOUD_DETAIL[level])


## One sheet over the whole picture, behind everything that is solid and before the rain and the mist.
func _roof() -> ShaderMaterial:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = load(SHADERS + "world_clouds.gdshader")
	paint.render_priority = -100
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = Vector2.ONE
	sheet.material = paint
	var node: MeshInstance3D = MeshInstance3D.new()
	node.name = "Clouds"
	node.mesh = sheet
	node.custom_aabb = AABB(Vector3.ONE * -10000.0, Vector3.ONE * 20000.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return paint


## Mist in volume around the camera, and sheets of it far away in the lowest places of the valley.
func _lay_mist(world: Field) -> void:
	_low = ShaderMaterial.new()
	_low.shader = load(SHADERS + "world_low_mist.gdshader")
	_low.set_shader_parameter(&"life_map", load(world.maps + "life.res"))
	_low_mist = FogVolume.new()
	_low_mist.name = "LowMist"
	_low_mist.shape = RenderingServer.FOG_VOLUME_SHAPE_WORLD
	_low_mist.material = _low
	_sheet_paint = ShaderMaterial.new()
	_sheet_paint.shader = load(SHADERS + "world_mist_sheet.gdshader")
	_sheet_paint.render_priority = -50
	for paint: ShaderMaterial in [_low, _sheet_paint, _clouds]:
		paint.set_shader_parameter(&"height_map", load(world.maps + "height.res"))
		paint.set_shader_parameter(&"map_middle", world.land.get_center())
		paint.set_shader_parameter(&"map_size", world.land.size)
		paint.set_shader_parameter(&"field_at", Field.AWAY)
	add_child(_low_mist)
	var places: Array[Transform3D] = []
	for z: int in range(560, 1010, 26):
		for x: int in range(-236, 240, 26):
			var here: float = world.height(x, z)
			var around: float = 0.0
			for side: Vector2 in [Vector2(30, 0), Vector2(-30, 0), Vector2(0, 30), Vector2(0, -30)] as Array[Vector2]:
				around += world.height(x + side.x, z + side.y) * 0.25
			if around - here > 0.9 and places.size() < MOST_SHEETS:
				var tall: float = clampf(5.0 + (around - here) * 1.6, 6.0, 15.0)
				places.append(Transform3D(Basis.from_scale(Vector3(tall * 4.6, tall, 1.0)), Vector3(x, here + tall * 0.34, z)))
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = Vector2.ONE
	sheet.material = _sheet_paint
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = sheet
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
	_sheets = MultiMeshInstance3D.new()
	_sheets.name = "MistSheets"
	_sheets.multimesh = many
	_sheets.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sheets)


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
