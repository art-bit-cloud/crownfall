extends TestCase
## Limp bodies, posture, falls and getting up.

const KINDS: Array[PackedScene] = [Arena.THIEF, preload("res://scenes/enemies/ember.tscn"), preload("res://scenes/enemies/devourer.tscn"), preload("res://scenes/enemies/overseer.tscn")]

var _arena: Arena


func _open() -> void:
	Session.reset()
	HitStop.clear()
	Settings.using_controller = false
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	tree.physics_frame.connect(HitStop.advance)
	await wait_ticks(10)


func _close() -> void:
	tree.physics_frame.disconnect(HitStop.advance)
	HitStop.clear()
	_arena.queue_free()
	Session.reset()
	await tree.process_frame


func _enemy(where: Vector3, kind: PackedScene = Arena.THIEF, life: int = 100000) -> Enemy:
	# Straight into the tree: the arena never has more than twelve.
	var enemy: Enemy = kind.instantiate()
	enemy.setup(_arena.player, _arena.director, _arena.effects, 1.0, 1.0)
	enemy.position = where
	enemy.died.connect(_arena._on_enemy_died)
	_arena.get_node("Enemies").add_child(enemy)
	enemy.data = enemy.data.duplicate() as EnemyData
	enemy.data.speed = 0.0
	enemy.health.setup(life)
	return enemy


func _blow(damage: int, direction: Vector3, attack: String = "attack_1") -> Hit:
	var data: AttackData = load("res://data/attacks/%s.tres" % attack)
	return Hit.new(damage, direction, data.knockback).strike_from(data, Vector3.ZERO)


func test_a_dead_body_keeps_its_joints_and_stays_on_the_floor() -> void:
	await _open()
	for kind: PackedScene in KINDS:
		for side: int in 4:
			var enemy: Enemy = _enemy(Vector3(0.0, 0.05, -5.0), kind, 1)
			await wait_ticks(Enemy.SPAWN_TICKS + 5)
			enemy.hurtbox.take(_blow(50, Vector3.FORWARD.rotated(Vector3.UP, PI * 0.5 * side), "fighter_kick"))
			await wait_ticks(4)
			check(enemy._ragdoll != null, "goes limp")
			for i: int in 24:
				await wait_ticks(5)
				if enemy._ragdoll == null:
					break
				var skeleton: Skeleton3D = enemy.visual.skeleton()
				var pose: Dictionary[int, Transform3D] = enemy._ragdoll.pose()
				# The clip may start a little beyond a limit; the joint brings it back.
				for bone: String in ["shin_r", "shin_l", "fore_r", "fore_l"] if i >= 3 else []:
					var bend: Vector3 = pose[skeleton.find_bone(bone)].basis * Vector3.DOWN
					var angle: float = rad_to_deg(atan2(-bend.z, -bend.y))
					var is_right: bool = (angle < 25.0) if bone.begins_with("shin") else (angle > -25.0 or angle < -170.0)
					check(is_right, "%s of %s bends the right way, %.0f degrees" % [bone, enemy.data.resource_path, angle])
				var middle: Vector3 = enemy._ragdoll.center()
				check(middle.is_finite() and middle.y > -0.1 and middle.length() < 16.0, "the body is in the arena, %v" % middle)
			enemy.queue_free()
			await wait_ticks(1)
	await _close()


func test_a_death_counts_once_and_pays_before_the_body_leaves() -> void:
	await _open()
	var enemy: Enemy = _enemy(Vector3(0.0, 0.05, -5.0), Arena.THIEF, 1)
	await wait_ticks(Enemy.SPAWN_TICKS + 5)
	var deaths: Array[int] = [0]
	enemy.died.connect(func(_who: Enemy) -> void: deaths[0] += 1)
	var xp: int = Session.xp + Session.level * 100000
	enemy.hurtbox.take(_blow(50, Vector3.FORWARD))
	enemy.hurtbox.take(_blow(50, Vector3.FORWARD))
	check(deaths[0] == 1, "dies once, got %d" % deaths[0])
	check(_arena.alive_enemies() == 0, "the wave does not wait for the body")
	check(Session.xp + Session.level * 100000 > xp, "pays at once")
	check(enemy.collision_layer == 0, "does not block anyone")
	await wait_ticks(300)
	check(is_instance_valid(enemy) and RagdollManager.count() == 0, "lies still without physics")
	await wait_ticks(roundi((GameFeel.now().corpse_seconds + GameFeel.now().dissolve_seconds) * 60.0) - 250)
	check(not is_instance_valid(enemy) and deaths[0] == 1 and RagdollManager.corpses() == 0, "leaves")
	await _close()


