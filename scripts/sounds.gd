class_name Sounds
extends Node
## Plays the effects. Each family has its own voices, so a crowd of blows never silences a reward.

const VOICES: int = 24
const SPACE_VOICES: int = 24
const FEW_VOICES: int = 4
## The small sounds of the land have their own voices, so that a herd never silences a blow.
const NATURE_VOICES: int = 8
## The shy ones and the hunters only eat some 20 m away from the camera: it has to arrive there.
const NATURE_REACH: float = 45.0
## The same sound twice in this time only gets louder, not better.
const REPEAT_MSEC: int = 40
const DUCK_DB: float = -12.0
const DUCK_SECONDS: float = 1.4

var _rings: Dictionary[StringName, Array] = {}
var _next: Dictionary[StringName, int] = {}
var _last_played: Dictionary[StringName, int] = {}
var _last_variation: Dictionary[StringName, int] = {}
var _heartbeat: AudioStreamPlayer
var _duck: Tween


func _ready() -> void:
	_make_ring(&"SFX", VOICES)
	_make_ring(&"LootHero", FEW_VOICES)
	_make_ring(&"UI", FEW_VOICES)
	# Full volume at the distance of the camera from the fight, then fades.
	_make_space(&"Space", SPACE_VOICES, 9.0, 45.0)
	_make_space(&"Nature", NATURE_VOICES, 11.0, NATURE_REACH)
	_heartbeat = AudioStreamPlayer.new()
	_heartbeat.bus = &"SFX"
	var beat: Array = SoundBank.EFFECTS[&"low_health_loop"][0]
	_heartbeat.stream = beat[0]
	_heartbeat.volume_db = beat[1]
	_heartbeat.finished.connect(_heartbeat.play)
	add_child(_heartbeat)


func play(sound: StringName, softer_db: float = 0.0) -> void:
	var bus: StringName = bus_of(sound)
	var voice: AudioStreamPlayer = _take(sound, bus) as AudioStreamPlayer
	if voice == null:
		return
	# A reward always sounds the same, so that it is known by ear.
	voice.pitch_scale = 1.0 if bus != &"SFX" else randf_range(0.95, 1.05)
	voice.volume_db -= softer_db
	voice.play()
	if sound == &"drop_legendary":
		_duck_music()


## A sound that comes from a place: the player hears who is behind the camera.
func play_at(sound: StringName, where: Vector3, pitch: float = 1.0, from: float = 0.0, louder_db: float = 0.0) -> void:
	var voice: AudioStreamPlayer3D = _take(sound, &"Space") as AudioStreamPlayer3D
	if voice == null:
		return
	voice.pitch_scale = pitch * randf_range(0.95, 1.05)
	voice.volume_db += louder_db
	voice.global_position = where
	voice.play(from)


## A small sound of the land, such as an animal that eats. Only who is near hears it.
func murmur(sound: StringName, where: Vector3, pitch: float = 1.0) -> void:
	var voice: AudioStreamPlayer3D = _take(sound, &"Nature") as AudioStreamPlayer3D
	if voice == null:
		return
	voice.pitch_scale = pitch * randf_range(0.92, 1.08)
	voice.global_position = where
	voice.play()


func set_heartbeat(on: bool) -> void:
	if on != _heartbeat.playing:
		_heartbeat.playing = on


static func bus_of(sound: StringName) -> StringName:
	var text: String = String(sound)
	if text.begins_with("drop_") or text == "level_up":
		return &"LootHero"
	if text.begins_with("ui_") or text.begins_with("inventory_") or text.begins_with("equip"):
		return &"UI"
	return &"SFX"


## Ticks to start before the blow, so that the loudest moment falls on it.
static func lead_ticks(sound: StringName) -> int:
	return roundi(SoundBank.PEAKS.get(sound, 0.0) * 60.0)


func _make_space(ring_name: StringName, count: int, size: float, reach: float) -> void:
	var ring: Array[AudioStreamPlayer3D] = []
	for i: int in count:
		var voice: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		voice.bus = &"SFX"
		voice.unit_size = size
		voice.max_distance = reach
		voice.panning_strength = 0.7
		add_child(voice)
		ring.append(voice)
	_rings[ring_name] = ring


func _make_ring(bus: StringName, count: int) -> void:
	var ring: Array[AudioStreamPlayer] = []
	for i: int in count:
		var voice: AudioStreamPlayer = AudioStreamPlayer.new()
		voice.bus = bus
		# The menus sound with the game paused.
		if bus == &"UI":
			voice.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(voice)
		ring.append(voice)
	_rings[bus] = ring


static func variations_of(sound: StringName) -> Array:
	for bank: Dictionary in [GroupSounds.EFFECTS, HeavenSounds.EFFECTS, AnimalSounds.EFFECTS, CrowSounds.EFFECTS, RiokSounds.EFFECTS]:
		if bank.has(sound):
			return bank[sound]
	return SoundBank.EFFECTS[sound]


## The next voice with the sound loaded, or null when the sound has just played.
func _take(sound: StringName, ring_name: StringName) -> Node:
	var now: int = Time.get_ticks_msec()
	if now - _last_played.get(sound, -1000) < REPEAT_MSEC:
		return null
	_last_played[sound] = now
	var variations: Array = variations_of(sound)
	var pick: int = randi() % variations.size()
	if pick == _last_variation.get(sound, -1):
		pick = (pick + 1) % variations.size()
	_last_variation[sound] = pick
	var ring: Array = _rings[ring_name]
	var index: int = _next.get(ring_name, 0)
	_next[ring_name] = (index + 1) % ring.size()
	var voice: Node = ring[index]
	voice.set(&"stream", variations[pick][0])
	voice.set(&"volume_db", variations[pick][1])
	return voice


## The music steps back for the legendary bell.
func _duck_music() -> void:
	if _duck != null:
		_duck.kill()
	var bus: int = AudioServer.get_bus_index(&"MusicDuck")
	if bus < 0:
		return
	var set_volume: Callable = func(volume: float) -> void: AudioServer.set_bus_volume_db(bus, volume)
	_duck = create_tween()
	_duck.tween_method(set_volume, AudioServer.get_bus_volume_db(bus), DUCK_DB, 0.08)
	_duck.tween_interval(DUCK_SECONDS)
	_duck.tween_method(set_volume, DUCK_DB, 0.0, 0.8)


## A song, an ambience or a sound that goes on, by its name.
static func song(sound: StringName) -> Array:
	return HeavenSounds.SONGS[sound] if HeavenSounds.SONGS.has(sound) else SoundBank.SONGS[sound]


static func looped(entry: Array) -> AudioStream:
	if entry[0] is AudioStreamWAV:
		var wave: AudioStreamWAV = entry[0]
		wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wave.loop_end = roundi(wave.get_length() * wave.mix_rate)
		return wave
	var stream: AudioStreamOggVorbis = entry[0]
	stream.loop = entry[2] >= 0.0
	stream.loop_offset = maxf(entry[2], 0.0)
	return stream


## A sound that stays with a thing, such as the flames of a brazier.
static func add_loop(thing: Node3D, sound: StringName, height: float, reach: float) -> void:
	var entry: Array = song(sound)
	var fire: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	fire.stream = looped(entry)
	fire.volume_db = entry[1]
	fire.bus = &"Ambience"
	fire.unit_size = 3.0
	fire.max_distance = reach
	fire.position.y = height
	thing.add_child(fire)
	fire.play(randf() * entry[0].get_length())
