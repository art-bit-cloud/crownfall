extends TestCase
## The piece changes the hero, and a skin over it changes only what is seen.


func _armor(look: int, power: int = 300) -> ItemInstance:
	return ItemInstance.new(Session.CATALOG.piece(ItemData.SET_LOOKS.find(look), ItemData.Slot.ARMOR), look, power)


func _wear_set(look: int) -> void:
	for slot: ItemData.Slot in ItemData.PIECES:
		Session.inventory.equipped[slot] = ItemInstance.make(Session.CATALOG.piece(ItemData.SET_LOOKS.find(look), slot), look, 1)


func _sword(id: StringName, power: int = 300) -> ItemInstance:
	return ItemInstance.new(Session.CATALOG.find(id), Rarity.COMMON, power)


func test_every_skin_has_its_name_its_picture_and_its_model() -> void:
	for hero: HeroClass in Session.CLASSES:
		var armors: Array[GearSkin] = GearSkin.of(hero, ItemData.Slot.ARMOR)
		check(armors.filter(func(skin: GearSkin) -> bool: return skin.body_path == "" and skin.rarity != BodyLook.SILVER).size() == 3, "%s has three armors" % hero.id)
		check(armors.size() == (3 if hero.id == &"crow_mage" else 5 if hero.id == &"algoz" else 4), "%s has another body, the warrior has the silver knight and the mage of the crows has only one body" % hero.id)
		for skin: GearSkin in GearSkin.of(hero, ItemData.Slot.ARMOR) + GearSkin.of(hero, ItemData.Slot.WEAPON):
			check(tr(skin.name_key()) != String(skin.name_key()) and tr(skin.about_key()) != String(skin.about_key()), "%s has no text" % skin.id)
			check(skin.icon() != null, "%s has no picture" % skin.id)
			check(skin.gear_id == &"" or skin.gear() != null, "%s: unknown equipment" % skin.id)
			check(skin.item_id == &"" or skin.item_scene() != null, "%s: unknown item" % skin.id)
			check(GearSkin.find(skin.id) == skin, "%s is found by name" % skin.id)
	for id: StringName in GearSkin.DYES:
		check(GearSkin.ARMORS.has(id), "the dye %s has no armor" % id)


func test_another_sword_changes_the_hand_and_a_skin_covers_it() -> void:
	Session.reset()
	check(Session.sheet().weapon_scene() == Session.CATALOG.find(&"sword_balanced").scene, "a new hero shows his first sword")
	Session.collect(_sword(&"sword_broad"))
	Session.equip_best()
	check(Session.sheet().weapon_scene() == Session.CATALOG.find(&"sword_broad").scene, "the new sword is in the hand")
	var attack: float = Session.get_attack()
	Session.wear_skin(ItemData.Slot.WEAPON, GearSkin.find(&"ruin"))
	check(Session.sheet().weapon_look == Session.GEAR.find(&"ruin"), "the skin covers it")
	check(Session.get_attack() == attack and Session.inventory.equipped[ItemData.Slot.WEAPON].data.id == &"sword_broad", "the numbers stay the ones of the piece")
	Session.wear_skin(ItemData.Slot.WEAPON, GearSkin.find(&"sword_balanced"))
	check(Session.sheet().weapon_look == null and Session.sheet().weapon_scene() == Session.CATALOG.find(&"sword_balanced").scene, "an older sword over the new one")
	Session.wear_skin(ItemData.Slot.WEAPON, null)
	check(Session.sheet().weapon_scene() == Session.CATALOG.find(&"sword_broad").scene, "without the skin, the piece again")
	Session.reset()


func test_a_skin_has_to_be_found_first() -> void:
	Session.reset()
	var steel: GearSkin = GearSkin.find(&"warrior_steel")
	check(not Session.has_skin(steel) and Session.has_skin(GearSkin.find(&"warrior_eagle")), "only the first look is free")
	Session.wear_skin(ItemData.Slot.ARMOR, steel)
	check(Session.worn_skin(ItemData.Slot.ARMOR) == null, "a locked one cannot be worn")
	var told: Array[GearSkin] = []
	var listen: Callable = func(skin: GearSkin) -> void: told.append(skin)
	Session.skin_learned.connect(listen)
	Session.inventory.equipped[ItemData.Slot.ARMOR] = _armor(Rarity.RARE, 900)
	Session.collect(_armor(Rarity.RARE, 1))
	check(Session.has_skin(steel) and Session.inventory.bag.is_empty(), "even the one that became gold teaches")
	check(told.size() == 1 and told[0] == steel, "it is told once, and only the one of the class")
	Session.collect(_armor(Rarity.RARE, 1))
	check(told.size() == 1, "and never again")
	check(Session.has_skin(GearSkin.find(&"ninja_moon")), "the other classes learned theirs")
	Session.skin_learned.disconnect(listen)
	Session.reset()


