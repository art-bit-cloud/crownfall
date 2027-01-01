class_name CrownFracture
extends Node3D
## The Fracture of the Crown: the sky that breaks a little more with each king that falls. It is drawn by field_sky.gdshader, so everything of the
## world stands before it and no walk moves it. Here is which stage is seen, and the event in which the next one opens.
## It reads the kings of the campaign and never writes them. The only word it leaves there is that an event was seen, so that it never comes twice.
## In a match of several players the stage is a number of the world: who has the campaign tells it to the others, and they call hold().
## "-- --mundo --fratura" or "--fratura=3" shows a stage without any king, and opens the panel with F8.

## The sky began to break, and it is whole again in its new shape. For whoever wants to answer to it.
signal broke(stage: int)
signal rested(stage: int)

const LOOK: FractureLook = preload("res://data/fracture/fracture_look.tres")
const MASKS: String = "res://assets/map/fracture/fracture_%d.png"
const BEAT: StringName = &"fracture_beat"
## Seconds of the event, of the 11 that it takes: the wave leaves the heart, and arrives behind.
const WAVE: Vector2 = Vector2(2.0, 8.0)
const WHOLE: float = 11.0
## From the heart to the other side of the sky, and the width of the wave itself.
const ALL_AROUND: float = 198.0
const SHARDS: Array[int] = [110, 240, 420, 640]
const STEPS: float = 14.0
## Files of its own go to assets/audio/fracture with these names, and are played as they are. Until then, sounds of the game stand for them: file, pitch, volume.
const SOUNDS: String = "res://assets/audio/fracture/%s.wav"
const STAND_INS: Dictionary[StringName, Array] = {
	&"tremor": ["res://assets/audio/weather/thunder_2.wav", 0.42, -5.0],
	&"rupture": ["res://assets/audio/weather/thunder_3.wav", 0.60, 1.0],
	&"rupture_glass": ["res://assets/audio/sfx/boss_glass.wav", 0.45, -7.0],
	&"shards": ["res://assets/audio/crow/disc_shard_1.wav", 0.70, -10.0],
}
## When each one is heard.
const CUES: Dictionary[StringName, float] = {&"tremor": 0.2, &"rupture": 2.0, &"rupture_glass": 2.1, &"shards": 5.2}

var look: FractureLook = LOOK
## The kings, and the stage that the sky has.
var stage: int = 0
var drawn: int = 0
var is_on: bool = true
## 0 in the day, 1 in the whole night.
var night: float = 0.0
## The quality that is drawn: the one of the settings, or the one of the panel.
var level: int = -1
## The rain of splinters now, from 0 to 1.
var fall: float = 0.0

var _held: int = -1
## Seconds of the event, below 0 when there is none.
var _event: float = -1.0
var _wait: float = 0.0
var _time: float = 0.0
var _dim: float = 0.0
var _told_dim: float = -1.0
var _told_step: float = -1.0
var _rest: float = 30.0
var _falling: float = -1.0
## The picture of the next stage, asked for and not taken yet.
var _asked_mask: String = ""
var _played: Dictionary[StringName, bool] = {}
var _sky: ShaderMaterial
var _shards: MultiMeshInstance3D
var _shard_paint: ShaderMaterial = ShaderMaterial.new()
var _voices: Dictionary[StringName, AudioStreamPlayer] = {}
var _chance: RandomNumberGenerator = RandomNumberGenerator.new()


## One king, one stage: lesser bosses are not in this list, because Campaign does not take them.
static func stage_of(campaign: Campaign) -> int:
	return clampi(campaign.fallen.size(), 0, Campaign.KINGS)


static func mark(which: int) -> StringName:
	return StringName("fracture_%d" % which)


## The stage given by the arguments, or -1.
static func asked() -> int:
	for word: String in OS.get_cmdline_user_args():
		if word == "--fratura":
			return 1
		if word.begins_with("--fratura="):
			return clampi(int(word.get_slice("=", 1)), 0, Campaign.KINGS)
	return -1


func begin(sky: ShaderMaterial, world: Field) -> void:
	name = "CrownFracture"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_sky = sky
	_make_shards(world)
	for sound: StringName in STAND_INS:
		_voices[sound] = _voice(sound)
	Settings.graphics_changed.connect(paint)
	_held = asked()
	stage = _held if _held >= 0 else stage_of(Session.campaign)
	# who comes out after a king fell inside finds the sky as he left it, and then it breaks
	_show(stage if not _is_new() else stage - 1)
	_wait = look.wait_seconds
	_tell()
	if OS.is_debug_build() and asked() >= 0:
		add_child(FracturePanel.new())


func _exit_tree() -> void:
	_forget()
	RenderingServer.global_shader_parameter_set(BEAT, Vector3(1.0, 0.0, 0.0))
	_hush(0.0)


