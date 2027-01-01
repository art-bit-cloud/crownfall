extends Node
## A class with the pieces of its sets mixed: every joint, still and in the middle of a clip.
## Usage: tools/film.sh -- kit_look <class> [clip] [share of it] [helm,chest,gloves ...]     0 is the eagle, 1 the steel, 2 the dragon.
## Picture: build/captures/kit_<class>_<clip>.png. By row, the mix; by column, front, back, and the head from four sides.

const SIDE: int = 400
## Turn of the hero, height of the camera, width of the picture.
const VIEWS: Array[Vector3] = [Vector3(0.35, 1.0, 2.3), Vector3(3.5, 1.0, 2.3), Vector3(0.0, 1.55, 0.85), Vector3(1.57, 1.55, 0.85), Vector3(3.14, 1.55, 0.85), Vector3(-0.6, 1.2, 0.95)]
const MIXES: Array[Vector3i] = [Vector3i(0, 0, 0), Vector3i(1, 0, 1), Vector3i(1, 1, 1), Vector3i(0, 1, 0), Vector3i(2, 1, 0), Vector3i(1, 2, 0)]


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	get_tree().create_timer(60.0).timeout.connect(get_tree().quit)
	var words: PackedStringArray = OS.get_cmdline_user_args()
	var hero: HeroClass = Session.find_class(words[1])
	var clip: StringName = StringName(words[2]) if words.size() > 2 else &"idle"
	var share: float = float(words[3]) if words.size() > 3 else 0.0
	var mixes: Array[Vector3i] = MIXES
	if words.size() > 4:
		mixes = []
		for word: String in words.slice(4):
			mixes.append(Vector3i(int(word.get_slice(",", 0)), int(word.get_slice(",", 1)), int(word.get_slice(",", 2))))
	var sheet: Image = Image.create(SIDE * VIEWS.size(), SIDE * mixes.size(), false, Image.FORMAT_RGBA8)
	for row: int in mixes.size():
		var shots: Array[Image] = await _shots(hero, clip, share, mixes[row])
		for column: int in shots.size():
			sheet.blit_rect(shots[column], Rect2i(0, 0, SIDE, SIDE), Vector2i(column, row) * SIDE)
	sheet.save_png("res://build/captures/kit_%s_%s.png" % [hero.id, clip])
	get_tree().quit()


func _shots(hero: HeroClass, clip: StringName, share: float, mix: Vector3i) -> Array[Image]:
	var world: World3D = World3D.new()
	var views: Array[SubViewport] = []
	for view_of: Vector3 in VIEWS:
		var view: SubViewport = SubViewport.new()
		view.size = Vector2i.ONE * SIDE
		view.world_3d = world
		view.msaa_3d = Viewport.MSAA_4X
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(view)
		var camera: Camera3D = Camera3D.new()
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = view_of.z
		camera.position = Vector3(0.0, view_of.y, 0.0) + Basis(Vector3.UP, view_of.x) * Vector3(0.0, 0.0, -5.0)
		camera.rotation.y = view_of.x + PI
		view.add_child(camera)
		views.append(view)
	var sky: WorldEnvironment = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.62, 0.36, 0.50)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.85, 0.88, 0.95)
	sky.environment.ambient_light_energy = 1.3
	views[0].add_child(sky)
	for light: Array in [[Vector3(-35, 140, 0), 2.6], [Vector3(-15, -50, 0), 2.0]]:
		var sun: DirectionalLight3D = DirectionalLight3D.new()
		sun.rotation_degrees = light[0]
		sun.light_energy = light[1]
		views[0].add_child(sun)
	var pieces: HeroSheet = Session.sheet(hero)
	pieces.armor_skin = null
	pieces.helm = _piece(ItemData.Slot.HELM, mix.x)
	pieces.armor = _piece(ItemData.Slot.ARMOR, mix.y)
	pieces.gloves = _piece(ItemData.Slot.GLOVES, mix.z)
	var visual: CharacterVisual = CharacterVisual.new()
	var body: Node = hero.model.instantiate()
	body.name = "Model"
	visual.add_child(body)
	views[0].add_child(visual)
	visual.show_sheet(pieces, hero)
	visual.hold(null)
	if share > 0.0:
		visual.hold_pose(clip, share)
	else:
		visual.play(clip)
	for i: int in 30:
		await get_tree().physics_frame
	for i: int in 3:
		await RenderingServer.frame_post_draw
	var shots: Array[Image] = []
	for view: SubViewport in views:
		var image: Image = view.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		shots.append(image)
	for view: SubViewport in views:
		view.queue_free()
	return shots


func _piece(slot: ItemData.Slot, armor_set: int) -> ItemInstance:
	return ItemInstance.make(Session.CATALOG.piece(armor_set, slot), Rarity.RARE, 1)
