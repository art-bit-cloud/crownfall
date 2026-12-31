extends TestCase
## The game of the open world: each kind does what its nature says, pays when it falls, and the herd comes back.


func _open() -> Main:
	Expedition.has_animals = true
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.starts_in_menu = false
	tree.root.add_child(main)
	await wait_ticks(2)
	main.start_world()
	# the packs live in some of the same glades
	main.expedition.beaten.fill(true)
	await wait_ticks(5)
	# only the ones that the test calls
	main.expedition.herds.set_physics_process(false)
	main.expedition.herds.gather()
	await wait_ticks(5)
	return main


func _close(main: Main) -> void:
	Expedition.has_animals = false
	Session.is_saving = false
	tree.paused = false
	main.queue_free()
	await wait_ticks(5)
	Session.reset()


func _call(main: Main, scene: PackedScene, away: float) -> Animal:
	var where: Vector3 = main.player.global_position + Vector3(0.0, 0.0, away)
	var spot: Vector3 = main.field.to_local(where)
	return main.arena.spawn_enemy(main.arena.to_local(main.field.ground_point(spot.x, spot.z)) + Vector3.UP * 0.05, scene) as Animal


func test_every_animal_has_its_clips() -> void:
	for scene: PackedScene in [Herds.WOLF, Herds.STAG, Herds.BOAR]:
		var animal: Animal = scene.instantiate()
		var clips: AnimationPlayer = animal.find_children("*", "AnimationPlayer", true, false)[0]
		for clip: StringName in [&"idle", &"walk", &"run", &"graze", &"hurt", &"death"]:
			check(clips.has_animation(clip), "%s has %s" % [animal.name, clip])
		for attack: AttackData in animal.data.attacks:
			check(clips.has_animation(attack.animation), "%s has %s" % [animal.name, attack.animation])
		animal.free()


func test_the_stag_runs_and_the_boar_minds_its_life() -> void:
	var main: Main = await _open()
	var stag: Animal = _call(main, Herds.STAG, 9.0)
	var boar: Animal = _call(main, Herds.BOAR, 7.0)
	await wait_ticks(90)
	check(stag.mood == Animal.Mood.FLEE, "the stag flees")
	check(stag.global_position.distance_to(main.player.global_position) > 11.0, "and gets away: %.1f m" % stag.global_position.distance_to(main.player.global_position))
	check(boar.mood == Animal.Mood.CALM, "the boar does not mind him")
	boar.hurtbox.take(Hit.new(10, Vector3.BACK, 1.0))
	await wait_ticks(5)
	check(boar.mood == Animal.Mood.HUNT, "until it is struck")
	await _close(main)


func test_the_wolf_and_the_boar_strike() -> void:
	for scene: PackedScene in [Herds.WOLF, Herds.BOAR]:
		var main: Main = await _open()
		main.arena.director.camera = null
		var animal: Animal = _call(main, scene, 9.0)
		await wait_ticks(3)
		animal.rouse()
		var full: int = main.player.health.health
		for i: int in 900:
			await wait_ticks(1)
			if main.player.health.health < full:
				break
		check(main.player.health.health < full, "%s hurts who stands still" % animal.name)
		await _close(main)


func test_a_herd_pays_and_comes_back() -> void:
	var main: Main = await _open()
	var herds: Herds = main.expedition.herds
	var world: OpenWorld = main.field
	var at: Vector2 = Herds.PLACES[0][0]
	main.player.respawn(world.ground_point(at.x, at.y - 50.0))
	world.prepare(at)
	await wait_ticks(3)
	herds.set_physics_process(true)
	await wait_ticks(5)
	check(herds.herds[0].size() == 3, "the herd stands when he comes")
	check(herds.alive() <= Herds.MOST, "never too many at once: %d" % herds.alive())
	var before: int = Session.xp
	for animal: Animal in herds.herds[0].duplicate():
		animal.hurtbox.take(Hit.new(100000000, Vector3.FORWARD, 1.0))
	await wait_ticks(5)
	check(Session.xp != before, "it gives experience")
	check(herds.herds[0].is_empty() and herds.waits[0] > 80.0, "the place stays empty for a while")
	herds.waits[0] = 0.05
	await wait_ticks(20)
	check(herds.herds[0].size() == 3, "and then it comes back")
	await _close(main)


