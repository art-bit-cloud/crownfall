extends Node
## The hat of the mages over each helm of the warrior, over his bare head and over the other classes, from three sides.
## Usage: tools/film.sh -- hat_look <tag> [id of another one, as jester_mask] [mix: the other classes with the helm of one set and the chest of another]    Picture: build/captures/hat_<tag>.png

const SIZE: Vector2i = Vector2i(230, 230)
const TURNS: Array[float] = [15.0, 95.0, 200.0]

var _sheet: Image = Image.create(SIZE.x * 9, SIZE.y * 5, false, Image.FORMAT_RGBA8)
var _cell: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_tree().create_timer(100.0).timeout.connect(get_tree().quit)
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	var args: PackedStringArray = OS.get_cmdline_user_args()
	Session.hat = Session.GEAR.find(StringName(args[2]) if args.size() > 2 and not args[2].begins_with("--") else &"mage_hat")
	Session.gifts = [Session.hat.gift]
	var warrior: HeroClass = Session.find_class("warrior")
	if "mix" in args:
		for chest: int in 2:
			for hero: HeroClass in Session.CLASSES:
				if BodyKits.has(hero.id):
					for slot: ItemData.Slot in ItemData.PIECES:
						Session.inventory.equipped[slot] = ItemInstance.make(Session.CATALOG.piece(chest if slot == ItemData.Slot.ARMOR else 1 - chest, slot), Rarity.RARE, 1)
					await _show(hero, -1, &"male", true)
		_sheet.save_png("res://build/captures/hat_%s.png" % args[1])
		get_tree().quit()
		return
	for look: int in [-1, Rarity.RARE, Rarity.EPIC]:
		for sex: StringName in [&"male", &"female"]:
			await _show(warrior, look, sex, true)
	for sex: StringName in [&"male", &"female"]:
		await _show(warrior, -1, sex, false)
	for hero: HeroClass in Session.CLASSES:
		if hero != warrior:
			await _show(hero, -1, &"male", true)
	_sheet.save_png("res://build/captures/hat_%s.png" % OS.get_cmdline_user_args()[1])
	get_tree().quit()


func _show(hero: HeroClass, look: int, sex: StringName, helm: bool) -> void:
	var view: SubViewport = SubViewport.new()
	view.size = SIZE * 2
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var air: WorldEnvironment = WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color(0.075, 0.08, 0.095)
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color(0.62, 0.70, 0.85)
	air.environment.ambient_light_energy = 0.55
	air.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	air.environment.glow_enabled = true
	view.add_child(air)
	for light: Array in [[Vector3(-32, 158, 0), Color(1.0, 0.90, 0.76), 2.4], [Vector3(-18, -35, 0), Color(0.55, 0.70, 1.0), 2.0]]:
		var sun: DirectionalLight3D = DirectionalLight3D.new()
		sun.rotation_degrees = light[0]
		sun.light_color = light[1]
		sun.light_energy = light[2]
		sun.shadow_enabled = light[2] > 2.1
		view.add_child(sun)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 24.0
	view.add_child(camera)
	var visual: CharacterVisual = CharacterVisual.new()
	var body: Node = hero.model.instantiate()
	body.name = "Model"
	visual.add_child(body)
	view.add_child(visual)
	var sheet: HeroSheet = Session.sheet(hero)
	sheet.body_look.sex = sex
	sheet.body_look.shows_helm = helm
	visual.show_sheet(sheet, hero)
	visual.wear(look)
	visual.play(&"idle", 0, 0.0)
	for turn: float in TURNS:
		var middle: Vector3 = Vector3(0.0, 1.68, 0.0) if Session.hat.is_mask else Vector3(0.0, 1.78, 0.0)
		var from: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(turn)) + Vector3.UP * 0.08
		camera.look_at_from_position(middle + from.normalized() * (0.26 if Session.hat.is_mask else 0.5) / tan(deg_to_rad(12.0)), middle)
		for i: int in 12:
			await RenderingServer.frame_post_draw
		var picture: Image = view.get_texture().get_image()
		picture.convert(Image.FORMAT_RGBA8)
		picture.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
		_sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, SIZE), Vector2i(_cell % 9, _cell / 9) * SIZE)
		_cell += 1
	view.queue_free()
