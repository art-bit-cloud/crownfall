extends TestCase
## The game of the open world: each kind does what its nature says, pays when it falls, and the herd comes back.


func _open() -> Main:
	Expedition.has_animals = true
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.starts_in_menu = false
	tree.root.add_child(main)
	await wait_ticks(2)
	main.start_world()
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
