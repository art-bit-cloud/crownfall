extends SceneTree
## Films the hero doing the same moves from the same angles, to compare animations before and after a change.
## godot_console --path . --windowed --resolution 960x1080 --write-movie out.avi --fixed-fps 60 -s res://tools/film_moves.gd -- "ANTES" [blows] [game: the second view is the camera of the game]

const START: Vector3 = Vector3(-30.5, 2.6, 2.5)
const VIEW: Vector2i = Vector2i(960, 540)

## Not typed by class: a script of the main loop is compiled before the autoloads exist.
var _main: Node
var _hero: Node3D
var _side: Camera3D
var _back: Camera3D
var _tick: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _view(at: int) -> Camera3D:
	var box: SubViewportContainer = SubViewportContainer.new()
	box.position = Vector2(0, at)
	box.size = VIEW
	var view: SubViewport = SubViewport.new()
	view.size = VIEW
	view.world_3d = root.world_3d
	view.msaa_3d = Viewport.MSAA_4X
	box.add_child(view)
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 50
	layer.add_child(box)
	root.add_child(layer)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 38.0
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


## The direction is a yaw of the view and the push goes from 0 to 1.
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


func _aim() -> void:
	if _hero == null:
		return
	var at: Vector3 = _hero.get_global_transform_interpolated().origin
	_side.look_at_from_position(at + Vector3(-0.4, 1.25, 4.6), at + Vector3(0.0, 1.02, 0.0))
	if OS.get_cmdline_user_args().has("game"):
		var eye: Camera3D = _main.get("camera") as Camera3D
		_back.global_transform = eye.global_transform
		_back.fov = eye.fov * 0.7
		return
	_back.look_at_from_position(at + Vector3(3.6, 2.1, -2.7), at + Vector3(0.0, 1.0, 0.0))


func _stance() -> void:
	_hero.call("_toggle_stance")


func _run() -> void:
	seed(5)
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.get_node("World/Arena").set("spawns_waves", false)
	_main.set("starts_in_menu", false)
	root.add_child(_main)
	(_main.get_node("GUI") as CanvasLayer).visible = false
	_side = _view(0)
	_back = _view(540)
	root.disable_3d = true
	_title(OS.get_cmdline_user_args()[0])
	process_frame.connect(_aim)
	_hero = _main.get("player") as Node3D
	_hero.global_position = START
	_hero.reset_physics_interpolation()
	(_hero.get("visual") as Node3D).rotation.y = ViewMath.facing_yaw(Vector3.LEFT)
	await _go(30)
	if _hero.get("is_armed"):
		_stance()
		await _go(40)
	print("FILM_START ", _tick)
	if OS.get_cmdline_user_args().has("blows"):
		await _blows()
	else:
		await _moves()
	print("FILM_END ", _tick)
	quit()


func _moves() -> void:
	await _go(210)
	await _go(130, 90.0, 0.35)
	await _go(110, 90.0, 1.0)
	await _go(70, 90.0)
	_stance()
	await _go(230, 90.0)
	await _go(130, -90.0, 0.35)
	await _go(110, -90.0, 1.0)
	await _go(80, -90.0)


func _tap(action: StringName) -> void:
	for is_pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = is_pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		if is_pressed:
			await _go(1)


func _state(id: int) -> void:
	print("FILM_STATE ", id, " ", _tick)
	_hero.call("_change_state", id)


## Three blows, spin, blow out of a run, roll out of a run and from standing, a hit taken and the fall.
func _blows() -> void:
	_stance()
	await _go(60)
	for blow: int in 3:
		print("FILM_BLOW ", _tick)
		await _tap(&"attack")
		await _go(19 if blow < 2 else 60)
	print("FILM_SPIN ", _tick)
	await _tap(&"spin")
	await _go(70)
	await _go(45, 90.0, 1.0)
	print("FILM_RUN_BLOW ", _tick)
	await _tap(&"attack")
	await _go(50, 90.0, 1.0)
	print("FILM_ROLL ", _tick)
	await _tap(&"dodge")
	await _go(60, 90.0, 1.0)
	await _go(50, 90.0)
	await _go(30, -90.0, 1.0)
	await _go(50, -90.0)
	await _tap(&"dodge")
	await _go(70, -90.0)
	_stance()
	await _go(60, -90.0)
	_stance()
	await _go(60, -90.0)
	_state(3)
	await _go(90, -90.0)
	_state(4)
	await _go(80, -90.0)
