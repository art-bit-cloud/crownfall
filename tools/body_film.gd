extends SceneTree
## Films the choice of the looks and two heroes walking, running and fighting: the camera of the game with a close view in the corner.
## Usage: godot --path . --windowed --resolution 1280x720 --write-movie out.avi --fixed-fps 30 -s res://tools/body_film.gd
## With "dodge" after --: only pictures of the dodge, with the camera of the game.

const FOLDER: String = "user://shots_saves"
const LOOKS: Array[Array] = [
	[&"male", &"braid", &"none", -1], [&"female", &"braid", &"none", -1], [&"female", &"ponytail", &"none", -1], [&"female", &"loose", &"none", 2],
	[&"female", &"mohawk", &"bone", 2], [&"male", &"short", &"bone", 2], [&"male", &"mohawk", &"iron", 3], [&"male", &"ponytail", &"scarf", 3],
	[&"female", &"braid", &"scarf", 3]]

## Not typed by class: a script of the main loop is compiled before the autoloads exist.
var _main: Node
var _hero: Node3D
var _close: Camera3D
var _corner: CanvasLayer


func _initialize() -> void:
	_run.call_deferred()


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await physics_frame


func _tap(action: StringName) -> void:
	for is_pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = is_pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		if is_pressed:
			await _wait(1)


func _aim() -> void:
	if _close == null or not _corner.visible:
		return
	var at: Vector3 = _hero.get_global_transform_interpolated().origin
	var ahead: Vector3 = -(_hero.get("visual") as Node3D).global_basis.z
	_close.look_at_from_position(at + ahead * 2.9 + ahead.cross(Vector3.UP) * 1.3 + Vector3.UP * 1.75, at + Vector3.UP * 1.25)


func _make_corner() -> void:
	_corner = CanvasLayer.new()
	_corner.layer = 60
	var box: SubViewportContainer = SubViewportContainer.new()
	box.stretch = true
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	box.offset_left = -640
	box.offset_right = -20
	box.offset_top = -330
	box.offset_bottom = 330
	var view: SubViewport = SubViewport.new()
	view.world_3d = root.world_3d
	view.msaa_3d = Viewport.MSAA_4X
	box.add_child(view)
	_corner.add_child(box)
	root.add_child(_corner)
	_close = Camera3D.new()
	_close.fov = 42.0
	view.add_child(_close)
	_close.make_current()
	_corner.visible = false


func _fight(look: BodyLook, rarity: int) -> void:
	_hero.call("try_look", look, rarity)
	if _hero.get("is_armed"):
		_hero.call("_toggle_stance")
	await _wait(50)
	Input.action_press(&"move_forward", 0.3)
	await _wait(90)
	Input.action_press(&"move_forward", 1.0)
	await _wait(100)
	await _tap(&"dodge")
	await _wait(50)
	Input.action_release(&"move_forward")
	var facing: Vector3 = _hero.call("get_facing")
	for side: float in [-1.4, 0.0, 1.4]:
		_main.get("arena").call("spawn_enemy", _hero.global_position + facing * 3.2 + facing.cross(Vector3.UP) * side, load("res://scenes/enemies/thief.tscn"))
	await _wait(50)
	for round: int in 3:
		for blow: int in 3:
			await _tap(&"attack")
			await _wait(20 if blow < 2 else 44)
	await _tap(&"spin")
	await _wait(80)


func _run() -> void:
	create_timer(400.0).timeout.connect(quit)
	seed(5)
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	var session: Node = root.get_node("Session")
	session.get("store").folder = FOLDER
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.begins_in_field = false
	root.add_child(_main)
	process_frame.connect(_aim)
	_make_corner()
	await _wait(60)
	_hero = _main.get("player") as Node3D
	var only_dodge: bool = OS.get_cmdline_user_args().has("dodge")
	var warrior: Resource = session.get("CLASSES")[0]
	if not only_dodge:
		_main.call("_ask_new_game")
		await _wait(10)
		_main.call("_on_new_class", warrior)
		var screen: Node = _main.get("body_screen")
		for words: Array in LOOKS:
			screen.set("_look", BodyLook.make(words[0], words[1], false, words[2]))
			screen.set("_rarity", words[3])
			screen.call("_show")
			await _wait(66)
	_main.get("arena").set("spawns_waves", false)
	_main.call("_begin_new", warrior, BodyLook.make(BodyLook.FEMALE, &"braid", false))
	await _wait(140)
	_main.get("camera_rig").call("look_to", _hero.call("get_facing"))
	if only_dodge:
		await _dodge()
	else:
		_corner.visible = true
		await _fight(BodyLook.make(BodyLook.FEMALE, &"braid", false), -1)
		await _fight(BodyLook.make(BodyLook.MALE, &"mohawk", false, &"iron"), 3)
	quit()


func _dodge() -> void:
	_hero.call("try_look", BodyLook.make(BodyLook.MALE, &"short", false), 3)
	Input.action_press(&"move_forward", 1.0)
	await _wait(60)
	_tap(&"dodge")
	for i: int in 12:
		await _wait(2)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/captures/dodge_%02d.png" % i)
	Input.action_release(&"move_forward")