func test_only_ten_bodies_move_at_once_and_all_leave() -> void:
	await _open()
	var before: int = tree.get_node_count()
	for i: int in 30:
		_enemy(Vector3((i % 10 - 4.5) * 1.2, 0.05, -3.0 - 1.5 * (i / 10)), Arena.THIEF, 1)
	await wait_ticks(Enemy.SPAWN_TICKS + 5)
	for node: Node in tree.get_nodes_in_group(&"enemies"):
		(node as Enemy).hurtbox.take(_blow(50, Vector3.FORWARD))
	var most: int = 0
	for i: int in 700:
		await wait_ticks(1)
		most = maxi(most, RagdollManager.count())
		check(tree.root.find_children("*", "RagdollController", true, false).size() <= GameFeel.now().max_ragdolls + 1 or i % 20 != 0, "no more than the limit")
	check(most == GameFeel.now().max_ragdolls, "ten at once, got %d" % most)
	for kind: Node in _arena.get_children():
		if kind is Pickup:
			kind.queue_free()
	await wait_ticks(60)
	check(RagdollManager.count() == 0 and RagdollManager.corpses() == 0, "nothing is left")
	check(tree.root.find_children("*", "Enemy", true, false).is_empty() and tree.root.find_children("*", "PhysicalBone3D", true, false).is_empty(), "no enemy and no body in the tree")
	check(tree.get_node_count() < before + 160, "the nodes are gone, %d more" % (tree.get_node_count() - before))
	await _close()


func test_posture_breaks_falls_and_gets_up() -> void:
	await _open()
	_arena.player.global_position = Vector3(8.0, 0.0, 8.0)
	for kind: PackedScene in KINDS:
		for side: int in 2:
			var enemy: Enemy = _enemy(Vector3(0.0, 0.05, -4.0), kind)
			await wait_ticks(Enemy.SPAWN_TICKS + 5)
			var way: Vector3 = enemy.get_facing() * (1.0 if side == 1 else -1.0)
			enemy.hurtbox.take(_blow(1, way))
			check(enemy.state != Enemy.State.DOWN, "one light blow does not take it down")
			for i: int in 20:
				if enemy.state != Enemy.State.DOWN:
					enemy.hurtbox.take(_blow(1, way, "attack_3" if i % 2 == 1 else "spin"))
			check(enemy.state == Enemy.State.DOWN and enemy.is_alive(), "falls alive")
			var ticks: int = 0
			while enemy.state == Enemy.State.DOWN and ticks < 400:
				ticks += 1
				await wait_ticks(1)
			check(enemy.state == Enemy.State.RISE and ticks <= Enemy.DOWN_LIMIT + 8, "gets up after %d ticks" % ticks)
			await wait_ticks(Enemy.RISE_TICKS[&"get_up_back"] + 4)
			check(enemy.state == Enemy.State.CHASE or enemy.state == Enemy.State.WAIT or enemy.state == Enemy.State.ATTACK, "goes back to the fight")
			check(enemy.collision_layer != 0 and not enemy.visual.top_level and absf(enemy.global_position.y) < 0.1, "stands on the floor and blocks again")
			enemy.hurtbox.take(_blow(1, way, "fighter_quake"))
			enemy.hurtbox.take(_blow(1, way, "fighter_quake"))
			enemy.hurtbox.take(_blow(1, way, "fighter_quake"))
			check(enemy.state != Enemy.State.DOWN, "cannot be kept on the floor")
			enemy.queue_free()
			await wait_ticks(1)
	await _close()


func test_dying_on_the_floor_keeps_the_same_body() -> void:
	await _open()
	var enemy: Enemy = _enemy(Vector3(0.0, 0.05, -4.0))
	await wait_ticks(Enemy.SPAWN_TICKS + 5)
	enemy.hurtbox.take(_blow(1, Vector3.FORWARD, "fighter_quake"))
	await wait_ticks(20)
	check(enemy.state == Enemy.State.DOWN, "on the floor")
	var doll: RagdollController = enemy._ragdoll
	enemy.hurtbox.take(_blow(1000000, Vector3.FORWARD))
	await wait_ticks(5)
	check(enemy.state == Enemy.State.DEAD and enemy._ragdoll == doll and RagdollManager.count() == 1 and RagdollManager.corpses() == 1, "the same body goes on")
	await wait_ticks(700)
	check(not is_instance_valid(enemy), "leaves")
	await _close()


func test_the_big_ones_never_fall_alive() -> void:
	await _open()
	for kind: PackedScene in [Arena.GUARDIAN, preload("res://scenes/enemies/chainer.tscn"), Arena.KING]:
		var enemy: Enemy = _enemy(Vector3(0.0, 0.05, -6.0), kind, 10000000)
		await wait_ticks(100)
		for i: int in 30:
			enemy.hurtbox.take(_blow(1, Vector3.FORWARD, "fighter_quake"))
			check(enemy.state != Enemy.State.DOWN, "stays on its feet")
		enemy.queue_free()
		await wait_ticks(1)
	await _close()


