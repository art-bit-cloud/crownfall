extends Node
## The square seen from above, as a person plays it: the wheel, clicks on the ground, on the merchant, on the mirror and on the portal.
## Usage: godot --path . --windowed --resolution 1920x1080 [--write-movie build/x.avi] --fixed-fps 60 -s res://tools/play.gd -- overhead_film <tag> --film

const FOLDER: String = "user://overhead_saves"

const FILM_DEVICE: int = 77

var _main: Main
var _tag: String
var _shot: int = 0
var _pointer: Sprite2D
var _at: Vector2


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_tag = OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.store.folder = FOLDER
	Session.reset()
	get_tree().root.set_flag(Window.FLAG_NO_FOCUS, true)
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	_make_pointer()
	await _wait(1.0)
	_main._begin_new(Session.CLASSES[0], BodyLook.new())
	await _until(func() -> bool: return _main.is_in_square and not _main._curtain.visible)
	await _wait(1.2)
	for i: int in 12:
		if _main.overhead.is_on:
			break
		await _wheel(MOUSE_BUTTON_WHEEL_DOWN)
		await _wait(0.12)
	await _wait(1.4)
	_pointer.show()
	await _take("above")
	await _point(_main.square.to_global(Vector3(-6.0, 0.0, 12.0)))
	await _click()
	await _wait(1.0)
	await _take("walk")
	await _arrive()
	await _point(_center(&"merchant"))
	await _wait(0.5)
	await _take("merchant_hover")
	await _click()
	await _arrive()
	await _wait(0.8)
	await _take("merchant")
	for id: StringName in [&"board", &"forge"] as Array[StringName]:
		await _point(_center(id))
		await _wait(0.4)
		await _take(id)
		await _click()
		await _arrive()
		await _wait(0.4)
	await _point(_center(&"mirror"))
	await _wait(0.4)
	await _take("mirror_hover")
	await _click()
	await _until(func() -> bool: return _main._is_dressing)
	_pointer.hide()
	await _wait(1.5)
	await _take("mirror")
	_main.screens.close_all()
	await _wait(0.8)
	_pointer.show()
	await _point(_center(&"portal"))
	await _wait(0.5)
	await _take("portal_hover")
	await _click()
	await _until(func() -> bool: return _main._is_moving)
	_pointer.hide()
	await _until(func() -> bool: return not _main.is_in_square and _main.is_playing and not _main._is_moving)
	await _wait(1.2)
	await _take("hunt")
	get_tree().quit()


func _center(id: StringName) -> Vector3:
	return _main.overhead._boxes[id].get_center()


## The pointer of the system is not in the film: this one goes where it would be.
func _make_pointer() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_pointer = Sprite2D.new()
	_pointer.centered = false
	_pointer.offset = -Main.POINTER_TIP
	_pointer.hide()
	layer.add_child(_pointer)
	_at = get_tree().root.get_visible_rect().size * 0.5


## Keys and clicks of whoever is at the computer would walk the hero away: they are told and kept out.
func _input(event: InputEvent) -> void:
	if event.device == FILM_DEVICE:
		return
	if not event is InputEventMouseMotion:
		print("OUTSIDE %s" % event.as_text())
	get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if _pointer != null:
		_pointer.position = _at
		var over: bool = _main != null and _main.overhead.hovered != &""
		_pointer.texture = Main.POINTER_USE if over else Main.POINTER


func _point(place: Vector3) -> void:
	var inside: Rect2 = get_tree().root.get_visible_rect().grow(-120.0)
	for i: int in 400:
		var there: Vector2 = _main.camera.unproject_position(place)
		if inside.has_point(there):
			break
		# To the border of the picture, and the view slides.
		var all: Vector2 = get_tree().root.get_visible_rect().size
		_at = _at.move_toward(Vector2(4.0 if there.x < 120.0 else all.x - 4.0 if there.x > all.x - 120.0 else _at.x, 4.0 if there.y < 120.0 else all.y - 4.0 if there.y > all.y - 120.0 else _at.y), 45.0)
		_move()
		await get_tree().physics_frame
	var from: Vector2 = _at
	for i: int in 36:
		var goal: Vector2 = _main.camera.unproject_position(place).clamp(Vector2(20, 20), get_tree().root.get_visible_rect().size - Vector2(40, 40))
		_at = from.lerp(goal, smoothstep(0.0, 1.0, (i + 1) / 36.0))
		_move()
		await get_tree().physics_frame


func _move() -> void:
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.device = FILM_DEVICE
	move.position = _at
	move.global_position = _at
	get_tree().root.push_input(move, true)


func _button(which: MouseButton, is_pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.device = FILM_DEVICE
	event.button_index = which
	event.pressed = is_pressed
	event.position = _at
	event.global_position = _at
	get_tree().root.push_input(event, true)


func _wheel(which: MouseButton) -> void:
	_button(which, true)
	await get_tree().physics_frame
	_button(which, false)


func _click() -> void:
	await _wheel(MOUSE_BUTTON_LEFT)


func _arrive() -> void:
	await _wait(0.1)
	await _until(func() -> bool: return not _main.overhead.is_walking())
	print("AT %s near %s" % [_main.square.to_local(_main.player.global_position), _main._near])


func _wait(seconds: float) -> void:
	for i: int in roundi(seconds * 60.0):
		await get_tree().physics_frame


func _until(done: Callable) -> void:
	for i: int in 900:
		if done.call():
			return
		await get_tree().physics_frame
	push_error("the film got stuck")
	print("STUCK at %s in_square=%s moving=%s wanted=%s hovered=%s hand=%s focus=%s" % [_main.player.global_position, _main.is_in_square, _main._is_moving, _main.overhead.wanted(), _main.overhead.hovered, _main.player.input.is_walking_by_hand(), get_tree().root.has_focus()])


func _take(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_jpg("res://build/captures/overhead_%s_%02d_%s.jpg" % [_tag, _shot, title], 0.9)
	_shot += 1
