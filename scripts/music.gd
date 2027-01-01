class_name Music
extends Node
## One song at a time, with a soft change between them, and the ambience of the place below it.

const FADE_SECONDS: float = 1.2
const SILENCE_DB: float = -60.0
## The fight song goes on for a while, so that it does not stop between two packs.
const CALM_SECONDS: float = 9.0
## The boss falls first; then the victory plays.
const VICTORY_DELAY: float = 2.2

var song: StringName = &""

var _players: Array[AudioStreamPlayer] = []
var _current: int = 0
var _ambience: AudioStreamPlayer
var _calm: Timer
var _fades: Array[Tween] = [null, null]
var _place_sound: StringName = &""
var _change: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i: int in 2:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = &"MusicDuck"
		add_child(player)
		_players.append(player)
	_ambience = AudioStreamPlayer.new()
	_ambience.bus = &"Ambience"
	add_child(_ambience)
	_calm = Timer.new()
	_calm.one_shot = true
	add_child(_calm)


func _exit_tree() -> void:
	var bus: int = AudioServer.get_bus_index(&"MusicDuck")
	if bus >= 0:
		AudioServer.set_bus_volume_db(bus, 0.0)


func follow(arena: Arena) -> void:
	arena.wave_started.connect(func(wave: int) -> void: play(&"music_boss" if Arena.is_boss_wave(wave) else &"music_battle"))
	arena.wave_cleared.connect(_on_wave_cleared)
	arena.player_fell.connect(play.bind(&"music_defeat", 0.4))
	arena.place_changed.connect(func(_place: StringName, ambience: StringName) -> void: set_ambience(ambience))
	set_ambience(&"amb_court")
	play(&"music_camp")


func play(next: StringName, fade: float = FADE_SECONDS) -> void:
	_calm.stop()
	if next == song and _players[_current].playing:
		return
	song = next
	_fade(_current, SILENCE_DB, fade)
	_current = 1 - _current
	var player: AudioStreamPlayer = _players[_current]
	var entry: Array = SoundBank.SONGS[next]
	player.stream = Sounds.looped(entry)
	player.volume_db = SILENCE_DB if fade > 0.5 else entry[1]
	player.play()
	_fade(_current, entry[1], fade * 0.5)


## A place with its own tunes: nothing of the game plays over them.
func hush() -> void:
	_calm.stop()
	song = &""
	_fade(_current, SILENCE_DB, FADE_SECONDS)
	_place_sound = &""
	if _change != null:
		_change.kill()
	_change = create_tween()
	_change.tween_property(_ambience, ^"volume_db", SILENCE_DB, 1.0)
	_change.tween_callback(_ambience.stop)


func set_ambience(next: StringName) -> void:
	if _place_sound == next:
		return
	_place_sound = next
	var entry: Array = Sounds.song(next)
	if _change != null:
		_change.kill()
	_change = create_tween()
	if _ambience.playing:
		_change.tween_property(_ambience, ^"volume_db", SILENCE_DB, 1.0)
	_change.tween_callback(func() -> void:
		_ambience.stream = Sounds.looped(entry)
		_ambience.volume_db = SILENCE_DB
		_ambience.play())
	_change.tween_property(_ambience, ^"volume_db", entry[1], 1.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)


func _on_wave_cleared(wave: int) -> void:
	if Arena.is_boss_wave(wave):
		win()
	else:
		_after(CALM_SECONDS, &"music_camp")


## A boss fell.
func win() -> void:
	_fade(_current, SILENCE_DB, VICTORY_DELAY)
	_after(VICTORY_DELAY, &"music_victory")


func _after(seconds: float, next: StringName) -> void:
	for connection: Dictionary in _calm.timeout.get_connections():
		_calm.timeout.disconnect(connection.callable)
	_calm.timeout.connect(_on_calm.bind(next))
	_calm.start(seconds)


func _on_calm(next: StringName) -> void:
	play(next, 0.4 if next == &"music_victory" else 3.0)
	if next == &"music_victory":
		_after(CALM_SECONDS, &"music_camp")


func _fade(index: int, volume: float, seconds: float) -> void:
	if _fades[index] != null:
		_fades[index].kill()
	var player: AudioStreamPlayer = _players[index]
	var tween: Tween = create_tween()
	_fades[index] = tween
	tween.tween_property(player, ^"volume_db", volume, seconds)
	if volume == SILENCE_DB:
		tween.tween_callback(player.stop)
