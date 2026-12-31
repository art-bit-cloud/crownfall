extends Node
## The Mago dos Corvos in the game: the common blows and the four abilities, through the camera of the game, with its sound.
## tools/film.sh [--write-movie build/crow.avi] -- crow_film [part=2] [stills]
## Parts: 7 the hat, the prize and the wings, 0 the look and the walk, 1 the common blows, 2 Q on many, 3 Q on one, 4 E, 5 F, 6 R.      stills: a picture each 6 ticks in build/captures.

const START: Vector3 = Vector3(-30.5, 2.6, 2.5)

var _main: Node
var _hero: Player
var _label: Label = Label.new()
var _pack: Array[Enemy] = []
var _yaw: float = -90.0
var _pitch: float = -35.0
var _stills: bool = false
var _shot: int = 0
var _part: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(5)
	var words: PackedStringArray = OS.get_cmdline_user_args()
	_stills = words.has("stills")
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	Session.choose(Session.CLASSES[7])
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.get_node("World/Arena").set("spawns_waves", false)
	_main.set("starts_in_menu", false)
	get_tree().root.add_child(_main)
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 60
	_label.position = Vector2(20, 14)
	_label.add_theme_font_size_override(&"font_size", 26)
	_label.add_theme_constant_override(&"outline_size", 8)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(_label)
	add_child(layer)
	_hero = _main.get("player")
	_home()
	await _go(60)
	if not _hero.is_armed:
		_hero.call(&"_toggle_stance")
	await _go(40)
	var only: int = -1
	for word: String in words:
		if word.begins_with("part="):
			only = int(word.trim_prefix("part="))
	for part: int in 8:
		if (only < 0 and part < 7) or only == part:
			_part = part
			_shot = 0
			await _play(part)
	get_tree().quit()


func _home() -> void:
	_hero.global_position = START
	_hero.velocity = Vector3.ZERO
	_hero.visual.rotation.y = -PI / 2.0
	_hero.reset_physics_interpolation()


func _play(part: int) -> void:
	match part:
		7:
			# Only when asked: the hat, the staff of the prize and each pair of wings.
			Session.win_gift(MageErrand.HAT)
			Session.win_gift(MageErrand.JOINT)
			Session.change_hat()
			Session.wear_skin(ItemData.Slot.WEAPON, GearSkin.find(&"crow_mage_joint"))
			_main.get("camera_rig").set("distance", 2.6)
			_pitch = -12.0
			for pair: GearData in Session.GEAR.of_kind(GearData.Kind.WINGS):
				Session.wear_wings(pair)
				for turn: float in [90.0, -60.0]:
					_yaw = turn
					await _go(40)
		0:
			_say("Mago dos Corvos")
			var rig: Node = _main.get("camera_rig")
			var far: float = rig.get("distance")
			rig.set("distance", 2.6)
			_pitch = -12.0
			for turn: float in [90.0, 35.0, -90.0]:
				_yaw = turn
				await _go(60)
			rig.set("distance", far)
			_pitch = -35.0
			Input.action_press(&"move_forward")
			await _go(90)
			Input.action_release(&"move_forward")
			await _go(50)
		1:
			_say("Golpe comum")
			await _enemies(3, 7.0)
			for tap: int in 14:
				await _tap(&"attack")
				await _go(10)
			await _go(60)
		2:
			_say("Q  Disco Partido: quebra e procura os outros")
			await _enemies(5, 7.0)
			await _cast(&"spin", 130)
		3:
			_say("Q  Disco Partido: sem outros, todos no mesmo")
			await _enemies(1, 7.0)
			await _cast(&"spin", 130)
		4:
			_say("E  Eclipse: metade da velocidade, 25% a mais de dano")
			await _enemies(4, 6.5, true)
			await _cast(&"skill_2", 200)
		5:
			_say("F  Estrela Arrancada")
			await _enemies(4, 6.5)
			await _cast(&"skill_3", 150)
		6:
			_say("R  Orbita Final".replace("Or", "Ór"))
			await _enemies(6, 7.0)
			await _cast(&"skill_4", 290)


func _say(text: String) -> void:
	_label.text = text


## In front of him. They stand still, or come after him.
func _enemies(amount: int, away: float, they_come: bool = false) -> void:
	for enemy: Enemy in _pack:
		if is_instance_valid(enemy):
			enemy.queue_free()
	_pack.clear()
	for rite: Node in get_tree().root.find_children("*", "SkyRite", true, false):
		rite.queue_free()
	_home()
	var arena: Arena = _main.get_node("World/Arena")
	var ahead: Vector3 = _hero.get_facing()
	var side: Vector3 = ahead.cross(Vector3.UP)
	for i: int in amount:
		var enemy: Enemy = Arena.THIEF.instantiate()
		enemy.setup(_hero, arena.director, arena.effects, 1.0, 0.0)
		var spread: float = (i - (amount - 1) * 0.5) * 2.3
		enemy.position = START + ahead * (away + absf(spread) * 0.45 + (i % 2) * 1.4) + side * spread
		arena.get_node("Enemies").add_child(enemy)
		enemy.health.setup(60000)
		enemy.call(&"_change_state", Enemy.State.CHASE)
		_pack.append(enemy)
	for tick: int in 40:
		await _go(1)
		for enemy: Enemy in _pack:
			if enemy.is_on_floor():
				enemy.set_physics_process(they_come)


func _cast(key: StringName, ticks: int) -> void:
	_hero.skill_ticks.fill(0)
	_hero.mana = _hero.get_max_mana()
	await _tap(key)
	await _go(ticks)


func _tap(action: StringName) -> void:
	for is_pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = is_pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		if is_pressed:
			await _go(1)


func _go(ticks: int) -> void:
	for i: int in ticks:
		get_tree().paused = false
		_hero.health.health = _hero.health.max_health
		(_main.get("camera_rig") as Node).set("_yaw", deg_to_rad(_yaw))
		(_main.get("camera_rig") as Node).set("_pitch", deg_to_rad(_pitch))
		await get_tree().physics_frame
		if _stills and i % 6 == 0:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("res://build/captures/crow_%d_%03d.jpg" % [_part, _shot])
			_shot += 1
