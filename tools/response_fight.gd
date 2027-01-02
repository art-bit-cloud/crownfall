extends Node
## The answer of the combat: the body of the hero gives way to light blows, the controller vibrates and a wall stops who is driven
## into it. In the yard of the fort, in the day of the open world. Nothing of the match of the player is touched.
## To play: tools/jogar_resposta.ps1 (F5 calls three skeletons by the wall, F6 how it was and how it is, F10 takes them away).
## To film: tools/film.sh --write-movie build/response.avi -- response_fight --film     Each scene goes twice: how it was, how it is.

## In the plan of the fort: the face of the keep that takes the sun is at z = -5.
const HERO: Vector2 = Vector2(-7.3, -2.5)
const BY_WALL: float = -4.15

var _main: Main
var _foes: Array[Enemy] = []
var _is_new: bool = true
var _title: Label = Label.new()
var _motors: Array[ColorRect] = []
## They only stand there, so that the wall can be seen.
var _is_calm: bool = false
var _motor_ticks: int = 0
var _motor_until: int = 0
var _motor_words: Label = Label.new()


func _ready() -> void:
	var films: bool = "--film" in OS.get_cmdline_user_args()
	process_physics_priority = 100
	Session.store.folder = "user://fight_response"
	if films:
		get_window().unfocusable = true
		Settings.set_process_input(false)
		get_tree().create_timer(400.0).timeout.connect(get_tree().quit.bind(1))
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.starts_in_menu = false
	get_tree().root.add_child(_main)
	await _ticks(30)
	Session.forts.append(Fort.ID)
	_main.start_world()
	while _main._curtain.visible or _main.expedition == null:
		await get_tree().process_frame
	_main.expedition.set_physics_process(false)
	# nobody else comes to the yard
	for fort: Node in _main.find_children("*", "Fort", true, false):
		fort.set_physics_process(false)
	_main.field.prepare(FortPlan.spot(HERO))
	_main.player.was_hit.connect(func(_heavy: bool) -> void: 
		print("HURT %s at frame %d" % [_heavy, Engine.get_frames_drawn()])
		_forget_bend.call_deferred())
	_write_over()
	_place(HERO)
	_main.player.health.setup(10000000)
	if films:
		_film()


func _place(at: Vector2) -> void:
	var spot: Vector2 = FortPlan.spot(at)
	_main.player.respawn(_main.field.ground_point(spot.x, spot.y) + Vector3.UP * 0.05)
	_main.player.health.setup(10000000)
	_main.player.visual.rotation.y = _wall_yaw()
	_see(0.0)


func _see(aside: float) -> void:
	_main.camera_rig.set("_yaw", _wall_yaw() + aside)
	_main.camera_rig.set("_pitch", deg_to_rad(-17.0))


## Looks to the wall.
func _wall_yaw() -> float:
	var way: Vector2 = FortPlan.spot(Vector2(0.0, -1.0)) - FortPlan.AT
	return ViewMath.facing_yaw(Vector3(way.x, 0.0, way.y))


func _call(at: Vector2, kind: PackedScene = Arena.THIEF, life: int = 10000000) -> Enemy:
	var foe: Enemy = kind.instantiate()
	foe.setup(_main.player, _main.arena.director, _main.arena.effects, 1.0, 1.0)
	var spot: Vector2 = FortPlan.spot(at)
	_main.arena.take_in(foe, _main.field.ground_point(spot.x, spot.y) + Vector3.UP * 0.05)
	foe.health.setup(life)
	foe.data = foe.data.duplicate() as EnemyData
	foe.data.xp = 0
	_foes.append(foe)
	return foe


func _clear() -> void:
	for foe: Variant in _foes:
		if is_instance_valid(foe):
			(foe as Enemy).queue_free()
	_foes.clear()


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or _main == null or _main.expedition == null:
		return
	match key.keycode:
		KEY_F5:
			_clear()
			for i: int in 3:
				_call(Vector2(HERO.x - 1.5 + 1.5 * i, BY_WALL + 0.3), Arena.THIEF, 900)
		KEY_F6:
			_is_new = not _is_new
			_title.text = "COMO FICA" if _is_new else "COMO ERA"
		KEY_F10:
			_clear()


## How it was: no bend of the hero, no wall.
func _forget_bend() -> void:
	if _is_new:
		return
	var visual: CharacterVisual = _main.player.visual
	visual._jolt = Vector3.ZERO
	visual._jolt_speed = Vector3.ZERO
	visual.reaction()._turns.clear()
	visual.reaction()._speeds.clear()


