extends TestCase
## The ring: ways, gates and packs, with a hero that walks the laps by himself.

const LAPS: int = 3
const WALK_TICKS: int = 3600


func _open_kingdom(spawns: bool) -> Kingdom:
	Session.reset()
	var kingdom: Kingdom = (load("res://scenes/areas/kingdom.tscn") as PackedScene).instantiate()
	kingdom.spawns_waves = spawns
	tree.root.add_child(kingdom)
	kingdom.player.view_yaw = 0.0
	await wait_ticks(20)
	return kingdom


func _close(kingdom: Kingdom) -> void:
	for action: StringName in [&"move_left", &"move_right", &"move_forward", &"move_back"]:
		Input.action_release(action)
	kingdom.queue_free()
	await tree.process_frame


func _way(kingdom: Kingdom, from: Vector3, to: Vector3) -> PackedVector3Array:
	return NavigationServer3D.map_get_path(kingdom.get_world_3d().navigation_map, from, to, true)


func test_every_place_of_a_pack_has_a_way_to_the_player() -> void:
	var kingdom: Kingdom = await _open_kingdom(false)
	check(kingdom.player.is_on_floor(), "the hero starts on the ground")
	var before: Vector3 = kingdom.player.global_position
	for number: int in range(1, 9):
		kingdom.wave = number
		var back: Vector3 = Kingdom.STAGES[number - 1]["back"]
		var way: PackedVector3Array = _way(kingdom, before, back)
		check(not way.is_empty() and Vector2(way[-1].x - back.x, way[-1].z - back.z).length() < 0.6, "stage %d can be reached from the one before" % number)
		kingdom.player.global_position = back
		for round_number: int in 6:
			var places: PackedVector3Array = kingdom._places(1 if number == 8 else Arena.MAX_ACTIVE)
			for where: Vector3 in places:
				way = _way(kingdom, where, back)
				check(not way.is_empty() and Vector2(way[-1].x - back.x, way[-1].z - back.z).length() < 0.6, "stage %d: %s has a way" % [number, where])
				check(where.distance_to(back) > 4.0, "stage %d: %s is not on top of the player" % [number, where])
		before = back
	await _close(kingdom)


func _walk(kingdom: Kingdom, to: Vector3) -> void:
	var player: Player = kingdom.player
	var way: PackedVector3Array = _way(kingdom, player.global_position, to)
	var next: Vector3 = way[mini(1, way.size() - 1)] if not way.is_empty() else to
	for i: int in range(1, way.size()):
		next = way[i]
		if Vector2(next.x - player.global_position.x, next.z - player.global_position.z).length() > 0.4:
			break
	var side: Vector2 = Vector2(next.x - player.global_position.x, next.z - player.global_position.z).normalized()
	_push(&"move_left", &"move_right", side.x)
	_push(&"move_forward", &"move_back", side.y)


func _push(less: StringName, more: StringName, value: float) -> void:
	Input.action_press(more, maxf(value, 0.0))
	Input.action_press(less, maxf(-value, 0.0))


func test_the_hero_walks_three_laps_and_every_gate_opens() -> void:
	var kingdom: Kingdom = await _open_kingdom(true)
	var cleared: Array[int] = []
	var places: Array[StringName] = [kingdom.place]
	kingdom.wave_cleared.connect(func(number: int) -> void: cleared.append(number))
	kingdom.place_changed.connect(func(place: StringName, _sound: StringName) -> void: places.append(place))
	var stuck: int = 0
	while kingdom.wave <= LAPS * Arena.WAVES_PER_DANGER and stuck < WALK_TICKS:
		var before: int = kingdom.wave
		kingdom.player.health.heal(100000)
		if kingdom.alive_enemies() > 0:
			for enemy: Node in tree.get_nodes_in_group(&"enemies"):
				if (enemy as Enemy).is_alive() and randf() < 0.02:
					(enemy as Enemy).hurtbox.take(Hit.new(1000000, Vector3.FORWARD, 1.0))
			_push(&"move_left", &"move_right", 0.0)
			_push(&"move_forward", &"move_back", 0.0)
		else:
			var middle: Vector2 = (Kingdom.STAGES[kingdom.stage() - 1]["wakes"] as Rect2).get_center()
			_walk(kingdom, Vector3(middle.x, kingdom.player.global_position.y, middle.y))
		await wait_ticks(1)
		stuck = 0 if kingdom.wave != before else stuck + 1
	check(stuck < WALK_TICKS, "nothing stops the lap: wave %d, hero at %s" % [kingdom.wave, kingdom.player.global_position])
	check(cleared.size() == LAPS * Arena.WAVES_PER_DANGER - (LAPS - 1), "%d packs fell" % cleared.size())
	for data: Dictionary in Kingdom.PLACES:
		check(places.has(data["name"]), "went through %s" % data["name"])
	await _close(kingdom)


func test_a_fight_closes_the_ways_and_a_fall_brings_him_back() -> void:
	var kingdom: Kingdom = await _open_kingdom(true)
	kingdom.wave = 5
	kingdom._wait_ticks = 0
	kingdom.player.global_position = Vector3(38, 3.1, -44)
	await wait_ticks(30)
	check(kingdom.alive_enemies() > 0, "the pack of the cemetery woke up")
	var closed: Array = kingdom._curtains.filter(func(curtain: Dictionary) -> bool: return curtain["closed"])
	check(closed.size() >= 2, "both ways of the cemetery are closed")
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		check(absf((enemy as Enemy).global_position.y - 3.0) < 0.8, "the enemy stands on the high ground")
	var lost: Enemy = tree.get_first_node_in_group(&"enemies")
	lost.global_position = Vector3(38, 2.6, -29)
	await wait_ticks(Kingdom.PLACE_TICKS + 2)
	check(not kingdom._is_cut_off(lost.global_position), "who stays behind the mist comes back")
	kingdom.player.health.damage(1000000)
	await wait_ticks(Arena.RESPAWN_TICKS + 20)
	check(kingdom.player.global_position.distance_to(Kingdom.STAGES[4]["back"]) < 2.0, "comes back at the entrance: %s" % kingdom.player.global_position)
	check(kingdom.wave == 5, "the same pack waits")
	await _close(kingdom)
