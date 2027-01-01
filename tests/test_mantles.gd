extends TestCase
## The mantles over the shoulders of every class (GearData.Kind.MANTLE).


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


func test_every_class_wears_every_mantle() -> void:
	Session.reset()
	check(_mantles().size() == 3, "three mantles")
	for hero: HeroClass in Session.CLASSES:
		var visual: CharacterVisual = _visual(hero)
		var sheet: HeroSheet = Session.sheet(hero)
		visual.show_sheet(sheet, hero)
		var whole: int = _corners(visual)
		for mantle: GearData in _mantles():
			sheet.mantle = mantle
			visual.show_sheet(sheet, hero)
			var worn: Array[Node] = _worn(visual)
			check(worn.size() == 1, "%s wears one %s" % [hero.id, mantle.id])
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
	Session.reset()


func test_it_stays_when_the_chest_brings_another_body() -> void:
	Session.reset()
	var hero: HeroClass = Session.find_class("algoz")
	var visual: CharacterVisual = _visual(hero)
	Session.mantle = Session.GEAR.find(&"mantle_winter")
	for chest: int in [0, 1, 0]:
		Session.inventory.equipped[ItemData.Slot.ARMOR] = ItemInstance.make(Session.CATALOG.piece(chest, ItemData.Slot.ARMOR), Rarity.RARE, 1)
		visual.show_sheet(HeroSheet.from_data(JSON.parse_string(JSON.stringify(Session.sheet(hero).to_data()))), hero)
		check(_worn(visual).size() == 1, "the mantle is on the body of the chest %d" % chest)
	visual.free()
	Session.reset()


func test_the_kings_open_them() -> void:
	Session.reset()
	var open: Callable = func() -> int: return _mantles().filter(Session.is_open).size()
	check(open.call() == 1, "the first one is of everybody")
	Session.change_mantle()
	check(Session.mantle.id == &"mantle_winter", "it goes on")
	Session.change_mantle()
	check(Session.mantle == null, "and off")
	Session.campaign.fell(Campaign.FIRST_KING)
	check(open.call() == 2, "the first king had one")
	Session.campaign.fell(Campaign.BISHOP)
	check(open.call() == 3, "and the bishop another")
	Session.reset()


func test_it_is_saved() -> void:
	Session.reset()
	Session.campaign.fell(Campaign.FIRST_KING)
	Session.wear_mantle(Session.GEAR.find(&"mantle_crow"))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Session.to_data()))
	Session.reset()
	check(Session.mantle == null, "a new hero has none")
	Session.from_data(saved)
	check(Session.mantle != null and Session.mantle.id == &"mantle_crow", "it comes back with the save")
	saved["mantle"] = "mantle_royal"
	Session.from_data(saved)
	check(Session.mantle == null, "one that is still closed does not")
	saved["mantle"] = "mage_hat"
	Session.from_data(saved)
	check(Session.mantle == null, "and neither does a hat")
	Session.reset()


func test_they_have_names_and_pictures() -> void:
	for mantle: GearData in _mantles():
		check(tr(mantle.name_key) != String(mantle.name_key) and tr(mantle.about_key) != String(mantle.about_key), "%s has text" % mantle.id)
		check(mantle.icon != null and mantle.icon.get_width() == 512, "%s has a picture" % mantle.id)
