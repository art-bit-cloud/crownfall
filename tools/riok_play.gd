extends Node
## The Riok in the game, in the hall of the group trial: his own blows, the dodge and the four abilities of support, by the side of a
## Guerreiro who fights too. He is not in the choice of class yet.
## Usage: tools/film.sh [--write-movie build/riok.avi] -- riok_play [part=2]     Pictures: build/captures/riok_play_<part>_<n>.jpg
## Parts: 0 walk, run and dodge, 1 the blows, 2 Q, 3 E, 4 F, 5 R.     With "livre" the match is of who plays: tools/jogar_riok.ps1

const RIOK: String = "res://data/classes/riok.tres"
const EVERY: int = 7

var _main: Main
var _trial: GroupTrial
var _hero: Player
var _eye: Camera3D
var _label: Label = Label.new()
## The lens: turn around the hero (0 is behind him), distance, height, and how far ahead of him it looks.
var _turn: float = 0.6
var _far: float = 5.2
var _high: float = 2.2
var _ahead: float = 1.0
var _shot: int = 0
var _part: int = -1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(5)
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	Session.store.folder = "user://film_saves"
	Session.is_saving = false
	Session.choose(load(RIOK) as HeroClass)
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	(_main.get_node("World/Arena") as Arena).spawns_waves = false
	_main.starts_in_menu = false
	get_tree().root.add_child(_main)
	_hero = _main.player
	_trial = GroupTrial.new()
	_trial.arena = _main.arena
	_trial.hud = _main.hud
	_trial.guest = load(RIOK) as HeroClass
	var words: PackedStringArray = OS.get_cmdline_user_args()
	_trial.foes_strike = words.has("livre")
	_main.add_child(_trial)
	if words.has("livre"):
		return
	_trial._list.hide()
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 60
	_label.position = Vector2(20, 14)
	_label.add_theme_font_size_override(&"font_size", 24)
	_label.add_theme_constant_override(&"outline_size", 8)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(_label)
	add_child(layer)
	_main.hud.hide()
	_eye = Camera3D.new()
	_eye.fov = 48.0
	_eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_main.add_child(_eye)
	_eye.make_current()
	await _wait(50)
	_hero.set_armed(true)
	await _wait(20)
	var only: int = -1
	for word: String in words:
		if word.begins_with("part="):
			only = int(word.trim_prefix("part="))
	for part: int in 6:
		if only < 0 or only == part:
			_part = part
			_shot = 0
			await _play(part)
	get_tree().quit()


func _play(part: int) -> void:
	match part:
		0:
			_label.text = "Riok"
			_place(PI - 0.6, 4.6, 1.8, 0.0)
			await _foes([], false)
			await _go(70)
			_place(0.9, 5.4, 2.0, 0.5)
			Input.action_press(&"move_forward")
			await _go(50)
			await _tap(&"dodge")
			await _go(45)
			Input.action_release(&"move_forward")
			await _go(30)
		1:
			_label.text = "Golpes: Lança, Foice, Palmas e Martelo"
			_place(1.15, 5.0, 2.0, 1.2)
			await _foes([2.4], false)
			for blow: int in 2:
				for tap: int in 24:
					await _tap(&"attack")
					await _go(6)
				await _go(50)
		2:
			_label.text = "Q  Mão Emprestada: o braço vai para o aliado e repete parte dos golpes dele"
			_place(0.75, 6.0, 2.5, 1.6)
			await _foes([3.6], true)
			await _tap(&"spin")
			await _go(330)
		3:
			_label.text = "E  Arrancar: puxa, arranca a guarda e protege o grupo"
			_place(1.0, 7.2, 2.8, 2.6)
			await _foes([8.0], true, false)
			await _tap(&"skill_2")
			await _go(150)
		4:
			_label.text = "F  Dízimo: quem bate no marcado recupera vida"
			_place(0.8, 6.2, 2.6, 1.8)
			await _foes([4.2], true)
			_trial.ally.health.health = roundi(_trial.ally.health.max_health * 0.3)
			_trial.ally.health.changed.emit(_trial.ally.health.health, _trial.ally.health.max_health)
			await _tap(&"skill_3")
			await _go(280)
		5:
			_label.text = "R  Oito Mãos: esmaga a área, e uma mão segura cada aliado que ia cair"
			_place(0.6, 12.0, 4.6, 2.0)
			await _foes([3.0, 4.5, 6.0, 5.2, 3.8], true, false)
			await _tap(&"skill_4")
			await _go(150)
			_place(0.9, 5.0, 2.2, 0.0)
			_trial.ally.health.damage(1000000)
			await _go(110)


## How far each one stands. The ally is there or not, and fights or not.
func _foes(away: Array, has_ally: bool, fights: bool = true) -> void:
	for rite: Node in get_tree().root.find_children("*", "SkyRite", true, false):
		rite.queue_free()
	_trial.set_ally(has_ally)
	if has_ally:
		_trial.ally.strikes = fights
		_trial.ally.opens = false
	_trial.call_foes()
	for enemy: Node in _main.arena.get_node(^"Enemies").get_children():
		enemy.queue_free()
	_trial.set_physics_process(false)
	_hero.global_position = GroupTrial.PLACE
	_hero.velocity = Vector3.ZERO
	_hero.visual.rotation.y = -PI * 0.5
	_hero.reset_physics_interpolation()
	_hero.status.clear()
	if has_ally:
		_trial.ally.global_position = GroupTrial.PLACE + Vector3(0.4, 0.0, 2.6)
		_trial.ally.reset_physics_interpolation()
	_main.camera_rig._yaw = -PI * 0.5
	for i: int in away.size():
		var enemy: Enemy = Arena.THIEF.instantiate()
		enemy.setup(_hero, _main.arena.director, _main.arena.effects, 1.0, 0.0)
		enemy.position = GroupTrial.PLACE + Vector3(away[i], 0.0, (i - (away.size() - 1) * 0.5) * 1.7)
		_main.arena.get_node(^"Enemies").add_child(enemy)
		enemy.health.setup(60000)
	_eye.global_position = _goal_of_eye()
	_hero.skill_ticks.fill(0)
	await _wait(12)


func _place(turn: float, far: float, high: float, ahead: float) -> void:
	_turn = turn
	_far = far
	_high = high
	_ahead = ahead


func _middle() -> Vector3:
	return _hero.global_position + Vector3(1.0, 0.0, 0.0) * _ahead + Vector3.UP * 1.2


func _goal_of_eye() -> Vector3:
	return _middle() + Vector3(-cos(_turn), 0.0, -sin(_turn)) * _far + Vector3.UP * (_high - 1.2)


func _physics_process(_delta: float) -> void:
	if _eye == null:
		return
	_eye.global_position = _eye.global_position.lerp(_goal_of_eye(), 0.10)
	_eye.look_at(_middle())


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _go(1)
	Input.action_release(action)


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame


func _go(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame
		if Engine.get_physics_frames() % EVERY == 0:
			await RenderingServer.frame_post_draw
			get_tree().root.get_texture().get_image().save_jpg("res://build/captures/riok_play_%d_%03d.jpg" % [_part, _shot])
			_shot += 1
