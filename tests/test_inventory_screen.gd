extends TestCase
## The new inventory and the card of the item, used by the same keys, mouse and buttons of who plays.


func _open_main() -> Main:
	Session.reset()
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	# The controls and the camera are tested in the small room, whose places are known.
	var kingdom: Node = main.get_node("World/Arena")
	var room: Arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	kingdom.get_parent().remove_child(kingdom)
	kingdom.free()
	room.name = "Arena"
	main.get_node("World").add_child(room)
	room.spawns_waves = false
	main.starts_in_menu = false
	tree.root.add_child(main)
	await wait_ticks(20)
	return main


func _close(main: Main) -> void:
	tree.paused = false
	main.queue_free()
	await tree.process_frame


## Sends a real key, so the input map is tested too.
func _key(code: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _stick(axis: JoyAxis, value: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _button(button: JoyButton, pressed: bool) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _item(slot: ItemData.Slot, power: int, rarity: int = 0) -> ItemInstance:
	return ItemInstance.new(Session.CATALOG.options(slot, rarity)[0], rarity, power)


func _open_bag(main: Main, items: int) -> InventoryScreen:
	Session.inventory.bag.clear()
	var kinds: Array[ItemData] = Session.CATALOG.items
	for i: int in items:
		# Weapons, armor and amulets by turns.
		var data: ItemData = kinds[i * 5 % kinds.size()]
		Session.inventory.bag.append(ItemInstance.new(data, data.lowest + i % 2, 500 + i))
	_key(KEY_TAB, true)
	await wait_ticks(1)
	_key(KEY_TAB, false)
	await wait_ticks(20)
	return main.inventory_screen


func _press_pad(button: JoyButton) -> void:
	_button(button, true)
	await wait_ticks(2)
	_button(button, false)
	await wait_ticks(2)


func _focus() -> Control:
	return tree.root.gui_get_focus_owner()


func test_keys_open_it_equip_all_and_close() -> void:
	var main: Main = await _open_main()
	var screen: InventoryScreen = await _open_bag(main, 7)
	check(screen.visible and tree.paused, "Tab opens it and the fight stops")
	check(_focus() == screen._best_button, "one press is enough")
	_key(KEY_ENTER, true)
	await wait_ticks(1)
	_key(KEY_ENTER, false)
	await wait_ticks(3)
	check(not Session.inventory.has_better(), "the best were taken")
	check(Session.inventory.equipped[ItemData.Slot.WEAPON].power >= 500, "the strongest weapon")
	check(screen._best_button.disabled, "it says that there is nothing better")
	_key(KEY_ESCAPE, true)
	await wait_ticks(1)
	_key(KEY_ESCAPE, false)
	await wait_ticks(3)
	check(not screen.visible and not tree.paused, "Esc goes back to the fight")
	check(screen._stage.process_mode == Node.PROCESS_MODE_DISABLED, "closed, the stage rests")
	await _close(main)


## Only with the buttons: from the first focus to an item, the wings and out.
func test_the_controller_reaches_everything() -> void:
	var main: Main = await _open_main()
	var screen: InventoryScreen = await _open_bag(main, 20)
	var seen: Dictionary[Control, bool] = {}
	var ways: Array[JoyButton] = [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]
	var line: Array[Control] = [_focus()]
	seen[_focus()] = true
	while not line.is_empty():
		var from: Control = line.pop_back()
		for way: JoyButton in ways:
			from.grab_focus()
			await _press_pad(way)
			var to: Control = _focus()
			if to != null and not seen.has(to):
				seen[to] = true
				line.append(to)
	var missing: PackedStringArray = []
	for node: Node in screen.find_children("*", "Button", true, false):
		var button: Button = node as Button
		if button.focus_mode == Control.FOCUS_ALL and not button.disabled and not seen.has(button):
			missing.append(str(button.get_parent().get_index(), "/", button.name, button.position))
	check(missing.is_empty(), "out of reach: %s" % ", ".join(missing))
	var tile: ItemTile = screen._bag.get_child(0)
	tile.grab_focus()
	var before: Array[ItemInstance] = Session.inventory.equipped.duplicate()
	await _press_pad(JOY_BUTTON_A)
	check(Session.inventory.equipped != before, "the button equips the item in focus")
	await _press_pad(JOY_BUTTON_B)
	check(not screen.visible, "and the other one leaves")
	await _close(main)
	Settings.using_controller = false


## A real stick sends many events in the same frame, of both axes. One push is one step, and holding it goes on walking.
func test_a_push_of_the_stick_is_one_step() -> void:
	var main: Main = await _open_main()
	var screen: InventoryScreen = await _open_bag(main, 20)
	var row: Array[Node] = screen._bag.get_children().slice(0, 5)
	(row[0] as Control).grab_focus()
	await _shove(JOY_AXIS_LEFT_X, 1.0)
	check(_focus() == row[1], "one push, one step")
	await _shove(JOY_AXIS_LEFT_X, 0.0)
	check(_focus() == row[1], "letting it go does not walk")
	await _shove(JOY_AXIS_LEFT_X, 1.0)
	await wait_ticks(60)
	check(row.find(_focus()) >= 3, "holding the stick goes on")
	await _shove(JOY_AXIS_LEFT_X, 0.0)
	(row[0] as Control).grab_focus()
	_button(JOY_BUTTON_DPAD_RIGHT, true)
	await wait_ticks(60)
	_button(JOY_BUTTON_DPAD_RIGHT, false)
	check(row.find(_focus()) >= 3, "and so does holding the arrow")
	await _close(main)
	Settings.using_controller = false


func _shove(axis: JoyAxis, to: float) -> void:
	for i: int in 6:
		for part: Array in [[axis, to * (0.7 + i * 0.05)], [JOY_AXIS_LEFT_Y, 0.02 * i], [JOY_AXIS_RIGHT_X, 0.01 * i]]:
			var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
			event.axis = part[0]
			event.axis_value = part[1]
			Input.parse_input_event(event)
	Input.flush_buffered_events()
	await wait_ticks(3)


func test_he_turns_by_mouse_and_stick() -> void:
	var main: Main = await _open_main()
	var screen: InventoryScreen = await _open_bag(main, 1)
	var stage: HeroStage = screen._stage
	var from: float = stage._yaw
	var center: Vector2 = tree.root.get_visible_rect().size * 0.5
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = center
	press.global_position = center
	press.pressed = true
	tree.root.push_input(press, true)
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.position = center + Vector2(120, 0)
	move.global_position = move.position
	move.relative = Vector2(120, 0)
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	tree.root.push_input(move, true)
	check(absf(wrapf(stage._yaw - from, -PI, PI)) > 0.8, "the mouse turns him")
	press = press.duplicate()
	press.pressed = false
	tree.root.push_input(press, true)
	await wait_ticks(150)
	from = stage._yaw
	await wait_ticks(10)
	check_near(stage._yaw, from, 0.02, "he stops alone")
	_stick(JOY_AXIS_RIGHT_X, 1.0)
	await wait_ticks(20)
	_stick(JOY_AXIS_RIGHT_X, 0.0)
	check(absf(wrapf(stage._yaw - from, -PI, PI)) > 0.4, "the stick turns him")
	var wheel: InputEventMouseButton = InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.position = center
	wheel.global_position = center
	wheel.pressed = true
	for i: int in 9:
		tree.root.push_input(wheel, true)
	await wait_ticks(60)
	check(stage.nearness() > 0.95, "the wheel brings him near")
	await _close(main)
	Settings.using_controller = false


## Each class with its body, and every name of the game inside its place.
func test_every_class_and_every_name_fits() -> void:
	var main: Main = await _open_main()
	for hero: HeroClass in Session.CLASSES:
		main.screens.close_all()
		Session.choose(hero)
		var screen: InventoryScreen = await _open_bag(main, 3)
		check(screen._stage._hero == hero, "%s is on the stage" % hero.id)
		check(screen._stage._visual.current_clip() != "", "%s breathes" % hero.id)
		for data: ItemData in Session.CATALOG.items:
			for rarity: int in range(data.lowest, data.highest + 1):
				screen._tell(ItemInstance.new(data, rarity, 99999))
				for node: Node in screen._details.get_children():
					if node is Label:
						var label: Label = node
						check(label.get_minimum_size().x <= label.size.x + 1.0 and label.position.x + label.size.x <= 1858.0, "%s: %s" % [hero.id, label.text])
						check(label.get_line_count() * label.get_line_height() <= 90, "%s: tall %s" % [hero.id, label.text])
				Session.inventory.equipped[Inventory.places(data.slot)[0]] = ItemInstance.new(data, rarity, 999)
				screen._refresh()
				for row: Node in screen._equipped.get_children():
					for node: Node in row.find_children("*", "Label", true, false):
						check((node as Label).get_minimum_size().x <= (node as Label).size.x + 1.0, "%s: the row of %s" % [hero.id, (node as Label).text])
	await _close(main)


func test_the_look_changes_on_the_stage() -> void:
	var main: Main = await _open_main()
	var screen: InventoryScreen = await _open_bag(main, 0)
	check(_focus() == screen._equipped.get_child(0), "with nothing better, the focus is on what he wears")
	var wings: GearData = Session.GEAR.of_kind(GearData.Kind.WINGS)[0]
	(screen._looks.get_node(String(wings.id)) as Button).pressed.emit()
	await wait_ticks(2)
	check(Session.wings == wings and screen._stage._visual._wings != null, "he wears them")
	check(_focus() != null and _focus().name == String(wings.id), "the focus stays")
	for pair: GearData in Session.GEAR.of_kind(GearData.Kind.WINGS):
		screen._tell_look(pair)
		await wait_ticks(1)
		var bonus: Label = screen._details.get_node(^"Bonus")
		var awake: Label = screen._details.get_node(^"Awake")
		check(bonus.position.y + bonus.get_minimum_size().y <= awake.position.y and awake.position.y + awake.get_minimum_size().y <= 972.0, "%s: the text fits" % pair.id)
	(screen._looks.get_node(^"Hide") as Button).pressed.emit()
	await wait_ticks(2)
	check(Session.hides_wings and screen._stage._visual._wings == null, "hidden")
	(screen._looks.get_node(^"Hide") as Button).pressed.emit()
	await wait_ticks(2)
	check(not Session.hides_wings and screen._stage._visual._wings != null, "and back")
	await _close(main)


func test_the_card_equips_by_one_key_and_the_item_stays_if_ignored() -> void:
	var main: Main = await _open_main()
	var card: ItemCard = main.hud._card
	var found: ItemInstance = _item(ItemData.Slot.HELM, 900, Rarity.RARE)
	Session.inventory.bag.append(found)
	Session.item_found.emit(found, Session.inventory.gain(found))
	await wait_ticks(20)
	check(card.visible and card._name.text != "", "it shows")
	check(main.get_viewport().get_visible_rect().encloses(card.get_global_rect()), "inside the picture")
	_key(KEY_V, true)
	await wait_ticks(1)
	_key(KEY_V, false)
	await wait_ticks(2)
	check(Session.inventory.equipped[ItemData.Slot.HELM] == found and not card.visible, "one key and it is his")
	var other: ItemInstance = _item(ItemData.Slot.HELM, 950)
	Session.inventory.bag.append(other)
	Session.item_found.emit(other, 50)
	await wait_ticks(int(ItemCard.SHOW_SECONDS * 60.0) + 20)
	check(not card.visible and Session.inventory.bag.has(other), "ignored, it stays in the bag")
	await _close(main)


## The arrow down once went to the side between the wings and the switches.
func test_the_arrow_down_never_goes_to_the_side() -> void:
	var main: Main = await _open_main()
	for items: int in [0, 9]:
		var screen: InventoryScreen = await _open_bag(main, items)
		var from: Control = (screen._equipped.get_child(0) if items == 0 else screen._bag.get_child(0)) as Control
		from.grab_focus()
		var first: float = from.global_position.x
		var steps: int = 0
		for press: int in 12:
			var before: Control = _focus()
			_key(KEY_DOWN, true)
			await wait_ticks(2)
			_key(KEY_DOWN, false)
			await wait_ticks(2)
			if _focus() != before:
				steps += 1
				check(_focus().global_position.y > before.global_position.y, "down is down")
			check(absf(_focus().global_position.x - first) < 5.0, "it keeps to the column, at %s" % _focus().name)
		check(steps == (9 if items == 0 else 2), "it goes through every row, %d" % steps)
		main.screens.back()
		await wait_ticks(5)
	await _close(main)


## From the piece to its skins, one that is locked, one that is his, and back to the bag, only by the buttons that he sees.
func test_a_skin_is_put_over_the_armor() -> void:
	var main: Main = await _open_main()
	Session.inventory.equipped[ItemData.Slot.ARMOR] = _item(ItemData.Slot.ARMOR, 900)
	Session.collect(ItemInstance.new(Session.CATALOG.find(&"chest_steel"), Rarity.RARE, 1))
	var screen: InventoryScreen = await _open_bag(main, 7)
	var life: int = Session.get_max_health()
	(screen._equipped.get_node(^"ARMOR") as Button).grab_focus()
	await _press_pad(JOY_BUTTON_A)
	check(screen._choosing == ItemData.Slot.ARMOR and screen._skin_page.visible and not screen._bag_page.visible, "the skins take the place of the bag")
	check(_focus() == screen._skins.get_node(^"NoSkin"), "the focus is on what he wears")
	(screen._skins.get_node(^"warrior_dragon") as Button).grab_focus()
	await wait_ticks(2)
	check(screen._stage._visual._set_path.ends_with("set_lava_male.glb"), "he tries even the locked one")
	await _press_pad(JOY_BUTTON_A)
	check(Session.worn_skin(ItemData.Slot.ARMOR) == null, "but cannot wear it")
	(screen._skins.get_node(^"warrior_steel") as Button).grab_focus()
	await _press_pad(JOY_BUTTON_A)
	check(Session.worn_skin(ItemData.Slot.ARMOR) == GearSkin.find(&"warrior_steel"), "he wears the one that he found")
	check(_focus() == screen._skins.get_node(^"warrior_steel") and Session.get_max_health() == life, "the focus stays, and so does the life")
	(screen._skins.get_node(^"warrior_dragon") as Button).grab_focus()
	await _press_pad(JOY_BUTTON_B)
	check(screen.visible and screen._bag_page.visible, "one step back is the bag")
	check(_focus() != null and _focus().name == "SkinARMOR", "and the focus returns to the row")
	check(screen._stage._visual._set_path.ends_with("set_steel_male.glb"), "what was only tried is gone")
	check(main.player.visual._set_path.ends_with("set_steel_male.glb"), "and the hero of the game wears it too")
	await _press_pad(JOY_BUTTON_B)
	check(not screen.visible, "the next one leaves")
	await _close(main)
	Settings.using_controller = false


## Every name inside its place, in every class.
func test_the_skins_fit_the_screen() -> void:
	var main: Main = await _open_main()
	for hero: HeroClass in Session.CLASSES:
		main.screens.close_all()
		Session.choose(hero)
		var screen: InventoryScreen = await _open_bag(main, 3)
		for slot: ItemData.Slot in InventoryScreen.SKIN_SLOTS:
			var row: Button = screen._looks.get_node("Skin" + ItemData.SLOT_KEYS[slot])
			for node: Node in row.find_children("*", "Label", true, false):
				check((node as Label).position.x + (node as Label).size.x <= row.size.x, "%s: the row of the skin, %s" % [hero.id, (node as Label).text])
			for skin: GearSkin in GearSkin.of(hero, slot):
				screen._choosing = slot
				screen._refresh()
				screen._try_skin(slot, skin)
				for node: Node in screen._details.get_children() + screen._skin_page.get_children():
					if node is Label:
						var label: Label = node
						check(label.get_minimum_size().x <= label.size.x + 1.0 and label.position.x + label.size.x <= 1858.0, "%s: %s" % [skin.id, label.text])
						check(label.get_line_count() * label.get_line_height() <= 90, "%s: tall %s" % [skin.id, label.text])
				for tile: Node in screen._skins.get_children():
					check((tile as Control).position.y + (tile as Control).size.y <= 612.0, "%s is over the details" % tile.name)
	await _close(main)
