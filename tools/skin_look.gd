extends Node
## Pictures of the inventory with the skins, and of every class with each of its armors.
## Usage: tools/film.sh -- skin_look [screen | classes]     Pictures: build/captures/skin_*.png

var _screen: InventoryScreen


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	get_tree().create_timer(110.0).timeout.connect(get_tree().quit)
	var part: String = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""
	Session.reset()
	var stack: ScreenStack = ScreenStack.new()
	stack.theme = load("res://ui/theme.tres")
	_screen = (load("res://ui/inventory/inventory_screen.tscn") as PackedScene).instantiate()
	_screen.hide()
	_screen.effects = Effects.new()
	add_child(_screen.effects)
	stack.add_child(_screen)
	add_child(stack)
	Session.inventory.equipped[ItemData.Slot.ARMOR] = ItemInstance.new(Session.CATALOG.find(&"armor"), Rarity.RARE, 140, 1)
	Session.collect(ItemInstance.new(Session.CATALOG.find(&"armor"), Rarity.EPIC, 90))
	Session.collect(ItemInstance.new(Session.CATALOG.find(&"sword_light"), Rarity.RARE, 90))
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
			Session.choose(hero)
			_screen.opened()
			_screen._choose_skin(ItemData.Slot.ARMOR)
			for skin: GearSkin in GearSkin.of(hero, ItemData.Slot.ARMOR):
				(_screen._skins.get_node(String(skin.id)) as Button).grab_focus()
				await _shot("class_%s" % skin.id)
	get_tree().quit()


func _shot(tag: String) -> void:
	for i: int in 24:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/captures/skin_%s.png" % tag)
