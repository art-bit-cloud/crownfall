extends Node
## Draws the picture of each skin (scripts/gear/gear_skin.gd) from its own model: the bust for an armor and the blade for a sword.
## The ones of an equipment use the picture of tools/gear_icons.gd.
## Also the pieces of the sets, one by one: assets/icons/pieces/ has the ones of the warrior, and a folder for each other class.
## Usage: tools/film.sh -- skin_icons [part of the name | pieces [class | classes]]     Then import the project again.

const SIZE: int = 512
const FOLDER: String = "res://assets/icons/skins/"
const PIECES: String = "res://assets/icons/pieces/"
## What of the body each slot shows.
const SHOWN: Dictionary[int, Array] = {ItemData.Slot.HELM: ["SetHelm"], ItemData.Slot.ARMOR: ["SetChest"], ItemData.Slot.GLOVES: ["SetArms", "SetHands"]}

var _wanted: String = ""


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	_wanted = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""
	if _wanted == "pieces":
		var asked: String = OS.get_cmdline_user_args()[2] if OS.get_cmdline_user_args().size() > 2 else ""
		for hero: HeroClass in Session.CLASSES:
			var is_first: bool = hero == Session.CLASSES[0]
			if (not is_first and not BodyKits.has(hero.id)) or (asked == "classes" and is_first) or (asked != "classes" and asked != ("" if is_first else String(hero.id))):
				continue
			DirAccess.make_dir_recursive_absolute(PIECES + ("" if is_first else String(hero.id)))
			for item: ItemData in Session.CATALOG.items:
				if item.armor_set >= 0:
					await _draw_piece(item, hero)
		get_tree().quit()
		return
	for hero: HeroClass in Session.CLASSES:
		for skin: GearSkin in GearSkin.of(hero, ItemData.Slot.ARMOR) + GearSkin.of(hero, ItemData.Slot.WEAPON):
			if skin.gear_id == &"" and (_wanted == "" or _wanted in String(skin.id)):
				await _draw(hero, skin)
	get_tree().quit()


func _draw(hero: HeroClass, skin: GearSkin) -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i.ONE * SIZE
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(camera)
	var is_blade: bool = skin.item_scene() != null
	if is_blade:
		var pivot: Node3D = Node3D.new()
		view.add_child(pivot)
		pivot.add_child(skin.item_scene().instantiate())
		pivot.basis = Basis(Vector3.BACK, 0.75) * Basis(Vector3.UP, 0.25) * Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0))
		var box: AABB = _box(pivot)
		camera.size = maxf(box.size.x, box.size.y) * 1.04
		camera.position = box.get_center() + Vector3.BACK * 5.0
	else:
		var visual: CharacterVisual = CharacterVisual.new()
		var body: Node = (load(skin.body_path) as PackedScene if skin.body_path != "" else hero.model).instantiate()
		body.name = "Model"
		visual.add_child(body)
		view.add_child(visual)
		var sheet: HeroSheet = Session.sheet(hero)
		sheet.put_on(skin.slot, skin)
		visual.show_sheet(sheet, hero)
		visual.hold(null)
		visual.play(&"relax" if visual.has_clip(&"relax") else &"idle")
		visual.rotation.y = PI + 0.35
		# The hands of the fighter are the picture of the bare hands, and the bust is the one of an armor.
		var is_hands: bool = skin.slot == ItemData.Slot.WEAPON
		camera.size = 0.42 if is_hands else 1.0
		for i: int in 30:
			await get_tree().physics_frame
		var top: Vector3 = visual.skeleton().global_transform * visual.skeleton().get_bone_global_pose(visual.skeleton().find_bone("hand_r" if is_hands else "head")).origin
		camera.position = Vector3(top.x if is_hands else 0.0, top.y - (0.0 if is_hands else 0.17), 5.0)
	_light(view)
	for i: int in 6:
		await RenderingServer.frame_post_draw
	var image: Image = view.get_texture().get_image()
	if is_blade:
		var used: Rect2i = image.get_used_rect()
		var side: int = maxi(used.size.x, used.size.y) + 16
		var square: Image = Image.create(side, side, false, image.get_format())
		square.blit_rect(image, used, (Vector2i.ONE * side - used.size) / 2)
		image = square
	image.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	image.save_png("%s%s.png" % [FOLDER, skin.id])
	view.queue_free()


func _draw_piece(item: ItemData, hero: HeroClass) -> void:
	var view: SubViewport = _view()
	var camera: Camera3D = view.get_camera_3d()
	var visual: CharacterVisual = CharacterVisual.new()
	var body: Node = hero.model.instantiate()
	body.name = "Model"
	visual.add_child(body)
	view.add_child(visual)
	if BodyKits.has(hero.id):
		# With the others of another set, the body comes in pieces.
		var sheet: HeroSheet = Session.sheet(hero)
		sheet.armor_skin = null
		sheet.helm = _of_set(ItemData.Slot.HELM, item)
		sheet.armor = _of_set(ItemData.Slot.ARMOR, item)
		sheet.gloves = _of_set(ItemData.Slot.GLOVES, item)
		visual.show_sheet(sheet, hero)
		visual.hold(null)
	else:
		visual.wear(item.body_look())
	visual.play(&"relax" if visual.has_clip(&"relax") else &"idle")
	visual.rotation.y = PI + 0.35
	camera.size = 2.2
	camera.position = Vector3(0.0, 1.0, 5.0)
	for mesh: MeshInstance3D in visual.meshes():
		mesh.visible = String(mesh.name) in SHOWN[item.slot]
	for i: int in 30:
		await get_tree().physics_frame
	for i: int in 6:
		await RenderingServer.frame_post_draw
	var image: Image = view.get_texture().get_image()
	var used: Rect2i = image.get_used_rect()
	# One glove is enough, and is seen bigger.
	if item.slot == ItemData.Slot.GLOVES:
		used = image.get_region(Rect2i(0, 0, image.get_width() / 2, image.get_height())).get_used_rect()
	var side: int = maxi(used.size.x, used.size.y) + 12
	var square: Image = Image.create(side, side, false, image.get_format())
	square.blit_rect(image, used, (Vector2i.ONE * side - used.size) / 2)
	square.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	square.save_png("%s%s%s.png" % [PIECES, String(hero.id) + "/" if BodyKits.has(hero.id) else "", item.id])
	view.queue_free()


func _of_set(slot: ItemData.Slot, item: ItemData) -> ItemInstance:
	return ItemInstance.make(Session.CATALOG.piece(item.armor_set if slot == item.slot else (item.armor_set + 1) % 3, slot), Rarity.RARE, 1)


## An empty picture with its camera and its lights.
func _view() -> SubViewport:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i.ONE * SIZE * 3
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(camera)
	_light(view)
	return view


func _box(model: Node) -> AABB:
	var box: AABB
	var first: bool = true
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		for corner: int in 8:
			var point: Vector3 = mesh.global_transform * mesh.get_aabb().get_endpoint(corner)
			box = AABB(point, Vector3.ZERO) if first else box.expand(point)
			first = false
	return box


func _light(view: SubViewport) -> void:
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.75, 0.8, 0.95)
	world.environment.ambient_light_energy = 0.9
	view.add_child(world)
	for light: Array in [[Vector3(-35, -40, 0), Color(1.0, 0.92, 0.8), 2.6], [Vector3(-10, 130, 0), Color(0.6, 0.75, 1.0), 2.2]]:
		var sun: DirectionalLight3D = DirectionalLight3D.new()
		sun.rotation_degrees = light[0]
		sun.light_color = light[1]
		sun.light_energy = light[2]
		view.add_child(sun)
