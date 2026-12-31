extends TestCase
## The light of what is collected: it pays once, reaches the hero and leaves nothing behind.

var _arena: Arena


func _open() -> void:
	Session.reset()
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	await wait_ticks(10)


func _close() -> void:
	_arena.queue_free()
	Session.reset()
	await tree.process_frame


func _lights() -> int:
	return _arena.effects.get_children().filter(func(node: Node) -> bool: return node is LightRibbons and not node.is_queued_for_deletion()).size()


func test_experience_runs_into_the_hero_even_when_the_hero_moves() -> void:
	await _open()
	_arena.effects.xp_wisps(Vector3(0.0, 0.0, -6.0), _arena.player, 10)
	var wisps: XpWisps = _arena.effects.get_children().filter(func(node: Node) -> bool: return node is XpWisps)[0]
	var came: Array[int] = [0]
	wisps.arrived.connect(func() -> void: came[0] += 1)
	var amount: int = wisps.strands.size()
	_arena.player.global_position += Vector3(3.0, 0.0, 2.0)
	await wait_ticks(100)
	check(amount >= 1 and came[0] == amount, "all of them arrive, %d of %d" % [came[0], amount])
	check(_lights() == 0, "no light is left")
	await _close()


func test_a_big_pack_has_a_limit_of_lights() -> void:
	await _open()
	for i: int in 40:
		_arena.effects.xp_wisps(Vector3(i * 0.2, 0.0, -5.0), _arena.player, 10)
	check(_lights() == Effects.MOST_WISPS, "the limit holds, got %d" % _lights())
	await _close()


func test_each_kind_pays_once_and_its_light_ends() -> void:
	await _open()
	for rarity: int in 4:
		_arena.drop(Pickup.Kind.ITEM, Vector3(2.0, 0.0, -2.0), 0, ItemInstance.new(Session.CATALOG.options(ItemData.Slot.AMULET, rarity)[0], rarity, 0))
	_arena.drop(Pickup.Kind.GOLD, Vector3(1.0, 0.0, 0.0), 7)
	_arena.drop(Pickup.Kind.ORB, Vector3(-1.0, 0.0, 0.0))
	await wait_ticks(330)
	check(_arena.get_node("Pickups").get_child_count() == 0, "everything was collected")
	check(Session.inventory.bag.size() == 4 and Session.gold == 7, "each one once: %d items, %d gold" % [Session.inventory.bag.size(), Session.gold])
	check(_lights() == 0, "no light is left")
	await _close()


func test_the_bar_of_experience_waits_and_adds_up() -> void:
	var bar: HudBar = HudBar.new()
	bar.part = 0.2
	bar.gather(0.2, 0.75, 0.35)
	bar.part = 0.5
	bar.gather(0.3, 0.75, 0.35)
	check(is_zero_approx(bar._gift_from), "the first one is not shown early")
	bar.free()
	await tree.process_frame