## Shows this stage whatever the campaign says, with the event or at once. -1 goes back to the campaign.
func hold(asked_stage: int, breaks: bool = false) -> void:
	_held = asked_stage
	stage = _held if _held >= 0 else stage_of(Session.campaign)
	if breaks and stage > 0:
		_show(stage - 1)
		_break()
	else:
		_show(stage)


## The last stage opens again before the eyes.
func replay() -> void:
	if stage > 0:
		_show(stage - 1)
		_break()


func is_breaking() -> bool:
	return _event >= 0.0


## The numbers that do not change by themselves. Each time, the engine draws the light of the sky again: never in each picture.
func paint() -> void:
	var quality: int = level if level >= 0 else Settings.graphics_quality
	var way: float = _way()
	_sky.set_shader_parameter(&"fracture_level", quality if is_on else -1)
	_sky.set_shader_parameter(&"fracture_core", look.core)
	_sky.set_shader_parameter(&"fracture_gold", look.gold)
	_sky.set_shader_parameter(&"fracture_power", look.power * lerpf(1.0, look.night_power, night))
	_sky.set_shader_parameter(&"fracture_wide", look.wide)
	_sky.set_shader_parameter(&"fracture_abyss", look.abyss)
	_sky.set_shader_parameter(&"fracture_motes", look.motes * _of(look.dust, way))
	_sky.set_shader_parameter(&"fracture_split", _of(look.split, way))
	_sky.set_shader_parameter(&"fracture_beams", _of(look.beams, way))
	_sky.set_shader_parameter(&"fracture_gloom", _of(look.gloom, way))
	_shards.multimesh.visible_instance_count = SHARDS[quality]
	_shard_paint.set_shader_parameter(&"gold", look.gold)
	_shard_paint.set_shader_parameter(&"core", look.core)
	_told_dim = -1.0


## True when the air has to be painted again.
func moves_light() -> bool:
	return not is_equal_approx(_dim, _told_dim)


## How much the sky is ill, from 0 to 1.
func ill() -> float:
	return clampf(_of(look.gloom, _way()), 0.0, 1.0) if is_on else 0.0


## Over the air that the place and the weather already have. The world never turns yellow: it only loses some of its light.
func tint(air: Environment, sun: DirectionalLight3D) -> void:
	_told_dim = _dim
	if not is_on:
		return
	var ill: float = _of(look.gloom, _way())
	var left: float = (1.0 - _dim) * (1.0 - ill * 0.22)
	air.background_energy_multiplier *= 1.0 - _dim * 0.6
	air.ambient_light_energy *= left
	air.adjustment_saturation *= 1.0 - ill * 0.20
	sun.light_energy *= left


func _process(delta: float) -> void:
	_time += delta
	if _held < 0:
		stage = stage_of(Session.campaign)
	if is_breaking():
		_go_on(delta)
	elif drawn != stage:
		if _held >= 0 or not _is_new():
			_show(stage)
		else:
			if drawn != stage - 1:
				_show(stage - 1)
			_wait_for_hero(delta)
	_rain_down(delta)
	_tell()


## A king of the campaign whose event was not seen yet.
func _is_new() -> bool:
	return _held < 0 and stage > 0 and not Session.campaign.has_seen(mark(stage))


## Nothing breaks behind the curtain, nor while a scene has the hero. A fight does not stop it, and it does not stop a fight.
func _wait_for_hero(delta: float) -> void:
	var hero: Player = (get_parent() as Field)._hero as Player
	if hero == null or not hero.has_controls:
		return
	# read while he walks, so that the picture does not stop when the sky breaks
	if _asked_mask.is_empty():
		_asked_mask = MASKS % stage
		ResourceLoader.load_threaded_request(_asked_mask)
	_wait -= delta
	if _wait <= 0.0 and ResourceLoader.load_threaded_get_status(_asked_mask) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_break()


func _show(which: int) -> void:
	drawn = which
	_forget()
	_event = -1.0
	_dim = 0.0
	_hush(0.0)
	_sky.set_shader_parameter(&"fracture", load(MASKS % drawn))
	_sky.set_shader_parameter(&"fracture_opens", false)
	_sky.set_shader_parameter(&"fracture_next", null)
	paint()


## What was asked for has to be taken, or it stays in the memory for ever.
func _forget() -> void:
	if not _asked_mask.is_empty():
		ResourceLoader.load_threaded_get(_asked_mask)
		_asked_mask = ""


func _break() -> void:
	_event = 0.0
	_wait = look.wait_seconds
	_told_step = -1.0
	_played.clear()
	var next: Texture2D = load(MASKS % (drawn + 1))
	_forget()
	_sky.set_shader_parameter(&"fracture_next", next)
	_sky.set_shader_parameter(&"fracture_opens", true)
	# from here on it was seen, also for who closes the game in the middle of it
	if _held < 0 and Session.campaign.see(mark(stage)):
		Session.save_now()
	broke.emit(drawn + 1)


