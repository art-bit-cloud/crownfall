extends Node
## Pictures of the inventory with the skins, and of every class with each of its armors.
## Usage: tools/film.sh -- skin_look [screen | classes [class] | pieces [class] | game [class] --film]     Pictures: build/captures/skin_*.png

var _screen: InventoryScreen
## Only this class, when it is asked.
var _class: String = ""


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	get_tree().create_timer(110.0).timeout.connect(get_tree().quit)
	var part: String = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""
	for hero: HeroClass in Session.CLASSES:
		if String(hero.id) in OS.get_cmdline_user_args():
			_class = hero.id
	Session.reset()
	if part == "game":
		await _play()
		return
	if part == "pieces":
		await _change_pieces()
		return
	var stack: ScreenStack = ScreenStack.new()
	stack.theme = load("res://ui/theme.tres")
	_screen = (load("res://ui/inventory/inventory_screen.tscn") as PackedScene).instantiate()
	_screen.hide()
	_screen.effects = Effects.new()
	add_child(_screen.effects)
	stack.add_child(_screen)
	add_child(stack)
	Session.inventory.equipped[ItemData.Slot.ARMOR] = ItemInstance.new(Session.CATALOG.find(&"chest_eagle"), Rarity.UNCOMMON, 140)
	Session.collect(ItemInstance.new(Session.CATALOG.find(&"chest_steel"), Rarity.RARE, 90))
	Session.collect(ItemInstance.new(Session.CATALOG.find(&"sword_light"), Rarity.UNCOMMON, 90))
	for id: StringName in [&"helm_dragon", &"gloves_steel", &"amulet_sun", &"amulet_vow"]:
		Session.collect(ItemInstance.make(Session.CATALOG.find(id), Rarity.EPIC, 6))
	Session.equip_best()
	for id: StringName in [&"sword_rose", &"amulet_heart", &"helm_steel", &"gloves_dragon", &"sword_legendary"]:
		Session.collect(ItemInstance.make(Session.CATALOG.find(id), Rarity.RARE, 4))
	stack.open(_screen)
	if part != "classes":
		await _shot("bag")
		_screen._choose_skin(ItemData.Slot.ARMOR)
		await _shot("armor_open")
		(_screen._skins.get_node(^"warrior_dragon") as Button).grab_focus()
		await _shot("armor_locked")
		(_screen._skins.get_node(^"warrior_steel") as Button).grab_focus()
		(_screen._skins.get_node(^"warrior_steel") as Button).pressed.emit()
		await _shot("armor_worn")
		_screen.go_back()
		_screen._choose_skin(ItemData.Slot.WEAPON)
		(_screen._skins.get_node(^"ruin") as Button).pressed.emit()
		await _shot("weapon_worn")
		_screen.go_back()
		await _shot("bag_with_skins")
	if part != "screen":
		for hero: HeroClass in Session.CLASSES:
			if _class != "" and hero.id != StringName(_class):
				continue
			Session.choose(hero)
			_screen.opened()
			_screen._choose_skin(ItemData.Slot.ARMOR)
			for skin: GearSkin in GearSkin.of(hero, ItemData.Slot.ARMOR):
				(_screen._skins.get_node(String(skin.id)) as Button).grab_focus()
				await _shot("class_%s" % skin.id)
	get_tree().quit()