func test_each_blow_throws_its_own_way() -> void:
	var profile: ImpactProfile = ImpactProfile.new()
	var target: Vector3 = Vector3(3.0, 0.0, 0.0)
	var slam: Vector3 = Impact.throw_of(_blow(1, Vector3.FORWARD, "attack_3"), target, 1.0, profile)
	check(slam.y < -3.0, "the vertical blow crushes, %v" % slam)
	check(Impact.throw_of(_blow(1, Vector3.FORWARD, "fighter_hook"), target, 1.0, profile).y > 4.0, "the uppercut lifts")
	check(Impact.throw_of(_blow(1, Vector3.FORWARD, "necro_circle"), target, 1.0, profile).x > 3.0, "the circle pushes out of its center")
	check(Impact.throw_of(_blow(1, Vector3.FORWARD, "necro_soul"), target, 1.0, profile).z > 3.0, "the soul pulls")
	var right: Vector3 = Impact.throw_of(_blow(1, Vector3.FORWARD, "ninja_right"), target, 1.0, profile)
	var left: Vector3 = Impact.throw_of(_blow(1, Vector3.FORWARD, "ninja_left"), target, 1.0, profile)
	check(right.x > 0.5 and left.x < -0.5, "each blade to its side, %v %v" % [right, left])
	check(absf(Impact.turn_of(_blow(1, Vector3.FORWARD, "reaper_harvest"), target, 1.0, profile).y) > 4.0, "the scythe turns the body")
	var king: EnemyData = load("res://data/enemies/king.tres")
	check(Impact.throw_of(_blow(1, Vector3.FORWARD, "fighter_kick"), target, king.mass, king.impact).length() < 2.01, "the king is not thrown")


func test_slow_time_ends_and_never_adds_up() -> void:
	await _open()
	Engine.time_scale = 1.0
	_arena.effects.slow_time()
	_arena.effects.slow_time()
	check(is_equal_approx(Engine.time_scale, GameFeel.now().slow_scale), "slow once")
	await tree.create_timer(GameFeel.now().slow_seconds + 0.1, true, false, true).timeout
	check(is_equal_approx(Engine.time_scale, 1.0), "back to normal")
	await _close()
	Engine.time_scale = 1.0


func test_pauses_stay_in_their_limits() -> void:
	for file: String in DirAccess.get_files_at("res://data/attacks"):
		var attack: AttackData = load("res://data/attacks/" + file.trim_suffix(".remap"))
		for i: int in 4:
			var ms: float = Impact.of(attack, 1.0, i % 2 == 1, i > 1).stop_ticks / 0.06
			check(ms == 0.0 or (ms > 20.0 and ms < 40.0) or (ms >= 50.0 and ms <= 90.0), "%s stops for %.0f ms" % [file, ms])


## Metres that one blow of the combo sends a body on its feet.
func _shoved(enemy: Enemy, attack: String, shoves: bool = true) -> float:
	var hit: Hit = _blow(1, Vector3.FORWARD, attack)
	hit.shoves = shoves
	enemy._receiver.stand()
	var from: Vector3 = enemy.global_position
	enemy.hurtbox.take(hit)
	await wait_ticks(40)
	return from.z - enemy.global_position.z


func test_the_combo_drives_them_back() -> void:
	await _open()
	var thief: Enemy = _enemy(Vector3(0.0, 0.05, -4.0))
	for attack: AttackData in thief.data.attacks:
		thief._cooldowns[attack] = 100000
	thief._wits = null
	await wait_ticks(Enemy.SPAWN_TICKS + 5)
	var light: float = await _shoved(thief, "attack_1")
	check(light > 0.6 and light < 1.0, "a common blow is seen: %.2f m" % light)
	var jab: float = await _shoved(thief, "fighter_jab")
	check(jab > 0.2 and jab < light, "a jab sends him less: %.2f m" % jab)
	var other: float = await _shoved(thief, "attack_1", false)
	check(other < 0.35, "an ability keeps its own way: %.2f m" % other)
	var big: Enemy = _enemy(Vector3(4.0, 0.05, -4.0), KINDS[3])
	big._wits = null
	for attack: AttackData in big.data.attacks:
		big._cooldowns[attack] = 100000
	await wait_ticks(Enemy.SPAWN_TICKS + 5)
	var heavy: float = await _shoved(big, "attack_1")
	check(heavy > 0.05 and heavy < light * 0.7, "the heavy one gives little ground: %.2f m" % heavy)
	await _close()


func test_who_strikes_gives_ground_and_still_strikes() -> void:
	await _open()
	var thief: Enemy = _enemy(Vector3(0.0, 0.05, -4.0))
	thief._wits = null
	await wait_ticks(Enemy.SPAWN_TICKS + 5)
	thief._attack = load("res://data/attacks/thief_swing.tres")
	thief._change_state(Enemy.State.ATTACK)
	await wait_ticks(roundi(thief._attack.startup_ticks * Enemy.COMMITTED) + 2)
	var from: Vector3 = thief.global_position
	var hit: Hit = _blow(1, Vector3.FORWARD)
	hit.shoves = true
	thief.hurtbox.take(hit)
	await wait_ticks(14)
	check(thief.state == Enemy.State.ATTACK, "the blow goes on")
	var gone: float = from.z - thief.global_position.z
	check(gone > 0.2 and gone < 0.6, "half of the way: %.2f m" % gone)
	check(thief._warning != null and (thief._warning.global_position - thief.global_position).length() < 0.2, "the warning goes with him")
	await _close()
