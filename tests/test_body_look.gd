extends TestCase


func test_every_choice_has_its_files_and_its_name() -> void:
	for sex: StringName in BodyLook.SEXES:
		for hair: StringName in BodyLook.HAIRS:
			var look: BodyLook = BodyLook.make(sex, hair, false)
			for rarity: int in [-1, Rarity.LEGENDARY]:
				check(ResourceLoader.exists(look.hair_path(rarity)), "no file for the hair: %s" % look.hair_path(rarity))
			check(tr(BodyLook.hair_key(hair)) != String(BodyLook.hair_key(hair)), "the hair %s has no name" % hair)
			for rarity: int in [-1, Rarity.COMMON, Rarity.RARE, Rarity.EPIC, Rarity.LEGENDARY]:
				check(ResourceLoader.exists(look.set_path(rarity)), "no file for the set: %s" % look.set_path(rarity))
		for mask: StringName in BodyLook.MASKS:
			var masked: BodyLook = BodyLook.make(sex, &"", false, mask)
			check(masked.mask_path() == "" if mask == BodyLook.MASKS[0] else ResourceLoader.exists(masked.mask_path()), "no file for the mask: %s" % masked.mask_path())
			check(tr(BodyLook.mask_key(mask)) != String(BodyLook.mask_key(mask)), "the mask %s has no name" % mask)
		check(ResourceLoader.exists(BodyLook.make(sex, &"", true).head_path()), "no head for %s" % sex)


func test_the_look_goes_to_the_save_and_comes_back() -> void:
	Session.reset()
	Session.body_look = BodyLook.make(BodyLook.FEMALE, BodyLook.HAIRS[-1], false, BodyLook.MASKS[-1])
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Session.to_data()))
	Session.reset()
	check(Session.body_look.is_same(BodyLook.new()), "a new match did not start with a new look")
	Session.from_data(saved)
	check(Session.body_look.is_same(BodyLook.make(BodyLook.FEMALE, BodyLook.HAIRS[-1], false, BodyLook.MASKS[-1])), "the look did not come back: %s" % Session.body_look.to_data())
	Session.reset()


func test_a_save_without_a_look_or_with_a_broken_one_is_the_man_with_the_helm() -> void:
	for body: Variant in [null, 3.0, "x", {}, {"sex": "dragon", "hair": "none", "helm": null, "mask": "none of these"}]:
		Session.reset()
		Session.from_data({"class": "warrior", "body": body})
		check(Session.body_look.is_same(BodyLook.new()), "%s became %s" % [body, Session.body_look.to_data()])
	Session.reset()
	Session.from_data({"class": "warrior", "level": 7.0})
	check(Session.level == 7 and Session.body_look.is_same(BodyLook.new()), "an old save lost its progress or its look")
	check(Session.body_look.set_path(-1).ends_with("set_eagle_male.glb"), "the first armor of an old save changed")
	Session.reset()


func test_the_body_wears_every_choice_and_goes_back() -> void:
	var player: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	tree.root.add_child(player)
	await wait_ticks(2)
	var visual: CharacterVisual = player.visual
	for sex: StringName in BodyLook.SEXES:
		for rarity: int in [-1, Rarity.EPIC, Rarity.LEGENDARY]:
			for shows_helm: bool in [true, false]:
				player.try_look(BodyLook.make(sex, BodyLook.HAIRS[0], shows_helm, BodyLook.MASKS[-1]), rarity)
				await wait_ticks(2)
				var bare: Array[Node] = visual.find_children("Bare*", "MeshInstance3D", true, false)
				check(bare.size() == (0 if shows_helm else 2 + int(BodyLook.MASKS.size() > 1)), "%s %d helm %s has %d parts of the head" % [sex, rarity, shows_helm, bare.size()])
				for piece: StringName in CharacterVisual.PIECES:
					var seen: int = 0
					for mesh: MeshInstance3D in visual.meshes():
						seen += int(mesh.visible and String(mesh.name).trim_prefix("Set").trim_prefix("Bare") == String(piece))
					check(seen == 1, "%s %d helm %s shows %s %d times" % [sex, rarity, shows_helm, piece, seen])
	player.try_look(BodyLook.new(), -1)
	await wait_ticks(2)
	check(visual.find_children("Bare*", "MeshInstance3D", true, false).is_empty(), "something stayed on the body")
	player.queue_free()
	await tree.process_frame


func test_the_screen_changes_and_gives_the_look() -> void:
	var screen: BodyScreen = BodyScreen.new()
	tree.root.add_child(screen)
	var seen: Array = []
	screen.previewed.connect(func(look: BodyLook, rarity: int) -> void: seen.append([look.sex, look.hair, look.shows_helm, rarity]))
	var given: Array[BodyLook] = []
	screen.ask(BodyLook.new(), -1, &"BODY_START", func(look: BodyLook) -> void: given.append(look))
	screen.opened()
	check(seen == [[BodyLook.MALE, BodyLook.HAIRS[0], true, -1]], "it did not start with the look of now: %s" % [seen])
	screen._sex.pressed.emit()
	screen._hair.pressed.emit()
	check(seen[-1][0] == BodyLook.FEMALE and not seen[-1][2], "the hair stayed under the helm")
	for i: int in BodyScreen.ARMORS.size():
		screen._armor.pressed.emit()
	check(seen[-1][3] == -1, "the armors do not go around")
	screen._done.pressed.emit()
	check(given.size() == 1 and given[0].sex == BodyLook.FEMALE and not given[0].shows_helm, "the choice was not given")
	screen.queue_free()
	await tree.process_frame