func test_skins_go_to_the_save_and_come_back() -> void:
	Session.reset()
	Session.collect(_armor(Rarity.EPIC))
	Session.wear_skin(ItemData.Slot.ARMOR, GearSkin.find(&"warrior_dragon"))
	Session.wear_skin(ItemData.Slot.WEAPON, GearSkin.find(&"ruin"))
	Session.choose(Session.find_class("ninja"))
	Session.wear_skin(ItemData.Slot.ARMOR, GearSkin.find(&"ninja_blood"))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Session.to_data()))
	Session.reset()
	check(Session.worn_skins.is_empty() and not Session.has_skin(GearSkin.find(&"warrior_dragon")), "a new match has none")
	Session.from_data(saved)
	check(Session.worn_skin(ItemData.Slot.ARMOR) == GearSkin.find(&"ninja_blood"), "the one of the class")
	check(Session.worn_skin(ItemData.Slot.ARMOR, Session.CLASSES[0]) == GearSkin.find(&"warrior_dragon"), "and each class keeps its own")
	check(Session.worn_skin(ItemData.Slot.WEAPON, Session.CLASSES[0]) == GearSkin.find(&"ruin"), "also the weapon")
	Session.reset()


func test_old_and_broken_saves() -> void:
	Session.reset()
	Session.from_data({"class": "warrior", "looks": {"warrior": "ruin", "fighter": "plain", "ninja": "katana", "x": 3.0}, "equipped": [null, {"id": "armor", "rarity": 2, "power": 300, "look": 0}]})
	check(Session.worn_skin(ItemData.Slot.WEAPON) == GearSkin.find(&"ruin"), "the old look of the weapon becomes a skin")
	check(Session.worn_skin(ItemData.Slot.WEAPON, Session.find_class("fighter")) == GearSkin.find(&"fighter_bare"), "and the bare hands")
	check(Session.has_skin(GearSkin.find(&"warrior_steel")), "what he wears teaches its look")
	for skins: Variant in [null, 3.0, "x", [], {"warrior/ARMOR": "warrior_dragon"}, {"warrior/ARMOR": "nothing"}, {"a": null}]:
		Session.reset()
		Session.from_data({"class": "warrior", "skins": skins, "found_skins": ["nothing", 4.0, null]})
		check(Session.worn_skins.is_empty() and not Session.has_skin(GearSkin.find(&"warrior_dragon")), "%s is left out" % [skins])
	Session.reset()


func test_the_skin_goes_with_the_hero_to_the_others() -> void:
	Session.reset()
	Session.collect(_armor(Rarity.EPIC))
	Session.wear_skin(ItemData.Slot.ARMOR, GearSkin.find(&"warrior_dragon"))
	Session.wear_skin(ItemData.Slot.WEAPON, GearSkin.find(&"sword_balanced"))
	var sent: Dictionary = JSON.parse_string(JSON.stringify(Session.sheet().to_data()))
	Session.reset()
	var sheet: HeroSheet = HeroSheet.from_data(sent)
	check(sheet.armor_look() == Rarity.EPIC and sheet.weapon_skin == GearSkin.find(&"sword_balanced"), "both skins arrive")
	sent["armor_skin"] = "ninja_blood"
	check(HeroSheet.from_data(sent).armor_skin == null, "one of another class is left out")


## On the body: the set of the skin, the dye of the skin, and back to the piece.
func test_the_body_wears_the_skin_over_the_piece() -> void:
	Session.reset()
	Session.collect(_armor(Rarity.EPIC, 1))
	Session.collect(_armor(Rarity.RARE, 1))
	var player: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	tree.root.add_child(player)
	await wait_ticks(2)
	for hero: HeroClass in Session.CLASSES:
		Session.choose(hero)
		player.become(hero)
		var visual: CharacterVisual = player.visual
		Session.inventory.equipped[ItemData.Slot.ARMOR] = _armor(Rarity.COMMON)
		player.show_sheet(Session.sheet())
		var plain: Array[Material] = _paints(visual)
		for skin: GearSkin in GearSkin.of(hero, ItemData.Slot.ARMOR):
			if skin.rarity == Rarity.COMMON:
				continue
			Session.wear_skin(ItemData.Slot.ARMOR, skin)
			player.show_sheet(Session.sheet())
			await wait_ticks(1)
			check(_paints(visual) != plain, "%s changes the body" % skin.id)
			var dressed: Array[Material] = _paints(visual)
			Session.wear_skin(ItemData.Slot.ARMOR, null)
			# No loot has the look of the silver knight.
			if skin.rarity != BodyLook.SILVER:
				_wear_set(skin.rarity)
				player.show_sheet(Session.sheet())
				check(_paints(visual) == dressed, "%s: the three pieces have the same look" % skin.id)
			_wear_set(Rarity.COMMON)
			player.show_sheet(Session.sheet())
			await wait_ticks(1)
			check(_paints(visual) == plain, "%s: and the first look comes back" % skin.id)
	player.queue_free()
	await tree.process_frame
	Session.reset()


