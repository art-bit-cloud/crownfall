class_name TitleSounds
extends Node
## What is heard on the mountain: the wind in the ruin and the fire, always; and now and then crows, iron that moves in the wind and a far thunder.
## All of them come slowly, and they stop with the scene. The song of the title is of Music.

const SILENCE_DB: float = -60.0
const RISE_SECONDS: float = 4.0
## stream, volume.
const ALWAYS: Array[Array] = [
	["res://assets/audio/weather/wind_loop.wav", -15.0],
	["res://assets/audio/ambience/fire_loop.ogg", -17.0],
]
const CROWS: Array[Array] = [["res://assets/audio/opening/crows.wav", -17.0]]
const IRON: Array[Array] = [["res://assets/audio/circus/clunk.wav", -30.0], ["res://assets/audio/circus/creak.wav", -28.0]]
const THUNDER: Array[Array] = [["res://assets/audio/weather/thunder_1.wav", -15.0], ["res://assets/audio/weather/thunder_2.wav", -15.0], ["res://assets/audio/weather/thunder_3.wav", -15.0]]

var world: TitleWorld

var _iron_wait: float = 16.0
var _storm_wait: float = 34.0


func _ready() -> void:
	for one: Array in ALWAYS:
		_start(one)
	world.crows_flew.connect(_once.bind(CROWS, 0.0))
	# light comes first
	world.struck.connect(_once.bind(THUNDER, 1.6))


func _process(delta: float) -> void:
	_iron_wait -= delta
	if _iron_wait <= 0.0:
		_iron_wait = randf_range(22.0, 48.0)
		_once(IRON, 0.0)
	# even with a calm sky there is a storm somewhere
	_storm_wait -= delta
	if _storm_wait <= 0.0:
		_storm_wait = randf_range(55.0, 110.0)
		_once(THUNDER, 0.0, 9.0)


func _start(one: Array) -> void:
	var voice: AudioStreamPlayer = _voice(one[0])
	if voice == null:
		return
	voice.volume_db = SILENCE_DB
	voice.finished.connect(voice.play)
	voice.play(randf() * voice.stream.get_length() * 0.5)
	create_tween().tween_property(voice, ^"volume_db", one[1], RISE_SECONDS).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


func _once(kinds: Array[Array], delay: float, softer_db: float = 0.0) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	if not is_inside_tree():
		return
	var one: Array = kinds.pick_random()
	var voice: AudioStreamPlayer = _voice(one[0])
	if voice == null:
		return
	voice.volume_db = float(one[1]) - softer_db
	voice.pitch_scale = randf_range(0.88, 1.04)
	voice.finished.connect(voice.queue_free)
	voice.play()


func _voice(path: String) -> AudioStreamPlayer:
	var stream: AudioStream = load(path) as AudioStream
	if stream == null:
		return null
	var voice: AudioStreamPlayer = AudioStreamPlayer.new()
	voice.stream = stream
	voice.bus = &"Ambience"
	add_child(voice)
	return voice
