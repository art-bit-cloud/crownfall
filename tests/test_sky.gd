extends TestCase
## Who flies: what is thrown goes up to it, what stays on the ground does not touch it, and the camera keeps it in the picture.

var _arena: Arena


func _open(hero: HeroClass) -> Dragon:
	Session.reset()
	Session.choose(hero)
	HitStop.clear()
	Settings.using_controller = false
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	tree.physics_frame.connect(HitStop.advance)
	await wait_ticks(10)
	_arena.player.health.setup(1000000)
	var dragon: Dragon = _arena.spawn_enemy(Vector3(0.0, 0.05, -3.0), Arena.DRAGON) as Dragon
	await wait_ticks(40)
	dragon.health.setup(10000000)
	dragon._limit = 1000000
	return dragon


func _close() -> void:
	tree.physics_frame.disconnect(HitStop.advance)
	HitStop.clear()
	Engine.time_scale = 1.0
	_arena.queue_free()
	Session.reset()
	await tree.process_frame


## How much the dragon loses while the ability goes on.
func _use(dragon: Dragon, attack: AttackData, is_locked: bool) -> int:
	var player: Player = _arena.player
	player._lock(dragon if is_locked else null)
	var before: int = dragon.health.health
	player._start_attack(attack, Vector3.ZERO)
	for i: int in 150:
		await wait_ticks(1)
		if dragon.health.health < before:
			break
	return before - dragon.health.health


func test_what_is_thrown_reaches_who_flies() -> void:
	for hero: HeroClass in Session.CLASSES:
		for attack: AttackData in hero.combo + hero.skills():
			if not attack.reaches_sky or attack.rite.ends_with("soul_harvest.gd"):
				continue
			for is_locked: bool in [true, false]:
				var dragon: Dragon = await _open(hero)
				check(dragon.is_over(_arena.player.global_position), "it flies")
				var lost: int = await _use(dragon, attack, is_locked)
				check(lost > 0, "%s: %s does not reach it (lock %s)" % [hero.id, attack.animation, is_locked])
				await _close()


func test_what_stays_on_the_ground_does_not_touch_it() -> void:
	for hero: HeroClass in Session.CLASSES:
		var dragon: Dragon = await _open(hero)
		for attack: AttackData in hero.skills():
			if attack.reaches_sky:
				continue
			var lost: int = await _use(dragon, attack, true)
			check(lost == 0, "%s: %s hurts it from the ground" % [hero.id, attack.animation])
			check(_arena.player.global_position.y < 1.0, "%s: %s leaves the hero in the air" % [hero.id, attack.animation])
		await _close()


func test_the_marked_soul_is_torn_from_the_sky() -> void:
	var dragon: Dragon = await _open(Session.find_class("reaper"))
	SoulMark.put(dragon, _arena.effects)
	for attack: AttackData in _arena.player.hero.skills():
		if attack.rite.ends_with("soul_harvest.gd"):
			check(await _use(dragon, attack, true) > 0, "the harvest reaches it")
	await _close()


func test_the_crescent_cuts_it_again() -> void:
	var dragon: Dragon = await _open(Session.find_class("ninja"))
	for attack: AttackData in _arena.player.hero.skills():
		if attack.rite.ends_with("half_moon.gd"):
			check(await _use(dragon, attack, true) > 0, "the blade goes up")
			check(_arena.player.second_rite != null, "and leaves the crescent")
			await wait_ticks(30)
			check(await _use(dragon, load("res://data/attacks/ninja_moon_step.tres"), true) > 0, "the crescent opens the cut")
			check(_arena.player.global_position.y < 1.0, "and she stays on the ground")
	await _close()


func test_the_camera_keeps_it_in_the_picture() -> void:
	var dragon: Dragon = await _open(Session.CLASSES[0])
	var rig: CameraRig = CameraRig.new()
	var lens: Camera3D = Camera3D.new()
	lens.name = "Camera3D"
	lens.fov = 60.0
	rig.add_child(lens)
	_arena.add_child(rig)
	lens.make_current()
	var player: Player = _arena.player
	player.has_controls = true
	rig.follow(player)
	for place: Vector3 in [Vector3(0.0, 0.05, -4.0), Vector3(0.0, 0.05, 4.0), Vector3(5.0, 0.05, 2.0)] as Array[Vector3]:
		player.global_position = place
		player.reset_physics_interpolation()
		player._lock(dragon)
		await wait_ticks(150)
		var seen: int = 0
		var hero_seen: int = 0
		var fastest: float = 0.0
		var yaw: float = rig.get_view_yaw()
		for i: int in 300:
			await wait_ticks(1)
			await tree.process_frame
			seen += int(lens.is_position_in_frustum(dragon.heart()))
			hero_seen += int(lens.is_position_in_frustum(player.global_position + Vector3.UP * 1.2))
			fastest = maxf(fastest, absf(angle_difference(yaw, rig.get_view_yaw())))
			yaw = rig.get_view_yaw()
		print("SKY_CAMERA from %s: dragon in %d of 300, hero in %d, most %.1f degrees in a tick" % [place, seen, hero_seen, rad_to_deg(fastest)])
		check(seen >= 285, "the dragon leaves the picture: %d" % seen)
		check(hero_seen == 300, "the hero leaves the picture: %d" % hero_seen)
	player._lock(null)
	dragon.perish()
	await wait_ticks(240)
	check(rig._up < 0.02 and rig._wide < 0.5, "the lens comes back down")
	await _close()
