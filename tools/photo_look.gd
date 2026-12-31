extends Node
## Pictures of the camera of the photos: the merchant, the lens, the group in each pose, the selfie, and the keys in the pause.
## Usage: tools/small.sh -s res://tools/play.gd -- photo_look [class] [--turma | --mundo --film] (--turma: only the photos)     Pictures: build/captures/photo_<name>.jpg

const FOLDER: String = "res://build/captures/"

var _main: Main


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(80.0).timeout.connect(get_tree().quit)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	Session.store.folder = "user://look_saves"
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await _wait(0.5)
	Session.reset()
	var chosen: Array = Session.CLASSES.filter(func(one: HeroClass) -> bool: return args.has(String(one.id)))
	Session.choose(chosen[0] if not chosen.is_empty() else Session.CLASSES[0])
	Session.campaign.fell(Campaign.FIRST_KING)
	Session.campaign.light(Campaign.FIRST_KING)
	var is_world: bool = args.has("--mundo")
	if not is_world:
		await _until(func() -> bool: return _main._menu_view != null and not _main._curtain.visible)
		_main._begin()
	await _until(func() -> bool: return _main.is_playing and not _main._is_moving and not _main._curtain.visible)
	print("ready ", Time.get_ticks_msec())
	var photo: PhotoCamera = _main.photo
	photo.folder = ProjectSettings.globalize_path(FOLDER)
	if args.has("--turma") or is_world:
		Session.has_camera = true
	else:
		_main._raise_camera()
		await _wait(0.4)
		await _shot("without")
		Session.add_gold(430)
		_main.player.respawn(_main.square.spot_point(&"merchant"))
		_main.camera_rig.look_to_open(-_main.square.spot_view(&"merchant"), Main.FIELD_PITCH)
		await _wait(0.8)
		_main._use_spot()
		await _wait(1.4)
		_main.market_screen.rows[-1].grab_focus()
		await _wait(0.2)
		await _shot("market")
		_main.market_screen.rows[-1].pressed.emit()
		await _wait(0.3)
		await _shot("bought")
		_main.screens.close_all()
		await _wait(0.8)
		_main._raise_camera()
		await _wait(1.0)
		await _shot("merchant")
		photo.close()
	if not is_world:
		_main.player.respawn(_main.square.spawn_point())
	else:
		var here: Vector3 = _main.player.global_position
		_main.player.respawn(_main.field.ground_point(here.x + 14.0, here.z))
		await _wait(0.5)
	if not args.has("--turma") and not is_world:
		_main.screens.open(_main.pause_menu)
		await _wait(0.4)
		await _shot("pause")
		_main.screens.close_all()
	await _wait(0.4)
	print("refusal ", photo.refusal())
	_main._raise_camera()
	photo.call_group()
	await _until(func() -> bool: return photo._called.is_empty())
	print("friends ", photo.friends().size())
	for i: int in 2 if is_world else 4:
		await _wait(0.9)
		await _shot("group_%d" % i)
		photo.next_pose()
	await _wait(0.9)
	photo.shoot()
	await _wait(1.0)
	await _shot("print")
	print("file ", photo.last_file.get_file())
	photo.turn_around()
	await _until(func() -> bool: return photo._called.is_empty())
	for i: int in 2 if is_world else 4:
		await _wait(0.9)
		await _shot("selfie_%d" % i)
		photo.next_pose()
	photo.close()
	await _wait(0.8)
	await _shot("after")
	photo.finish_saving()
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(done: Callable) -> void:
	while not done.call():
		await get_tree().process_frame


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(FOLDER + "photo_%s.jpg" % title, 0.9)
