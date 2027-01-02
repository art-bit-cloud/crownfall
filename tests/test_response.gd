extends TestCase
## The body of the hero gives way to a light blow, the controller vibrates, and a wall stops who is driven into it.

var _arena: Arena
var _wall: StaticBody3D


func _open() -> void:
	Session.reset()
	HitStop.clear()
	Settings.using_controller = false
	Settings.rumble = 1.0
	Rumble.stop()
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	tree.physics_frame.connect(HitStop.advance)
	await wait_ticks(10)


func _close() -> void:
	tree.physics_frame.disconnect(HitStop.advance)
	HitStop.clear()
	Settings.using_controller = false
	Settings.rumble = 1.0
	Rumble.stop()
	_arena.queue_free()
	Session.reset()
	await tree.process_frame


## Its face is at z = -6, towards the hero.
func _raise_wall() -> void:
	_wall = StaticBody3D.new()
	_wall.collision_layer = HitQuery.WORLD_MASK
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(12.0, 4.0, 1.0)
	shape.shape = box
	_wall.add_child(shape)
	_arena.add_child(_wall)
	_wall.global_position = Vector3(0.0, 2.0, -6.5)


func _enemy(where: Vector3) -> Enemy:
	var enemy: Enemy = Arena.THIEF.instantiate()
	enemy.setup(_arena.player, _arena.director, _arena.effects, 1.0, 1.0)
	enemy.position = where
	_arena.get_node("Enemies").add_child(enemy)
	enemy.data = enemy.data.duplicate() as EnemyData
	enemy.data.speed = 0.0
	enemy.health.setup(100000)
	await wait_ticks(Enemy.SPAWN_TICKS + 5)
	return enemy


func _blow(attack: String = "attack_1") -> Hit:
	var data: AttackData = load("res://data/attacks/%s.tres" % attack)
	var hit: Hit = Hit.new(1, Vector3.FORWARD, data.knockback)
	hit.shoves = true
	return hit.strike_from(data, Vector3.ZERO)


func test_every_class_feels_a_light_blow_and_keeps_going() -> void:
	await _open()
	for hero: HeroClass in Session.CLASSES:
		_arena.player.become(hero)
		_arena.player.respawn(Vector3(0.0, 0.05, 0.0))
		# who comes back is safe for a while
		await wait_ticks(130)
		_arena.player.hurtbox.take(Hit.new(1, Vector3.FORWARD, 2.0))
		var most: float = 0.0
		for i: int in 8:
			await wait_ticks(1)
			most = maxf(most, _arena.player.visual._jolt.length())
		check(most > 0.02, "%s bends, %.3f" % [hero.id, most])
		check(_arena.player.state == Player.State.MOVE, "%s keeps the command" % hero.id)
		await wait_ticks(50)
		check(_arena.player.visual._jolt.length() < 0.01, "%s comes back" % hero.id)
	await _close()


func test_the_controller_vibrates_only_when_it_is_in_use_and_wanted() -> void:
	await _open()
	var hurt: Hit = Hit.new(1, Vector3.FORWARD, 2.0)
	_arena.player._on_hit_taken(hurt)
	check(Rumble.last == Vector3.ZERO, "nothing with the keyboard")
	Settings.using_controller = true
	Settings.rumble = 0.0
	_arena.player._on_hit_taken(hurt)
	check(Rumble.last == Vector3.ZERO, "nothing when it is off")
	Settings.rumble = 0.5
	_arena.player._on_hit_taken(hurt)
	check_near(Rumble.last.y, Rumble.SHAPES[Rumble.Kind.HURT].y * 0.5, 0.001, "half of it")
	Settings.rumble = 1.0
	Rumble.play(Rumble.Kind.KNOCKED)
	Rumble.play(Rumble.Kind.LIGHT)
	check_near(Rumble.last.y, Rumble.SHAPES[Rumble.Kind.KNOCKED].y, 0.001, "a weak one does not cut a strong one")
	await _close()


func test_the_wall_stops_and_opens_who_is_driven_into_it() -> void:
	await _open()
	_arena.player.global_position = Vector3(8.0, 0.0, 8.0)
	_raise_wall()
	var near: Enemy = await _enemy(Vector3(0.0, 0.05, -5.2))
	near.hurtbox.take(_blow())
	await wait_ticks(10)
	check(near._open_ticks > 0 and near.state == Enemy.State.HURT, "strikes the wall and is open")
	await wait_ticks(Enemy.HURT_TICKS + 4)
	check(near.state == Enemy.State.HURT, "for longer than by the blow")
	await wait_ticks(40)
	check(near.state != Enemy.State.HURT, "and comes back")
	near.hurtbox.take(_blow())
	await wait_ticks(10)
	check(near._open_ticks == 0, "the same wall does not hold it again at once")
	near.queue_free()
	var far: Enemy = await _enemy(Vector3(0.0, 0.05, -1.5))
	far.hurtbox.take(_blow())
	await wait_ticks(20)
	check(far._wall_wait == 0, "without a wall behind, nothing changes")
	far.queue_free()
	await _close()


func test_a_limp_body_finds_the_wall_once_and_the_floor_is_not_a_wall() -> void:
	await _open()
	_arena.player.global_position = Vector3(8.0, 0.0, 8.0)
	_raise_wall()
	for z: float in [-4.9, 2.0]:
		var enemy: Enemy = await _enemy(Vector3(0.0, 0.05, z))
		enemy.health.setup(1)
		enemy.hurtbox.take(_blow("fighter_kick"))
		await wait_ticks(4)
		check(enemy._ragdoll != null, "goes limp")
		var met: Array[int] = [0]
		if enemy._ragdoll != null:
			enemy._ragdoll.hit_wall.connect(func(_where: Vector3, _out: Vector3, _speed: float) -> void: met[0] += 1)
		await wait_ticks(90)
		check(met[0] == (1 if z < 0.0 else 0), "from %.1f meets the wall %d times" % [z, met[0]])
		enemy.queue_free()
		await wait_ticks(2)
	await _close()
