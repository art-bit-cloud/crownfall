extends Node
## A mantle on the bodies that have one, with the chest of each of the two first sets: at rest, running and striking, from the front and from behind.
## Usage: tools/film.sh -- mantle_look <winter | crow | royal> [class]    Picture: build/captures/mantle_<name>.png

const SIZE: Vector2i = Vector2i(330, 330)
## Turn of the camera, clip and how far along it. Each clip is played, so that the hair and the capes move too.
const SHOTS: Array[Array] = [[15.0, &"idle", 0.9], [195.0, &"idle", 0.9], [235.0, &"run", 0.9], [160.0, &"run", 0.5], [25.0, &"attack_2", 0.45], [200.0, &"attack_2", 0.45], [25.0, &"skill_2", 0.45], [200.0, &"skill_2", 0.55]]

var _sheet: Image = Image.create(SIZE.x * SHOTS.size(), SIZE.y * 4, false, Image.FORMAT_RGBA8)
var _cell: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_tree().create_timer(160.0).timeout.connect(get_tree().quit)
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	var args: PackedStringArray = OS.get_cmdline_user_args()
	Session.inventory.equipped[ItemData.Slot.MANTLE] = ItemInstance.make(Session.CATALOG.find(StringName("mantle_" + args[1])), 0, 1)
	for hero: HeroClass in Session.CLASSES:
		if args.size() < 3 or args[2].begins_with("--") or hero.id == StringName(args[2]):
			for chest: int in 2:
				await _show(hero, chest)
	_sheet.save_png("res://build/captures/mantle_%s.png" % args[1])
	get_tree().quit()


func _show(hero: HeroClass, chest: int) -> void:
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
	for slot: ItemData.Slot in ItemData.PIECES:
		Session.inventory.equipped[slot] = ItemInstance.make(Session.CATALOG.piece(chest, slot), Rarity.RARE, 1)
	if not Session.sheet(hero).has_mantle():
		view.queue_free()
		return
	var visual: CharacterVisual = CharacterVisual.new()
	var body: Node = hero.model.instantiate()
	body.name = "Model"
	visual.add_child(body)
	view.add_child(visual)
	var before: int = Time.get_ticks_usec()
	visual.show_sheet(Session.sheet(hero), hero)
	print("LOOK %s %d: %.0f ms to dress" % [hero.id, chest, (Time.get_ticks_usec() - before) / 1000.0])
	for shot: Array in SHOTS:
		visual.play(shot[1], 0, 0.0)
		var clip: AnimationPlayer = visual.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		for i: int in 200:
			if clip.current_animation == "" or clip.current_animation_position >= clip.current_animation_length * shot[2]:
				break
			await get_tree().process_frame
		clip.pause()
		var skeleton: Skeleton3D = visual.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var middle: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(&"spine")).origin + Vector3.UP * 0.12
		var from: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(shot[0])) + Vector3.UP * 0.15
		camera.look_at_from_position(middle + from.normalized() * 0.80 / tan(deg_to_rad(12.0)), middle)
		for i: int in 4:
			await RenderingServer.frame_post_draw
		var picture: Image = view.get_texture().get_image()
		picture.convert(Image.FORMAT_RGBA8)
		picture.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
		_sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, SIZE), Vector2i(_cell % SHOTS.size(), _cell / SHOTS.size()) * SIZE)
		_cell += 1
	view.queue_free()
