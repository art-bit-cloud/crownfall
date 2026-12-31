extends Node
## Pictures of the inventory with the text of what an item does. Usage: tools/film.sh -- item_text_look
## Pictures: build/captures/gf_text_*.png, for tools/sheet.ps1.


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	Session.is_saving = false
	Session.reset()
	Session.choose(Session.CLASSES[0])
	for slot: ItemData.Slot in ItemData.PIECES:
		Session.inventory.equipped[slot] = ItemInstance.new(Session.CATALOG.piece(ItemData.ArmorSet.DRAGON, slot), Rarity.EPIC, 60)
	var screen: Control = (load("res://ui/inventory/inventory_screen.tscn") as PackedScene).instantiate()
	screen.hide()
	var effects: Effects = Effects.new()
	add_child(effects)
	screen.set("effects", effects)
	var stack: ScreenStack = ScreenStack.new()
	stack.theme = load("res://ui/theme.tres")
	stack.add_child(screen)
	add_child(stack)
	stack.open(screen)
	var shot: int = 0
	for data: ItemData in Session.CATALOG.items:
		var is_amulet: bool = data.slot == ItemData.Slot.AMULET
		var is_steel: bool = data.id == Session.CATALOG.piece(ItemData.ArmorSet.STEEL, ItemData.Slot.ARMOR).id
		var is_dragon: bool = data.id == Session.CATALOG.piece(ItemData.ArmorSet.DRAGON, ItemData.Slot.ARMOR).id
		if not (is_amulet or is_steel or is_dragon or data.id in [GearPowers.ROSE, GearPowers.MOURNING, GearPowers.OATH]):
			continue
		screen.call("_tell", ItemInstance.new(data, data.highest, 120))
		for i: int in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_tree().root.get_texture().get_image().save_png("res://build/captures/gf_text_%03d.png" % shot)
		shot += 1
	get_tree().quit()
