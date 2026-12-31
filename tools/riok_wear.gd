extends Node
## The Riok in the choice of class, and with everything that he may wear: armors, hat, wings and the prize of the mages.
## Usage: tools/film.sh -- riok_wear     Pictures: build/captures/riok_wear_<n>.jpg

var _main: Main


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	Session.store.folder = "user://film_saves"
	Session.is_saving = false
	Session.reset()
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await _wait(1.5)
	_main._ask_new_game()
	await _wait(0.6)
	_main.class_screen._options[-1].grab_focus()
	await _wait(1.6)
	await _take("choice")
	_main.queue_free()
	await _wait(0.3)
	var riok: HeroClass = Session.find_class("riok")
	Session.gifts = [MageErrand.HAT, MageErrand.JOINT]
	Session.choose(riok)
	for skin: GearSkin in GearSkin.of(riok, ItemData.Slot.ARMOR):
		await _show(skin, null, false, false, String(skin.id))
	for pair: GearData in Session.GEAR.of_kind(GearData.Kind.WINGS):
		await _show(null, pair, false, false, String(pair.id))
	await _show(null, null, true, true, "gifts")
	get_tree().quit()


func _show(skin: GearSkin, wings: GearData, has_hat: bool, has_joint: bool, tag: String) -> void:
	var room: Node3D = Node3D.new()
	get_tree().root.add_child(room)
	var sky: WorldEnvironment = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.16, 0.17, 0.20)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	sky.environment.ambient_light_energy = 0.8
	room.add_child(sky)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30, 25, 0)
	sun.light_energy = 1.6
	room.add_child(sun)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.2
	camera.position = Vector3(0, 1.35, 6)
	room.add_child(camera)
	camera.make_current()
	for turn: int in 3:
		var visual: CharacterVisual = CharacterVisual.new()
		var body: Node = Session.hero.model.instantiate()
		body.name = "Model"
		visual.add_child(body)
		room.add_child(visual)
		var sheet: HeroSheet = Session.sheet(Session.hero)
		if skin != null:
			sheet.put_on(ItemData.Slot.ARMOR, skin)
		visual.show_sheet(sheet, Session.hero)
		if wings != null:
			visual.wear_wings(wings, Session.hero.id, false)
		if has_hat:
			visual.wear_hat(Session.GEAR.find(&"mage_hat"), Session.hero.id)
		if has_joint:
			visual.hold_gear(Session.GEAR.find(&"joint_fists"), Session.hero.id, 0, false)
		visual.play(&"idle")
		visual.position.x = (turn - 1) * 1.9
		visual.rotation.y = PI + [0.35, PI / 2.0, PI + 0.3][turn]
	await _wait(0.6)
	await _take(tag)
	room.queue_free()
	await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _take(tag: String) -> void:
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_jpg("res://build/captures/riok_wear_%s.jpg" % tag)