## Every piece is seen by itself, and a skin covers the three.
func test_each_piece_is_seen_on_the_warrior() -> void:
	Session.reset()
	var player: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	tree.root.add_child(player)
	await wait_ticks(2)
	var names: Array[String] = ["eagle", "steel", "lava"]
	for helm: int in 3:
		for chest: int in 3:
			for gloves: int in 3:
				for part: Array in [[ItemData.Slot.HELM, helm], [ItemData.Slot.ARMOR, chest], [ItemData.Slot.GLOVES, gloves]]:
					Session.inventory.equipped[part[0]] = ItemInstance.make(Session.CATALOG.piece(part[1], part[0]), Rarity.RARE, 1)
				player.show_sheet(HeroSheet.from_data(JSON.parse_string(JSON.stringify(Session.sheet().to_data()))))
				var seen: Dictionary[String, String] = {}
				for mesh: MeshInstance3D in player.visual.meshes():
					if mesh.visible and String(mesh.name).begins_with("Set"):
						check(not seen.has(String(mesh.name)), "%s only once" % mesh.name)
						seen[String(mesh.name)] = mesh.mesh.resource_path
				var wanted: Dictionary[String, int] = {"SetHelm": helm, "SetChest": chest, "SetArms": gloves, "SetBelt": chest, "SetLegs": chest}
				for piece: String in wanted:
					check(names[wanted[piece]] in seen.get(piece, ""), "%s of %s, got %s" % [piece, names[wanted[piece]], seen.get(piece, "nothing")])
	Session.collect(_armor(Rarity.EPIC, 1))
	Session.wear_skin(ItemData.Slot.ARMOR, GearSkin.find(&"warrior_dragon"))
	player.show_sheet(Session.sheet())
	for mesh: MeshInstance3D in player.visual.meshes():
		if mesh.visible and String(mesh.name).begins_with("Set"):
			check("lava" in mesh.mesh.resource_path, "the skin covers %s" % mesh.name)
	player.queue_free()
	await tree.process_frame
	Session.reset()


## A skin that is another body has the bones and the clips of the class, keeps the weapon and leaves no trace when it goes.
func test_a_skin_can_be_another_body() -> void:
	Session.reset()
	var player: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	tree.root.add_child(player)
	await wait_ticks(2)
	for hero: HeroClass in Session.CLASSES:
		for skin: GearSkin in GearSkin.of(hero, ItemData.Slot.ARMOR):
			if skin.body_path == "":
				continue
			Session.choose(hero)
			player.become(hero)
			var visual: CharacterVisual = player.visual
			var own: PackedStringArray = _body_of(visual)
			var lengths: Dictionary[String, float] = _clips_of(visual)
			check(Session.has_skin(skin), "%s is there from the start" % skin.id)
			Session.wear_skin(ItemData.Slot.ARMOR, skin)
			visual.play(&"idle")
			await wait_ticks(2)
			var moving: StringName = visual.current_clip()
			var held: int = visual.weapon_meshes().size()
			player.show_sheet(Session.sheet())
			await wait_ticks(2)
			check(visual.get_node(^"Model").scene_file_path == skin.body_path, "%s is another body" % skin.id)
			check(visual.current_clip() == moving, "%s goes on with the clip" % skin.id)
			var now: PackedStringArray = _body_of(visual)
			for bone: String in own:
				check(now.has(bone) or bone.begins_with("skirt") or bone.begins_with("hair_"), "%s has no bone %s" % [skin.id, bone])
			var worn: Dictionary[String, float] = _clips_of(visual)
			for clip: String in lengths:
				check(worn.has(clip) and absf(worn[clip] - lengths[clip]) < 0.02, "%s: the clip %s has the same length" % [skin.id, clip])
			check(visual.meshes().all(func(mesh: MeshInstance3D) -> bool: return mesh.name != &"Helm"), "%s is not made of pieces" % skin.id)
			check(visual.weapon_meshes().size() == held, "%s holds the weapon" % skin.id)
			var arrived: HeroSheet = HeroSheet.from_data(JSON.parse_string(JSON.stringify(Session.sheet().to_data())))
			check(arrived.body_path() == skin.body_path, "%s is seen by the others" % skin.id)
			Session.wear_skin(ItemData.Slot.ARMOR, null)
			player.show_sheet(Session.sheet())
			await wait_ticks(1)
			check(visual.get_node(^"Model").scene_file_path == hero.model_path and _body_of(visual) == own, "%s: the body of the class comes back" % skin.id)
	player.queue_free()
	await tree.process_frame
	Session.reset()


