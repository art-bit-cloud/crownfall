extends Node
## The skins that are another body (GearSkin.BODIES), worn by who plays, in the small arena: on guard, from behind, running, in a blow and in
## each ability. Usage: tools/film.sh -- new_bodies <class or skin>     Pictures: build/captures/body_<class>.png, and one by one with _<n>

var _main: Main
var _camera: Camera3D
var _taken: Array[Image] = []


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	get_tree().create_timer(110.0).timeout.connect(get_tree().quit)
	Session.reset()
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	# The small room opens fast.
	var kingdom: Node = _main.get_node("World/Arena")
	var room: Arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	kingdom.get_parent().remove_child(kingdom)
	kingdom.free()
	room.name = "Arena"
	_main.get_node("World").add_child(room)
	room.spawns_waves = false
	_main.starts_in_menu = false
	add_child(_main)
	_camera = Camera3D.new()
	_camera.fov = 38.0
	_main.add_child(_camera)
	await get_tree().create_timer(1.0).timeout
	for layer: Node in _main.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).hide()
	var home: Vector3 = _main.player.global_position
	for name: StringName in GearSkin.BODIES:
		var skin: GearSkin = GearSkin.find(name)
		if OS.get_cmdline_user_args().size() > 1 and not OS.get_cmdline_user_args()[1] in [String(skin.hero), String(name)]:
			continue
		await _play_as(skin, home)
		_sheet(skin)
	get_tree().quit()


func _play_as(skin: GearSkin, home: Vector3) -> void:
	var player: Player = _main.player
	var hero: HeroClass = Session.find_class(String(skin.hero))
	Session.choose(hero)
	Session.wear_skin(ItemData.Slot.ARMOR, skin)
	player.global_position = home
	player.become(hero)
	# The light comes from one side only: who plays looks at it, and turns his back to it for the pictures from behind.
	_look(PI)
	player.set_armed(false)
	await _step(44)
	player.global_position = home
	await _wait(40)
	var shot: int = 0
	for armed: bool in [false, true]:
		player.set_armed(armed)
		await _wait(50)
		for behind: bool in [false, true]:
			player.visual.rotation.y += PI if behind else 0.0
			# What hangs takes a while to settle after the turn.
			await _wait(70 if behind else 4)
			await _shot(skin, shot, PI + 0.4 if behind else 0.4)
			player.visual.rotation.y -= PI if behind else 0.0
			shot += 1
	for behind: bool in [false, true]:
		_look(0.0 if behind else PI)
		player.global_position = home
		await _step(44)
		Input.action_press(&"move_forward")
		await _wait(7)
		await _shot(skin, shot, PI - 0.7 if behind else 0.7)
		Input.action_release(&"move_forward")
		await _wait(50)
		shot += 1
	_look(PI)
	for i: int in 6:
		player.global_position = home
		await _step(34 if i == 0 else 6)
		await _wait(20)
		var action: StringName = &"attack" if i < 2 else Player.SKILLS[i - 2]
		Input.action_press(action)
		await _wait(2)
		Input.action_release(action)
		await _wait(14 if i < 2 else 22)
		await _shot(skin, shot, 0.6)
		shot += 1
		await _wait(150 if i > 0 else 10)


func _look(yaw: float) -> void:
	(_main.get("camera_rig") as Node).set("_yaw", yaw)


func _step(ticks: int) -> void:
	Input.action_press(&"move_forward")
	await _wait(ticks)
	Input.action_release(&"move_forward")


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame


## All of them in one picture, with only the middle of each.
func _sheet(skin: GearSkin) -> void:
	var part: Rect2i = Rect2i(240, 0, 480, 540)
	var columns: int = 4
	var sheet: Image = Image.create(part.size.x * columns, part.size.y * ceili(float(_taken.size()) / columns), false, _taken[0].get_format())
	for i: int in _taken.size():
		sheet.blit_rect(_taken[i], part, Vector2i(i % columns, i / columns) * part.size)
	sheet.save_png("res://build/captures/body_%s.png" % skin.hero)
	_taken.clear()


## angle: from the front of the hero, to his left.
func _shot(skin: GearSkin, index: int, angle: float) -> void:
	var played: Camera3D = get_viewport().get_camera_3d()
	var feet: Vector3 = _main.player.global_position
	var ahead: Vector3 = -_main.player.visual.global_basis.z.normalized()
	_camera.global_position = feet + ahead.rotated(Vector3.UP, angle) * 3.7 + Vector3.UP * 1.35
	_camera.look_at(feet + Vector3.UP * 1.02)
	_camera.make_current()
	_camera.reset_physics_interpolation()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png("res://build/captures/body_%s_%02d.png" % [skin.hero, index])
	_taken.append(image)
	played.make_current()
