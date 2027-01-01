extends TestCase
## The mantles (GearData.Kind.MANTLE): only the bodies that came with one change it.

const MANTLED: Array[String] = ["reaper 1", "fighter 1", "crow_mage 0", "crow_mage 1", "crow_mage 2"]


func _mantles() -> Array[GearData]:
	return Session.GEAR.of_kind(GearData.Kind.MANTLE)


func _visual(hero: HeroClass) -> CharacterVisual:
	var visual: CharacterVisual = CharacterVisual.new()
	var body: Node = hero.model.instantiate()
	body.name = "Model"
	visual.add_child(body)
	tree.root.add_child(visual)
	return visual


func _worn(visual: CharacterVisual) -> Array[Node]:
	return visual.find_children("Mantle*", "MeshInstance3D", true, false).filter(func(mesh: Node) -> bool: return not mesh.is_queued_for_deletion())


## What is drawn of the body.
func _corners(visual: CharacterVisual) -> int:
	var sum: int = 0
	for mesh: MeshInstance3D in visual.meshes():
		if mesh.visible:
			for surface: int in mesh.mesh.get_surface_count():
				sum += (mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
	return sum


func test_only_who_has_a_mantle_changes_it() -> void:
	Session.reset()
	check(_mantles().size() == 3, "three mantles")
	for hero: HeroClass in Session.CLASSES:
		for chest: int in 3:
			for slot: ItemData.Slot in ItemData.PIECES:
				Session.inventory.equipped[slot] = ItemInstance.make(Session.CATALOG.piece(chest, slot), Rarity.RARE, 1)
			_try_all(hero, "%s %d" % [hero.id, chest] in MANTLED)
	Session.reset()


func _try_all(hero: HeroClass, has_one: bool) -> void:
	var visual: CharacterVisual = _visual(hero)
	var sheet: HeroSheet = Session.sheet(hero)
	visual.show_sheet(sheet, hero)
	check(sheet.has_mantle() == has_one, "%s: a mantle only where there was one" % hero.id)
	var whole: int = _corners(visual)
	for mantle: GearData in _mantles():
		sheet.mantle = mantle
		visual.show_sheet(sheet, hero)
		var worn: Array[Node] = _worn(visual)
		check(worn.size() == int(has_one), "%s wears %d of %s" % [hero.id, int(has_one), mantle.id])
		if not has_one:
			check(_corners(visual) == whole, "%s: nothing of the body is cut" % hero.id)
			continue
		for part: MeshInstance3D in visual.meshes():
			if part.visible and part.skin != null:
				check(MantleCut.is_measured(part.get_meta(&"whole", part.mesh), (worn[0] as MeshInstance3D).mesh, visual.mantle_place()), "%s %s %s: measured over the clips (tools/mantle_bake.gd)" % [hero.id, mantle.id, part.name])
		var ties: Skin = (worn[0] as MeshInstance3D).skin
		var skeleton: Skeleton3D = worn[0].get_parent() as Skeleton3D
		for i: int in ties.get_bind_count():
			check(skeleton.find_bone(ties.get_bind_name(i)) >= 0, "%s has the bone %s" % [hero.id, ties.get_bind_name(i)])
		var kept: int = _corners(visual)
		check(kept > whole * 0.5 and kept <= whole, "%s %s: most of the body is still drawn, %d of %d" % [hero.id, mantle.id, kept, whole])
	sheet.mantle = null
	visual.show_sheet(sheet, hero)
	check(_worn(visual).is_empty() and _corners(visual) == whole, "%s: without it, the whole body again" % hero.id)
	visual.free()


func test_it_waits_while_the_chest_has_none() -> void:
	Session.reset()
	var hero: HeroClass = Session.find_class("reaper")
	var visual: CharacterVisual = _visual(hero)
	Session.inventory.equipped[ItemData.Slot.MANTLE] = _item(&"mantle_winter")
	for chest: int in [0, 1, 0]:
		Session.inventory.equipped[ItemData.Slot.ARMOR] = ItemInstance.make(Session.CATALOG.piece(chest, ItemData.Slot.ARMOR), Rarity.RARE, 1)
		visual.show_sheet(HeroSheet.from_data(JSON.parse_string(JSON.stringify(Session.sheet(hero).to_data()))), hero)
		check(_worn(visual).size() == chest, "the chest %d shows %d" % [chest, chest])
	visual.free()
	Session.reset()


func test_the_pelt_goes_away_for_another_mantle() -> void:
	Session.reset()
	var hero: HeroClass = Session.find_class("fighter")
	var visual: CharacterVisual = _visual(hero)
	for slot: ItemData.Slot in ItemData.PIECES:
		Session.inventory.equipped[slot] = ItemInstance.make(Session.CATALOG.piece(1, slot), Rarity.RARE, 1)
	var sheet: HeroSheet = Session.sheet(hero)
	for skin: GearSkin in [null, GearSkin.find(&"fighter_v2")] as Array[GearSkin]:
		sheet.armor_skin = skin
		for mantle: GearData in [null, _mantles()[0], null] as Array[GearData]:
			sheet.mantle = mantle
			visual.show_sheet(sheet, hero)
			var seen: Array = visual.meshes().filter(func(mesh: MeshInstance3D) -> bool: return mesh.visible).map(func(mesh: MeshInstance3D) -> StringName: return mesh.name)
			check((&"Body" in seen) == (mantle == null) and (&"SetChest" in seen) == (mantle != null), "the body with the pelt only without another mantle: %s" % [seen])
			for path: String in sheet.body_files():
				check(ResourceLoader.exists(path), "%s exists" % path)
	visual.free()
	Session.reset()


func _item(id: StringName) -> ItemInstance:
	return ItemInstance.make(Session.CATALOG.find(id), 0, 1)


func test_only_three_classes_find_them() -> void:
	var chest: DropTable = load("res://data/loot/chest.tres")
	for hero: HeroClass in Session.CLASSES:
		Session.reset()
		Session.choose(hero)
		Session.roller.rng.seed = 7
		var found: Dictionary[StringName, int] = {}
		for i: int in 300:
			for item: ItemInstance in Session.roll_drops(chest):
				if item.data.slot == ItemData.Slot.MANTLE:
					found[item.data.id] = found.get(item.data.id, 0) + 1
					Session.inventory.add(item)
		var wanted: int = 3 if hero.id in [&"fighter", &"reaper", &"crow_mage"] else 0
		check(found.size() == wanted and found.values().all(func(times: int) -> bool: return times == 1), "%s finds %s" % [hero.id, found])
	Session.reset()


func test_it_goes_on_and_off() -> void:
	Session.reset()
	Session.choose(Session.find_class("crow_mage"))
	var before: Array = [Session.get_attack(), Session.get_max_health()]
	for id: StringName in [&"mantle_winter", &"mantle_crow"] as Array[StringName]:
		Session.collect(_item(id))
		Session.equip(Session.inventory.owned(id))
		check(Session.sheet().shown_mantle().id == id, "%s is on him" % id)
	check(Session.inventory.bag.size() == 1 and Session.inventory.bag[0].data.id == &"mantle_winter", "the other one is in the bag")
	check(before == [Session.get_attack(), Session.get_max_health()], "the numbers stay")
	check(not Session.inventory.has_better(), "and none is better than another")
	Session.take_off_mantle()
	check(Session.sheet().shown_mantle() == null and Session.inventory.bag.size() == 2, "off, his own is seen again")
	Session.choose(Session.find_class("ninja"))
	Session.inventory.equipped[ItemData.Slot.MANTLE] = _item(&"mantle_crow")
	check(Session.sheet().mantle == null, "nothing on a class without one")
	Session.reset()


func test_it_is_saved() -> void:
	Session.reset()
	Session.choose(Session.find_class("crow_mage"))
	Session.inventory.equipped[ItemData.Slot.MANTLE] = _item(&"mantle_crow")
	Session.inventory.equipped[Inventory.SECOND_AMULET] = _item(&"amulet_knot")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Session.to_data()))
	Session.reset()
	check(Session.worn_mantle() == null, "a new hero has none")
	Session.from_data(saved)
	check(Session.worn_mantle() != null and Session.worn_mantle().id == &"mantle_crow", "it comes back with the save")
	(saved["equipped"] as Array).resize(6)
	Session.from_data(saved)
	check(Session.worn_mantle() == null and Session.inventory.equipped[Inventory.SECOND_AMULET] != null, "a save from before the mantles keeps everything else")
	(saved["equipped"] as Array).append({"id": "amulet_heart", "rarity": 2, "power": 1})
	Session.from_data(saved)
	check(Session.inventory.equipped[ItemData.Slot.MANTLE] == null, "nothing else goes to its place")
	Session.reset()


func test_they_have_names_and_pictures() -> void:
	for mantle: GearData in _mantles():
		check(tr(mantle.name_key) != String(mantle.name_key) and tr(mantle.about_key) != String(mantle.about_key), "%s has text" % mantle.id)
		check(mantle.icon != null and mantle.icon.get_width() == 256, "%s has a picture" % mantle.id)
