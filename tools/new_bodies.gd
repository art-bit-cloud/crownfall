extends Node
## The skins that are another body (GearSkin.BODIES), worn by who plays, in the small arena: on guard, from behind, running, in a blow and in
## each ability. Usage: tools/film.sh -- new_bodies [class]     Pictures: build/captures/body_<class>.png, and one by one with _<n>

const SKILLS: Array[StringName] = [&"skill", &"skill_2", &"skill_3", &"skill_4"]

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
		if OS.get_cmdline_user_args().size() > 1 and String(skin.hero) != OS.get_cmdline_user_args()[1]:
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
	player.set_armed(false)
	await _wait(40)
	var shot: int = 0
	for angle: float in [0.45, PI + 0.35]:
		await _shot(skin, shot, angle)
		shot += 1
	player.set_armed(true)
	await _wait(40)
	for angle: float in [0.45, PI - 0.6]:
		await _shot(skin, shot, angle)
		shot += 1
	Input.action_press(&"move_forward")
	for ticks: int in [40, 14]:
		await _wait(ticks)
		await _shot(skin, shot, 2.4 if ticks == 40 else 0.6)
		shot += 1
	Input.action_release(&"move_forward")
	await _wait(50)
	for i: int in 5:
		player.global_position = home
		if i == 0:
			Input.action_press(&"attack")
			await _wait(2)
			Input.action_release(&"attack")
		else:
			player.visual.play(SKILLS[i - 1] if player.visual.has_clip(SKILLS[i - 1]) else &"spin", 60)
		await _wait(16 if i == 0 else 26)
		await _shot(skin, shot, 0.6)
		shot += 1
		await _wait(50)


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
