extends SceneTree
## Films a class (the Guerreiro if none is asked) through the camera of the game (left) and from ahead (right).
## godot_console --path . --windowed --resolution 1280x720 --write-movie out.avi --fixed-fps 60 -s res://tools/greatsword_film.gd -- "ANTES" [stills] [dress=res://assets/models/set_lava.glb] [class=2]
## stills: saves a picture of both views each 2 ticks of the blows and each 6 of the steps in build/captures/gs_*.png.

const START: Vector3 = Vector3(-30.5, 2.6, 2.5)

## Not typed by class: a script of the main loop is compiled before the autoloads exist.
var _main: Node
var _hero: Node3D
var _game: Camera3D
var _front: Camera3D
var _side: float = 1.0
var _shot: int = 0
var _every: int = 0
var _tick: int = 0
var _name: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _view(at: int, wide: int) -> Camera3D:
	var box: SubViewportContainer = SubViewportContainer.new()
	box.position = Vector2(at, 0)
	box.size = Vector2(wide, 1080)
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(wide, 1080)
	view.world_3d = root.world_3d
	view.msaa_3d = Viewport.MSAA_4X
	box.add_child(view)
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 50
	layer.add_child(box)
	root.add_child(layer)
	var camera: Camera3D = Camera3D.new()
	view.add_child(camera)
	camera.make_current()
	return camera


func _title(text: String) -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 60
	var label: Label = Label.new()
	label.text = text
	label.position = Vector2(24, 16)
	label.add_theme_font_size_override(&"font_size", 40)
	label.add_theme_constant_override(&"outline_size", 10)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(label)
	root.add_child(layer)


func _aim() -> void:
	if _hero == null:
		return
	var eye: Camera3D = _main.get("camera") as Camera3D
	_game.global_transform = eye.global_transform
	_game.fov = eye.fov * 0.72
	var at: Vector3 = _hero.get_global_transform_interpolated().origin
	var ahead: Vector3 = -(_hero.get("visual") as Node3D).global_basis.z
	var right: Vector3 = ahead.cross(Vector3.UP)
	_front.fov = 40.0
	_front.look_at_from_position(at + ahead * 4.6 + right * 2.2 * _side + Vector3.UP * 1.7, at + Vector3.UP * 1.15)


func _go(ticks: int, yaw: float = 90.0, push: float = 0.0) -> void:
	for i: int in ticks:
		paused = false
		(_main.get("camera_rig") as Node).set("_yaw", deg_to_rad(yaw))
		if push > 0.0:
			Input.action_press(&"move_forward", push)
		else:
			Input.action_release(&"move_forward")
		await physics_frame
		_tick += 1
		if _every > 0 and _tick % _every == 0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://build/captures/gs_%s_%02d.png" % [_name, _shot])
			_shot += 1


func _part(name: String, every: int, stills: bool) -> void:
	_name = name
	_shot = 0
	_tick = 0
	_every = every if stills else 0


func _tap(action: StringName) -> void:
	for is_pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = is_pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		if is_pressed:
			await _go(1)


func _run() -> void:
	seed(5)
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.get_node("World/Arena").set("spawns_waves", false)
	_main.set("starts_in_menu", false)
	root.add_child(_main)
	(_main.get_node("GUI") as CanvasLayer).visible = false
	var stills: bool = OS.get_cmdline_user_args().has("stills")
	_game = _view(0, 1160)
	_front = _view(1160, 760)
	root.disable_3d = true
	_title(OS.get_cmdline_user_args()[0])
	process_frame.connect(_aim)
	_hero = _main.get("player") as Node3D
	_hero.global_position = START
	_hero.reset_physics_interpolation()
	(_hero.get("visual") as Node3D).rotation.y = PI / 2.0
	await _go(20)
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("dress="):
			(_hero.get("visual") as Node3D).call("dress", option.trim_prefix("dress="))
		elif option.begins_with("class="):
			_hero.call("become", root.get_node("Session").get("CLASSES")[int(option.trim_prefix("class="))])
			await _go(10)
	if not _hero.get("is_armed"):
		_hero.call("_toggle_stance")
	await _go(60)
	_part("idle", 20, stills)
	await _go(60)
	_part("walk", 7, stills)
	await _go(110, 90.0, 0.3)
	_part("run", 5, stills)
	await _go(100, 90.0, 1.0)
	_part("stop", 4, stills)
	await _go(50)
	_every = 0
	await _go(20)
	# Back along the same way, to see it from the other side.
	_side = -1.0
	await _go(60, -90.0, 0.3)
	await _go(80, -90.0, 1.0)
	await _go(50, -90.0)
	for turn: int in 2:
		_side = 1.0 if turn == 0 else -1.0
		_part("blows%d" % turn, 2, stills)
		for blow: int in 3:
			await _tap(&"attack")
			await _go(19 if blow < 2 else 50, -90.0)
		_every = 0
		await _go(30, -90.0)
	_part("single", 2, stills)
	await _tap(&"attack")
	await _go(40, -90.0)
	_every = 0
	await _go(20, -90.0)
	_part("dash", 2, stills)
	await _go(30, 90.0, 1.0)
	await _tap(&"attack")
	await _go(45, 90.0)
	quit()