## Each class puts on the helm, then the chest, then the gloves of the second set, as who plays does.
func _change_pieces() -> void:
	for hero: HeroClass in Session.CLASSES:
		if _class != "" and hero.id != StringName(_class):
			continue
		Session.reset()
		Session.choose(hero)
		var stack: ScreenStack = ScreenStack.new()
		stack.theme = load("res://ui/theme.tres")
		_screen = (load("res://ui/inventory/inventory_screen.tscn") as PackedScene).instantiate()
		_screen.hide()
		_screen.effects = Effects.new()
		stack.add_child(_screen.effects)
		stack.add_child(_screen)
		add_child(stack)
		var slots: Array[ItemData.Slot] = [ItemData.Slot.HELM, ItemData.Slot.ARMOR, ItemData.Slot.GLOVES]
		for slot: ItemData.Slot in slots:
			Session.inventory.equipped[slot] = ItemInstance.make(Session.CATALOG.piece(0, slot), Rarity.COMMON, 1)
			Session.collect(ItemInstance.make(Session.CATALOG.piece(1, slot), Rarity.RARE, 3))
		stack.open(_screen)
		await _shot("%s_0" % hero.id)
		for i: int in slots.size():
			for item: ItemInstance in Session.inventory.bag.duplicate():
				if item.data.slot == slots[i] and item.data.armor_set == 1:
					_screen._on_item_pressed(item)
			await _shot("%s_%d" % [hero.id, i + 1])
		stack.queue_free()
		await get_tree().process_frame
	get_tree().quit()


## The hero of the game, with the pieces and then with the skins over them.
func _play() -> void:
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	# The small room opens fast.
	var kingdom: Node = main.get_node("World/Arena")
	var room: Arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	kingdom.get_parent().remove_child(kingdom)
	kingdom.free()
	room.name = "Arena"
	main.get_node("World").add_child(room)
	room.spawns_waves = false
	main.starts_in_menu = false
	add_child(main)
	await get_tree().create_timer(1.0).timeout
	if _class != "":
		await _play_class(main)
		return
	Session.collect(ItemInstance.new(Session.CATALOG.find(&"chest_dragon"), Rarity.EPIC, 1))
	await _shot("game_learned")
	Session.collect(ItemInstance.new(Session.CATALOG.find(&"sword_broad"), Rarity.UNCOMMON, 300))
	Session.equip_best()
	Session.inventory.equipped[ItemData.Slot.ARMOR] = ItemInstance.new(Session.CATALOG.find(&"chest_eagle"), Rarity.COMMON, 100)
	Session.stats_changed.emit()
	await get_tree().create_timer(0.5).timeout
	await _shot("game_piece")
	Session.wear_skin(ItemData.Slot.ARMOR, GearSkin.find(&"warrior_dragon"))
	Session.wear_skin(ItemData.Slot.WEAPON, GearSkin.find(&"ruin"))
	await get_tree().create_timer(0.5).timeout
	await _shot("game_skin")
	get_tree().quit()


## One class in the game with each of its armors: as who plays sees it, and from the front.
func _play_class(main: Main) -> void:
	var hero: HeroClass = Session.find_class(_class)
	Session.choose(hero)
	main.player.become(hero)
	for id: StringName in [&"chest_steel", &"chest_dragon"]:
		Session.collect(ItemInstance.new(Session.CATALOG.find(id), Rarity.EPIC, 1))
	# The cards of what was learned go away first.
	await get_tree().create_timer(8.0).timeout
	var front: Camera3D = Camera3D.new()
	front.fov = 40.0
	main.add_child(front)
	var played: Camera3D = get_viewport().get_camera_3d()
	for skin: GearSkin in GearSkin.of(hero, ItemData.Slot.ARMOR):
		Session.wear_skin(ItemData.Slot.ARMOR, skin)
		await get_tree().create_timer(0.6).timeout
		await _shot("game_%s" % skin.id)
		# Turned to the light, which comes from behind who plays.
		main.player.visual.rotation.y += PI
		await get_tree().physics_frame
		var feet: Vector3 = main.player.global_position
		front.global_position = feet - main.player.visual.global_basis.z.normalized().rotated(Vector3.UP, 0.4) * 3.6 + Vector3.UP * 1.25
		front.look_at(feet + Vector3.UP * 0.95)
		front.make_current()
		await _shot("game_%s_front" % skin.id)
		played.make_current()
		main.player.visual.rotation.y -= PI
	get_tree().quit()


func _shot(tag: String) -> void:
	for i: int in 24:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/captures/skin_%s.png" % tag)