func _go_on(delta: float) -> void:
	_event += delta * WHOLE / look.event_seconds
	for sound: StringName in CUES:
		if _event >= CUES[sound] and not _played.has(sound):
			_played[sound] = true
			_voices[sound].play()
	var quiet: float = smoothstep(0.0, 2.0, _event) * (1.0 - smoothstep(7.5, WHOLE, _event))
	_dim = look.dim * quiet
	_hush(look.hush_db * quiet)
	# the numbers of the new stage come in steps, because each one costs the light of the sky
	var step: float = floorf(_way() * STEPS)
	if step != _told_step:
		_told_step = step
		paint()
	if _event >= WHOLE:
		_show(drawn + 1)
		rested.emit(drawn)


## From 0 to 1: how much of the next stage is there.
func _way() -> float:
	return smoothstep(WAVE.x, WAVE.y, _event)


func _of(list: Array[float], way: float) -> float:
	return lerpf(list[drawn], list[mini(drawn + 1, Campaign.KINGS)], way)


## The splinters: after a king, and from the fourth on also by themselves, now and then.
func _rain_down(delta: float) -> void:
	var wants: float = 0.0
	if is_breaking():
		wants = 0.85 * smoothstep(4.6, 6.2, _event) * (1.0 - smoothstep(8.5, WHOLE, _event))
	elif look.falls[drawn] > 0.0:
		_rest -= delta
		if _rest <= 0.0:
			_rest = _chance.randf_range(look.rest_seconds.x, look.rest_seconds.y) + look.fall_seconds
			_falling = 0.0
		if _falling >= 0.0:
			_falling += delta
			var gone: float = _falling / look.fall_seconds
			wants = look.falls[drawn] * smoothstep(0.0, 0.25, gone) * (1.0 - smoothstep(0.65, 1.0, gone))
			if gone >= 1.0:
				_falling = -1.0
	wants *= minf(look.motes, 1.0) if is_on else 0.0
	if wants != fall:
		fall = wants
		_shard_paint.set_shader_parameter(&"fall", fall)
	var eye: Camera3D = get_viewport().get_camera_3d()
	if eye != null:
		_shards.global_position = eye.global_position


## Beat, wave and drift. These three cost nothing: they are not a part of the light of the sky.
func _tell() -> void:
	var way: float = _way()
	var beat: float = 1.0 - _of(look.beats, way) * (0.5 + 0.5 * cos(_time * TAU / look.beat_seconds))
	beat *= _of(look.powers, way)
	# one short beat when the new crack is whole
	beat *= 1.0 + 0.55 * smoothstep(5.0, 6.3, _event) * (1.0 - smoothstep(6.6, 8.6, _event))
	var gone: float = clampf(inverse_lerp(WAVE.x, WAVE.y, _event), 0.0, 1.0)
	RenderingServer.global_shader_parameter_set(BEAT, Vector3(beat, ALL_AROUND * pow(gone, 1.7), fposmod(_time * 0.035, 4096.0)))


func _hush(volume: float) -> void:
	for bus: StringName in [&"Ambience", &"Music"]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), volume)


func _voice(sound: StringName) -> AudioStreamPlayer:
	var voice: AudioStreamPlayer = AudioStreamPlayer.new()
	voice.bus = &"SFX"
	if ResourceLoader.exists(SOUNDS % sound):
		voice.stream = load(SOUNDS % sound)
	else:
		voice.stream = load(STAND_INS[sound][0])
		voice.pitch_scale = STAND_INS[sound][1]
		voice.volume_db = STAND_INS[sound][2]
	add_child(voice)
	return voice


## Always drawn, folded when none falls: the card already knows the shader when the first one comes.
func _make_shards(world: Field) -> void:
	_shard_paint.shader = load("res://scenes/areas/shaders/fracture_shards.gdshader")
	_shard_paint.set_shader_parameter(&"height_map", load(world.maps + "height.res"))
	_shard_paint.set_shader_parameter(&"map_middle", world.land.get_center())
	_shard_paint.set_shader_parameter(&"map_size", world.land.size)
	_shard_paint.set_shader_parameter(&"field_at", Field.AWAY)
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = Vector2.ONE
	sheet.material = _shard_paint
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = sheet
	many.instance_count = SHARDS[-1]
	for i: int in SHARDS[-1]:
		many.set_instance_transform(i, Transform3D.IDENTITY)
	_shards = MultiMeshInstance3D.new()
	_shards.multimesh = many
	_shards.custom_aabb = AABB(Vector3.ONE * -30.0, Vector3.ONE * 60.0)
	_shards.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shards)