func test_a_battle_drives_the_herd_away() -> void:
	var main: Main = await _open()
	var herds: Herds = main.expedition.herds
	var battles: Battles = main.expedition.battles
	battles.set_physics_process(false)
	var at: Vector2 = Herds.PLACES[3][0]
	main.player.respawn(main.field.ground_point(at.x, at.y - 50.0))
	main.field.prepare(at)
	await wait_ticks(3)
	battles.start(Battles.PLACES[4], Battles.SIDES[2])
	herds.set_physics_process(true)
	await wait_ticks(5)
	check(herds.herds[3].is_empty(), "no herd in the middle of a battle")
	battles.finish()
	await wait_ticks(5)
	check(herds.herds[3].size() == 3, "it comes when the battle is over")
	battles.start(Battles.PLACES[4], Battles.SIDES[2])
	await wait_ticks(5)
	check(herds.herds[3].is_empty(), "and goes when another starts, far from the hero")
	battles.finish()
	battles.reserved = [at + Vector2(20.0, 0.0)]
	await wait_ticks(5)
	check(herds.herds[3].is_empty(), "nor beside a place that the mages asked for")
	battles.reserved = []
	await wait_ticks(5)
	check(herds.herds[3].size() == 3, "and it comes back after that")
	await _close(main)


func test_wolves_eat_a_carcass_and_go_back_to_it() -> void:
	var main: Main = await _open()
	var herds: Herds = main.expedition.herds
	herds.set_physics_process(false)
	herds._raise(0)
	herds._raise(1)
	check(not herds.herds[0].is_empty() and herds.carcasses[0] == null and herds.carcasses[1] == null, "stags and boars have no carcass")
	herds.gather()
	# the pack of four, to use every seat
	var index: int = 7
	var at: Vector2 = Herds.PLACES[index][0]
	main.field.prepare(at)
	main.player.respawn(main.field.ground_point(at.x, at.y - 50.0))
	await wait_ticks(3)
	herds._raise(index)
	var meal: Carcass = herds.carcasses[index]
	var pack: Array = herds.herds[index]
	check(meal != null and pack.size() == Carcass.SEATS.size(), "four wolves and their carcass")
	await wait_ticks(60)
	for wolf: Animal in pack:
		check(wolf._is_at_meal() and wolf.visual.current_clip() == "graze", "a wolf eats in its place: %s" % wolf.visual.current_clip())
		check(wolf.get_facing().dot(meal.way_from(wolf.seat_at_meal)) > 0.95, "and looks at the meat")
		wolf._calm_ticks = 100000
	for wolf: Animal in pack:
		# it has had enough and goes for a walk by itself
		wolf._calm_ticks = 1
		await wait_ticks(2)
		check(not wolf._eats and wolf._goal != Vector3.INF, "it leaves the meal")
		# hungry again, on the other side of the body
		wolf.global_position = _on_ground(main, meal.global_position + meal.way_from(wolf.seat_at_meal) * 4.0)
		for i: int in 200:
			wolf._rest()
			if wolf._eats:
				break
		check(wolf._goal.distance_to(meal.seat(wolf.seat_at_meal)) < 0.01, "hunger sends it to its place")
		var nearest: float = INF
		for i: int in Animal.MEAL_WALK_LIMIT:
			await wait_ticks(1)
			nearest = minf(nearest, wolf._flat(wolf.global_position - meal.global_position).length())
			if wolf._goal == Vector3.INF:
				break
		check(wolf._is_at_meal() and wolf._eats, "seat %d: who went for a walk comes back" % wolf.seat_at_meal)
		check(nearest > 0.55, "seat %d: around the body, not through it: %.2f m" % [wolf.seat_at_meal, nearest])
		wolf._calm_ticks = 100000
	await wait_ticks(60)
	for wolf: Animal in pack:
		check(wolf.visual.current_clip() == "graze" and wolf.get_facing().dot(meal.way_from(wolf.seat_at_meal)) > 0.9, "and eats again")
	for wolf: Animal in pack:
		wolf.remove_from_group(&"enemies")
		wolf.queue_free()
	herds.herds[index] = []
	await wait_ticks(2)
	herds._raise(index)
	check(herds.carcasses[index] == meal, "the next pack finds the same carcass")
	herds.gather()
	await wait_ticks(3)
	check(not is_instance_valid(meal), "the carcass goes with the pack")
	await _close(main)