func _physics_process(_delta: float) -> void:
	if _is_calm:
		_main.arena.director._wait_ticks = 60
	for foe: Variant in _foes:
		if _is_new and is_instance_valid(foe) and (foe as Enemy)._wall_wait == Enemy.WALL_WAIT - 1:
			print("WALL at frame %d" % Engine.get_frames_drawn())
		if _is_new and is_instance_valid(foe) and (foe as Enemy)._ragdoll != null and (foe as Enemy)._ragdoll._met_wall and not (foe as Enemy).has_meta(&"told"):
			(foe as Enemy).set_meta(&"told", true)
			print("THROWN at the wall at frame %d" % Engine.get_frames_drawn())
		if not _is_new and is_instance_valid(foe):
			(foe as Enemy)._wall_wait = 2
			if (foe as Enemy)._ragdoll != null:
				(foe as Enemy)._ragdoll._met_wall = true
	if not _motors.is_empty():
		# a film does not go at the pace of the clock
		_motor_ticks = maxi(_motor_ticks - 1, 0)
		if Rumble._until != _motor_until:
			_motor_until = Rumble._until
			_motor_ticks = roundi(Rumble.last.z * 60.0) + 4
		var goes: bool = _is_new and _motor_ticks > 0
		for i: int in 2:
			_motors[i].size.x = 270.0 * (Rumble.last[i] if goes else 0.0)


func _write_over() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_title.text = "COMO FICA"
	_title.position = Vector2(0.0, 24.0)
	_title.size.x = get_viewport().get_visible_rect().size.x
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override(&"font_size", 44)
	_title.add_theme_constant_override(&"outline_size", 10)
	_title.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(_title)


## What the motors of the controller do, as a film cannot be felt.
func _draw_motors() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var at: Vector2 = Vector2(screen.x * 0.5 - 190.0, screen.y - 170.0)
	_motor_words.text = "VIBRAÇÃO DO CONTROLE\nleve\nforte"
	_motor_words.position = at
	_motor_words.add_theme_font_size_override(&"font_size", 30)
	_motor_words.add_theme_constant_override(&"outline_size", 8)
	_motor_words.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(_motor_words)
	for i: int in 2:
		var bar: ColorRect = ColorRect.new()
		bar.color = Color(0.91, 0.65, 0.4)
		bar.position = at + Vector2(100.0, 62.0 + 43.0 * i)
		bar.size = Vector2(0.0, 20.0)
		layer.add_child(bar)
		_motors.append(bar)


func _film() -> void:
	_draw_motors()
	Settings.zoom = Settings.ZOOM_NEAR
	Settings.using_controller = true
	Settings.device_changed.emit()
	get_tree().root.scaling_3d_scale = 1.5
	_title.text = ""
	await _ticks(90)
	for scene: Callable in [_scene_hurt, _scene_wall, _scene_thrown] as Array[Callable]:
		for on: bool in [false, true]:
			_clear()
			_is_new = on
			Rumble.stop()
			_is_calm = scene != _scene_hurt
			_title.text = "DEPOIS" if on else "ANTES"
			seed(7)
			print("SCENE %s %s from frame %d" % [scene.get_method(), on, Engine.get_frames_drawn()])
			await scene.call()
	_title.text = ""
	_motor_words.hide()
	_main.screens.open(_main.pause_menu)
	await get_tree().create_timer(0.7).timeout
	get_tree().root.get_texture().get_image().save_png("res://build/captures/response_pause.png")
	print("RESPONSE done at frame %d" % Engine.get_frames_drawn())
	get_tree().quit()


## Three skeletons strike him, and he only walks a little.
func _scene_hurt() -> void:
	_place(Vector2(-4.0, 0.6))
	_see(1.9)
	_main.player.set_armed(true)
	for i: int in 3:
		_call(Vector2(-5.2 + 1.2 * i, -1.5))
	for i: int in 330:
		if i % 120 > 95:
			Input.action_press(&"move_right" if i % 240 > 120 else &"move_left", 1.0)
		else:
			Input.action_release(&"move_right")
			Input.action_release(&"move_left")
		await _ticks(1)
	Input.action_release(&"move_right")
	Input.action_release(&"move_left")


## One with the wall behind it, and the first two blows.
func _scene_wall() -> void:
	_place(HERO)
	_see(0.95)
	_main.player.set_armed(true)
	for i: int in 1:
		var foe: Enemy = _call(Vector2(HERO.x, BY_WALL))
		foe.data.speed = 0.0
		# no guard nor roll, so that both times are the same
		foe.data.temper = foe.data.temper.duplicate() as Temper
		foe.data.temper.parry_chance = 0.0
		foe.data.temper.parry_ready_chance = 0.0
		foe._wits.temper = foe.data.temper
	await _ticks(Enemy.SPAWN_TICKS + 10)
	for round_now: int in 1:
		for i: int in 24:
			if i % 12 == 0:
				Input.action_press(&"attack")
			else:
				Input.action_release(&"attack")
			await _ticks(1)
		await _ticks(105)


## The whole combo: the last blow throws it at the stones.
func _scene_thrown() -> void:
	_place(Vector2(HERO.x, -1.3))
	_see(0.95)
	_main.player.set_armed(true)
	var foe: Enemy = _call(Vector2(HERO.x, -3.1))
	foe.data.speed = 0.0
	foe.data.temper = foe.data.temper.duplicate() as Temper
	foe.data.temper.parry_chance = 0.0
	foe.data.temper.parry_ready_chance = 0.0
	foe._wits.temper = foe.data.temper
	await _ticks(Enemy.SPAWN_TICKS + 10)
	for i: int in 84:
		if i % 6 == 0:
			Input.action_press(&"attack")
		else:
			Input.action_release(&"attack")
		await _ticks(1)
	Input.action_release(&"attack")
	await _ticks(130)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame
