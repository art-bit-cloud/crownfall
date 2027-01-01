extends TestCase
## The pieces of the sets on the body of every class (BodyKits): what he puts on is what is seen.

const SLOTS: Array[ItemData.Slot] = [ItemData.Slot.HELM, ItemData.Slot.ARMOR, ItemData.Slot.GLOVES]


func _wear(mix: Vector3i) -> void:
	for i: int in 3:
		Session.inventory.equipped[SLOTS[i]] = ItemInstance.make(Session.CATALOG.piece(mix[i], SLOTS[i]), Rarity.RARE, 1)


func _player() -> Player:
	Session.reset()
	var player: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	tree.root.add_child(player)
	return player


func _done(player: Player) -> void:
	player.queue_free()
	await tree.process_frame
	Session.reset()


## The visible meshes of the body by name.
func _seen(visual: CharacterVisual) -> Dictionary[StringName, MeshInstance3D]:
	var found: Dictionary[StringName, MeshInstance3D] = {}
	for mesh: MeshInstance3D in visual.meshes():
		if mesh.visible:
			check(not found.has(mesh.name), "%s only once" % mesh.name)
			found[mesh.name] = mesh
	return found


func test_every_mix_shows_each_piece() -> void:
	var player: Player = _player()
	await wait_ticks(2)
	for hero: HeroClass in Session.CLASSES:
		if not BodyKits.has(hero.id):
			continue
		Session.choose(hero)
		player.become(hero)
		for n: int in 27:
			var mix: Vector3i = Vector3i(n / 9, n / 3 % 3, n % 3)
			_wear(mix)
			player.show_sheet(HeroSheet.from_data(JSON.parse_string(JSON.stringify(Session.sheet().to_data()))))
			var seen: Dictionary[StringName, MeshInstance3D] = _seen(player.visual)
			var tag: String = "%s %s" % [hero.id, mix]
			check(player.visual.get_node(^"Model").scene_file_path == BodyKits.body_of(hero.id, ItemData.SET_LOOKS[mix.y]), "%s: the chest brings its body" % tag)
			if mix.x == mix.y and mix.y == mix.z:
				check(seen.has(&"Body") and not seen.has(&"SetChest"), "%s: a whole set is the body without cuts" % tag)
				continue
			check(not seen.has(&"Body"), "%s: no body under the pieces" % tag)
			for i: int in 3:
				var piece: StringName = [&"SetHelm", &"SetChest", &"SetArms"][i]
				var look: int = ItemData.SET_LOOKS[mix[i]]
				check(seen.has(piece), "%s: %s is seen" % [tag, piece])
				if not seen.has(piece):
					continue
				check(seen[piece].mesh.resource_path.begins_with(BodyKits.pieces_of(hero.id, look)), "%s: %s comes from %s" % [tag, piece, seen[piece].mesh.resource_path])
				check(seen[piece].get_meta(&"dyes", []) == BodyKits.dyes_of(hero.id, look), "%s: %s has its dye" % [tag, piece])
				var skeleton: Skeleton3D = player.visual.skeleton()
				for b: int in seen[piece].skin.get_bind_count():
					check(skeleton.find_bone(seen[piece].skin.get_bind_name(b)) >= 0, "%s: %s has no bone %s" % [tag, piece, seen[piece].skin.get_bind_name(b)])
	await _done(player)


## The paint is found by the name of the image, and an image that came twice would take twice the memory.
func test_the_pieces_share_the_images_of_the_body() -> void:
	for hero: StringName in BodyKits.KITS:
		for look: int in ItemData.SET_LOOKS:
			var images: Array[String] = []
			for path: String in [BodyKits.body_of(hero, look), BodyKits.pieces_of(hero, look)]:
				check(ResourceLoader.exists(path), "%s is there" % path)
				var source: Node = (load(path) as PackedScene).instantiate()
				for node: Node in source.find_children("*", "MeshInstance3D", true, false):
					var mesh: Mesh = (node as MeshInstance3D).mesh
					for i: int in mesh.get_surface_count():
						var paint: BaseMaterial3D = mesh.surface_get_material(i) as BaseMaterial3D
						for image: Texture2D in [paint.albedo_texture, paint.normal_texture, paint.roughness_texture, paint.emission_texture]:
							if image == null:
								continue
							if path.ends_with("_pieces.glb"):
								check(images.has(image.resource_path), "%s has an image of its own: %s" % [path, image.resource_path])
							else:
								images.append(image.resource_path)
				source.free()


func test_a_skin_covers_the_three() -> void:
	var player: Player = _player()
	await wait_ticks(2)
	for hero: HeroClass in Session.CLASSES:
		if not BodyKits.has(hero.id):
			continue
		Session.choose(hero)
		player.become(hero)
		_wear(Vector3i(1, 0, 2))
		for skin: GearSkin in GearSkin.of(hero, ItemData.Slot.ARMOR):
			Session.learn_skin(skin)
			Session.wear_skin(ItemData.Slot.ARMOR, skin)
			player.show_sheet(Session.sheet())
			var seen: Dictionary[StringName, MeshInstance3D] = _seen(player.visual)
			check(seen.has(&"Body") and not seen.has(&"SetHelm"), "%s covers the pieces" % skin.id)
	await _done(player)


func test_a_new_piece_takes_the_skin_off() -> void:
	Session.reset()
	Session.choose(Session.find_class("ninja"))
	Session.wear_skin(ItemData.Slot.ARMOR, GearSkin.find(&"ninja_first"))
	check(Session.worn_skin(ItemData.Slot.ARMOR) != null, "he wears the skin")
	var sword: ItemInstance = ItemInstance.make(Session.CATALOG.find(&"sword_light"), Rarity.UNCOMMON, 1)
	Session.collect(sword)
	Session.equip(sword)
	check(Session.worn_skin(ItemData.Slot.ARMOR) != null, "a weapon leaves it there")
	var helm: ItemInstance = ItemInstance.make(Session.CATALOG.find(&"helm_steel"), Rarity.RARE, 1)
	Session.collect(helm)
	Session.equip(helm)
	check(Session.worn_skin(ItemData.Slot.ARMOR) == null, "the helm is seen")
	Session.reset()


## The chest changes the whole body in the middle of a fight, and nothing of before is lost or left.
func test_the_chest_changes_and_comes_back() -> void:
	var player: Player = _player()
	await wait_ticks(2)
	for hero: HeroClass in Session.CLASSES:
		if not BodyKits.has(hero.id):
			continue
		Session.choose(hero)
		player.become(hero)
		_wear(Vector3i(0, 0, 1))
		player.show_sheet(Session.sheet())
		var before: Array = _seen(player.visual).keys()
		var total: int = player.visual.meshes().size()
		var held: int = player.visual.weapon_meshes().size()
		# The player stands still and would go back to the idle clip by himself in the next tick.
		player.visual.play(&"run")
		_wear(Vector3i(0, 1, 1))
		player.show_sheet(Session.sheet())
		check(player.visual.current_clip() == "run", "%s goes on running" % hero.id)
		await wait_ticks(1)
		check(player.visual.weapon_meshes().size() == held, "%s keeps the weapon" % hero.id)
		_wear(Vector3i(0, 0, 1))
		player.show_sheet(Session.sheet())
		await wait_ticks(1)
		check(_seen(player.visual).keys() == before and player.visual.meshes().size() == total, "%s is as before" % hero.id)
	await _done(player)


## The gauntlets hide the hands of the fighter, in one piece or in many.
func test_the_gauntlets_hide_the_hands() -> void:
	var player: Player = _player()
	await wait_ticks(2)
	var fighter: HeroClass = Session.find_class("fighter")
	Session.choose(fighter)
	player.become(fighter)
	for mix: Vector3i in [Vector3i(0, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 0, 1), Vector3i(1, 1, 1)]:
		_wear(mix)
		Session.wear_skin(ItemData.Slot.WEAPON, null)
		player.show_sheet(Session.sheet())
		var seen: Dictionary[StringName, MeshInstance3D] = _seen(player.visual)
		check(not seen.has(&"Hands") and not seen.has(&"SetHands"), "%s: hidden by the gauntlets" % mix)
		Session.wear_skin(ItemData.Slot.WEAPON, GearSkin.find(&"fighter_bare"))
		player.show_sheet(Session.sheet())
		seen = _seen(player.visual)
		check(seen.has(&"Hands") != seen.has(&"SetHands"), "%s: one pair of bare hands, seen %s of %s, covered %s" % [mix, seen.keys(), player.visual.meshes().map(func(m: MeshInstance3D) -> StringName: return m.name), player.visual._covered])
	await _done(player)


## Each class calls its pieces by other names.
func test_every_piece_has_a_name_and_a_picture() -> void:
	Session.reset()
	var names: Dictionary[String, String] = {}
	for hero: HeroClass in Session.CLASSES:
		if not BodyKits.has(hero.id):
			continue
		Session.choose(hero)
		for armor_set: int in 3:
			for slot: ItemData.Slot in SLOTS:
				var item: ItemInstance = ItemInstance.make(Session.CATALOG.piece(armor_set, slot), Rarity.RARE, 1)
				var key: String = item.name_key()
				check(key.begins_with("ITEM_%s_" % String(hero.id).to_upper()), "%s %s has a name" % [hero.id, item.data.id])
				var text: String = TranslationServer.translate(key)
				check(not names.has(text), "%s is the name of %s and of %s" % [text, names.get(text, ""), key])
				names[text] = key
				check(TranslationServer.translate(item.story_key()) != item.story_key(), "%s has a story" % key)
				check(ItemArt.of(item).resource_path.ends_with("pieces/%s/%s.png" % [hero.id, item.data.id]), "%s has a picture" % key)
	Session.reset()


## The hat cuts a helm of another body where it is seen, and not where that body had it.
func test_a_helm_of_another_body_is_cut_where_it_is_seen() -> void:
	var player: Player = _player()
	await wait_ticks(2)
	for hero: HeroClass in Session.CLASSES:
		if not BodyKits.has(hero.id):
			continue
		Session.choose(hero)
		player.become(hero)
		for mix: Vector3i in [Vector3i(1, 0, 0), Vector3i(0, 1, 1)]:
			_wear(mix)
			player.show_sheet(Session.sheet())
			var helm: MeshInstance3D = _seen(player.visual)[&"SetHelm"]
			var skeleton: Skeleton3D = player.visual.skeleton()
			for i: int in helm.skin.get_bind_count():
				if helm.skin.get_bind_name(i) == &"head":
					var head: Vector3 = helm.skin.get_bind_pose(i).affine_inverse().origin
					var seen: Vector3 = skeleton.get_bone_global_rest(skeleton.find_bone(&"head")).origin
					check((player.visual._into_own_body(helm) * head).distance_to(seen) < 0.001, "%s %s: the head of the helm is the one of the body" % [hero.id, mix])
	await _done(player)
