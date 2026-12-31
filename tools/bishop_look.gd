extends Node
## Pictures of the fight against the Bispo de Cera, as in the game: one for each of his blows, the second half and his end. Nothing is saved.
## Usage: tools/small.sh -s res://tools/play.gd -- bishop_look <tag> --film
## Pictures: build/captures/bishop_<tag>_<name>.jpg, and all together in bishop_<tag>_sheet.jpg

## The blow, how far the hero stands, and how many ticks after it lands the picture is taken.
const FIRST: Array[Array] = [["sweep", 3.2, -3], ["slam", 3.6, 20], ["toll", 6.0, 40], ["grab", 6.0, 26], ["pray", 7.0, 90]]
const SECOND: Array[Array] = [["crown", 3.2, 26], ["hands", 7.0, 52], ["wave", 7.0, 22], ["low_grab", 6.0, 26]]

var _main: Main
var _bishop: WaxBishop
var _tag: String
var _full: int
var _shots: Array[Image] = []


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(150.0).timeout.connect(get_tree().quit)
	_tag = OS.get_cmdline_user_args()[1]
	seed(5)
	Session.store.folder = "user://look_saves"
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await get_tree().create_timer(0.5).timeout
	Session.reset()
	Session.choose(Session.CLASSES[0])
	Session.campaign.fell(Campaign.FIRST_KING)
	Session.campaign.light(Campaign.FIRST_KING)
	Session.level = 8
	Session.quest.step = QuestLine.STEPS.size() - 1
	_main._begin()
	await _until(func() -> bool: return _main.is_in_square and not _main._is_moving and not _main._curtain.visible)
	# the way of the game: by the open world
	_main._go_hunting()
	await _until(func() -> bool: return _main.expedition != null and not _main._is_moving)
	_main._go_to_bishop()
	await _until(func() -> bool: return _main.bishop_fight != null and not _main._is_moving)
	_bishop = _main.bishop_fight.bishop
	_full = _main.player.health.max_health
	print("BISHOP health %d, hero %d" % [_bishop.health.max_health, _full])
	get_tree().physics_frame.connect(func() -> void:
		if not _main.player.is_dead():
			_main.player.health.setup(_full))
	_bishop.is_awake = true
	_main.player._lock(_bishop)
	await _ticks(60)
	for one: Array in FIRST:
		await _blow(one)
	_bishop.health.damage(_bishop.health.health - _bishop.health.max_health * 45 / 100)
	await _until(func() -> bool: return _bishop.is_second)
	await _ticks(70)
	await _shot("second")
	await _until(func() -> bool: return _bishop.state == Enemy.State.CHASE)
	for one: Array in SECOND:
		await _blow(one)
	_bishop.health.damage(10000000)
	await _ticks(150)
	await _shot("fallen")
	_save_sheet()
	get_tree().quit()


func _blow(one: Array) -> void:
	var attack: BossAttack = load("res://data/attacks/bishop_%s.tres" % one[0])
	_bishop.rests = 100000
	await _until(func() -> bool: return _bishop.state == Enemy.State.CHASE)
	var away: Vector3 = _main.player.global_position - _bishop.global_position
	away.y = 0.0
	_main.player.global_position = _bishop.global_position + away.normalized() * float(one[1]) + Vector3.UP * 0.05
	_main.player.reset_physics_interpolation()
	_main.player._lock(_bishop)
	await _ticks(50)
	_bishop.strike_with(attack)
	var lands: int = attack.startup_ticks + int(one[2])
	await _until(func() -> bool: return _bishop.state != Enemy.State.ATTACK or _bishop._state_ticks >= lands - 14)
	if float(one[1]) < 4.0:
		_main.player._start_attack(_main.player.hero.combo[0], Vector3.ZERO)
	await _until(func() -> bool: return _bishop.state != Enemy.State.ATTACK or _bishop._state_ticks >= lands)
	await _shot(one[0])


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _until(done: Callable) -> void:
	while not done.call():
		await get_tree().process_frame


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	var picture: Image = get_viewport().get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	picture.save_jpg("res://build/captures/bishop_%s_%s.jpg" % [_tag, title], 0.92)
	picture.resize(640, 360, Image.INTERPOLATE_LANCZOS)
	_shots.append(picture)
	print("SHOT ", title)


func _save_sheet() -> void:
	var sheet: Image = Image.create_empty(1920, 360 * ceili(_shots.size() / 3.0), false, Image.FORMAT_RGB8)
	for i: int in _shots.size():
		sheet.blit_rect(_shots[i], Rect2i(0, 0, 640, 360), Vector2i(i % 3 * 640, i / 3 * 360))
	sheet.save_jpg("res://build/captures/bishop_%s_sheet.jpg" % _tag, 0.92)