## The shadow takes the whole body, and nothing of it stays when it goes.
func test_the_shadow_covers_the_body_and_goes_away() -> void:
	Session.reset()
	var player: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	tree.root.add_child(player)
	await wait_ticks(2)
	var hero: HeroClass = Session.find_class("algoz")
	Session.choose(hero)
	player.become(hero)
	var visual: CharacterVisual = player.visual
	var before: Array[Material] = _paints_of(visual)
	var bones: int = visual.skeleton().get_child_count()
	Session.wear_skin(ItemData.Slot.ARMOR, GearSkin.find(&"algoz_wraith"))
	player.show_sheet(Session.sheet())
	await wait_ticks(2)
	check(_paints_of(visual).all(func(paint: Material) -> bool: return paint is ShaderMaterial and (paint as ShaderMaterial).shader == LivingShadow.BODY), "all of the body is shadow")
	check(visual.find_children("*", "GPUParticles3D", true, false).size() == LivingShadow.SOURCES.size(), "the smoke rises from it")
	Session.wear_skin(ItemData.Slot.ARMOR, null)
	player.show_sheet(Session.sheet())
	await wait_ticks(2)
	check(_paints_of(visual) == before, "the paint of before comes back")
	check(visual.find_children("*", "GPUParticles3D", true, false).is_empty() and visual.skeleton().get_child_count() == bones, "and no smoke stays")
	Session.wear_skin(ItemData.Slot.ARMOR, GearSkin.find(&"algoz_wraith"))
	player.show_sheet(Session.sheet())
	Session.choose(Session.CLASSES[0])
	player.become(Session.CLASSES[0])
	await wait_ticks(2)
	check(visual.find_children("*", "LivingShadow", true, false).is_empty(), "another class does not take the shadow")
	player.queue_free()
	await tree.process_frame
	Session.reset()


func _paints_of(visual: CharacterVisual) -> Array[Material]:
	var found: Array[Material] = []
	for mesh: MeshInstance3D in visual.meshes():
		for surface: int in mesh.mesh.get_surface_count():
			found.append(mesh.get_active_material(surface))
	return found


func _body_of(visual: CharacterVisual) -> PackedStringArray:
	var bones: PackedStringArray = []
	for i: int in visual.skeleton().get_bone_count():
		bones.append(visual.skeleton().get_bone_name(i))
	return bones


func _clips_of(visual: CharacterVisual) -> Dictionary[String, float]:
	var found: Dictionary[String, float] = {}
	var player: AnimationPlayer = visual.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for clip: String in player.get_animation_list():
		found[clip] = player.get_animation(clip).length
	return found


## The paint of each part, without the lights, which follow the rarity of the armor.
func _paints(visual: CharacterVisual) -> Array[Material]:
	var paints: Array[Material] = []
	for mesh: MeshInstance3D in visual.meshes():
		for surface: int in mesh.mesh.get_surface_count():
			if mesh.visible and mesh.mesh.surface_get_material(surface).resource_name != "glow":
				paints.append(mesh.get_active_material(surface))
	return paints


func test_the_silver_knight_is_a_look_of_the_warrior_for_everybody() -> void:
	var skin: GearSkin = GearSkin.find(&"warrior_silver")
	check(skin != null and skin.hero == &"warrior" and skin.is_free(), "the silver knight is not there for everybody")
	var woman: BodyLook = BodyLook.make(BodyLook.FEMALE, &"braid", true)
	check(woman.set_path(BodyLook.SILVER) == BodyLook.new().set_path(BodyLook.SILVER), "his armor is one file for both")
	check(ResourceLoader.exists(woman.set_path(BodyLook.SILVER)), "the file of the silver knight is missing")
	var hero: HeroClass = Session.find_class("warrior")
	var visual: CharacterVisual = CharacterVisual.new()
	var body: Node = hero.model.instantiate()
	body.name = "Model"
	visual.add_child(body)
	tree.root.add_child(visual)
	var bones: int = visual.skeleton().get_bone_count()
	visual.wear(Rarity.COMMON, BodyLook.SILVER)
	check(visual._plume != null and visual._plume.active and visual._coat.active, "the plume and the coat do not move")
	check(visual.skeleton().get_bone_count() == bones + 6, "the bones of the plume did not come")
	visual.wear(Rarity.COMMON)
	check(not visual._plume.active and not visual._coat.active, "they go on moving without him")
	visual.wear(Rarity.COMMON, BodyLook.SILVER)
	check(visual.skeleton().get_bone_count() == bones + 6, "the bones come only once")
	visual.queue_free()