func test_no_wolf_stands_in_the_carcass() -> void:
	var meal: Carcass = Carcass.new()
	tree.root.add_child(meal)
	var nearest: Array[float] = [INF, INF, INF, INF]
	for part: MeshInstance3D in meal.find_children("*", "MeshInstance3D", true, false):
		var to_meal: Transform3D = meal.global_transform.affine_inverse() * part.global_transform
		for surface: int in part.mesh.get_surface_count():
			for point: Vector3 in part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var at: Vector3 = to_meal * point
				for i: int in Carcass.SEATS.size():
					var seat: Vector3 = Carcass.SEATS[i][0]
					nearest[i] = minf(nearest[i], Vector2(at.x - seat.x, at.z - seat.z).length())
	for i: int in nearest.size():
		check(nearest[i] > 0.3 and nearest[i] < 1.0, "seat %d is beside the body: %.2f m" % [i, nearest[i]])
	meal.free()


func _on_ground(main: Main, where: Vector3) -> Vector3:
	var at: Vector3 = main.field.to_local(where)
	return main.field.ground_point(at.x, at.z) + Vector3.UP * 0.1


func test_no_herd_lives_in_the_stream() -> void:
	var stream: Array[Vector2] = (load("res://tools/build_world.gd") as Script).get_script_constant_map()["STREAM"]
	for place: Array in Herds.PLACES:
		var away: float = INF
		for i: int in stream.size() - 1:
			away = minf(away, Geometry2D.get_closest_point_to_segment(place[0], stream[i], stream[i + 1]).distance_to(place[0]))
		check(away > 18.0, "%s is dry: the water is %.0f m away" % [place[0], away])


func test_no_herd_stands_in_a_wall() -> void:
	var main: Main = await _open()
	var world: OpenWorld = main.field
	for place: Array in Herds.PLACES:
		var at: Vector2 = place[0]
		var steep: float = 0.0
		for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			steep = maxf(steep, absf(world.height(at.x + way.x * 5.0, at.y + way.y * 5.0) - world.height(at.x, at.y)) / 5.0)
		check(steep < 0.45, "%s is a place to live: slope %.2f" % [at, steep])
	await _close(main)


func test_every_animal_eats_with_sound_and_crumbs() -> void:
	for scene: PackedScene in [Herds.WOLF, Herds.STAG, Herds.BOAR]:
		var main: Main = await _open()
		var animal: Animal = _call(main, scene, 5.0)
		var beast: AnimalData = animal.data as AnimalData
		for sound: StringName in [beast.sound_tear, beast.sound_chew, beast.sound_murmur]:
			check(sound == &"" or AnimalSounds.EFFECTS.has(sound), "%s asks for %s" % [animal.name, sound])
		var bites: Array[int] = [0, 0]
		animal.ate.connect(func(is_tear: bool) -> void: bites[int(is_tear)] += 1)
		# Nobody disturbs it. The data belongs to all of its kind, so it goes back at the end.
		var notice: float = beast.notice
		beast.notice = 0.0
		animal._eats = true
		animal._calm_ticks = 100000
		await wait_ticks(roundi(animal.visual._animation.get_animation(&"graze").length * 60.0 / animal._tempo) + 40)
		check(animal.visual.current_clip() == "graze", "%s eats: %s" % [animal.name, animal.visual.current_clip()])
		check(bites[1] >= beast.tears.size() - 2, "%s takes %d bites" % [animal.name, bites[1]])
		check(bites[0] >= beast.chews.size() - 4, "%s chews %d times" % [animal.name, bites[0]])
		animal.rouse()
		await wait_ticks(30)
		bites.fill(0)
		await wait_ticks(60)
		check(bites[0] + bites[1] == 0, "%s stops eating when it wakes" % animal.name)
		await _close(main)
		beast.notice = notice


func test_the_animals_leave_the_glade_to_the_pack() -> void:
	var main: Main = await _open()
	var way: Expedition = main.expedition
	way.beaten.fill(false)
	way._watch_packs(Vector2(0.0, 489.0), 0.0)
	check(way.herds._hears_battle(0) and not way.herds._hears_battle(2), "no herd where a pack stands, and the others are free")
	way.beaten.fill(true)
	way._watch_packs(Vector2(0.0, 489.0), 0.0)
	check(not way.herds._hears_battle(0), "the pack fell: the glade is of the animals again")
	await _close(main)
