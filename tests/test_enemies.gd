extends TestCase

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
	Input.action_release(&"dodge")
	HitStop.clear()
	Engine.time_scale = 1.0
	_arena.queue_free()
	await tree.process_frame


func _wait_for(enemy: Enemy, state: Enemy.State, limit: int) -> bool:
	for i: int in limit:
		if enemy.state == state:
			return true
		await wait_ticks(1)
	return false


func test_ember_hits_from_afar_and_a_dodge_lets_it_pass() -> void:
	await _open()
	var ember: Enemy = _arena.spawn_enemy(Vector3(0.0, 0.05, -7.0), Arena.EMBER)
	var took: Array[int] = []
	_arena.player.hurtbox.hit_taken.connect(func(hit: Hit) -> void: took.append(hit.damage))
	for i: int in 260:
		await wait_ticks(1)
		if not took.is_empty():
			break
	check(took.size() == 1 and took[0] == 90, "one ember of 90")
	check(ember.global_position.distance_to(_arena.player.global_position) > 5.0, "stayed away")
	took.clear()
	var dodged: bool = false
	for i: int in 260:
		await wait_ticks(1)
		for node: Node in tree.get_nodes_in_group(&"shots"):
			if not dodged and (node as Node3D).global_position.distance_to(_arena.player.global_position) < 2.2:
				dodged = true
				Input.action_press(&"dodge")
		if dodged and tree.get_nodes_in_group(&"shots").is_empty():
			break
	check(dodged and took.is_empty(), "the dodge avoids the ember")
	await _close()


func test_only_an_ability_interrupts_the_overseer() -> void:
	await _open()
	var elite: Enemy = _arena.spawn_enemy(Vector3(0.0, 0.05, -1.8), Arena.OVERSEER)
	check(await _wait_for(elite, Enemy.State.ATTACK, 300), "attacks")
	elite.hurtbox.take(Hit.new(1, Vector3.FORWARD, 1.0))
	check(elite.state == Enemy.State.ATTACK, "a common blow does not interrupt")
	elite.hurtbox.take(Hit.new(1, Vector3.FORWARD, 1.0, false, false, true))
	check(elite.state == Enemy.State.HURT, "an ability interrupts")
	check(_arena.director.used() == 0, "slot returned")
	await _close()


func test_overseer_leaps_to_the_marked_spot() -> void:
	await _open()
	var elite: Enemy = _arena.spawn_enemy(Vector3(0.0, 0.05, -4.5), Arena.OVERSEER)
	check(await _wait_for(elite, Enemy.State.ATTACK, 300), "attacks")
	check(elite._attack.shape == AttackData.Shape.LEAP, "leaps from afar")
	var spot: Vector3 = elite._landing
	_arena.player.global_position = Vector3(5.0, 0.05, 5.0)
	await wait_ticks(elite._attack.startup_ticks + 2)
	check(Vector2(elite.global_position.x - spot.x, elite.global_position.z - spot.z).length() < 0.6, "lands on the mark")
	await _close()


func test_chain_pulls_the_hero() -> void:
	await _open()
	_arena.player.health.setup(1000000)
	var boss: Enemy = _arena.spawn_enemy(Vector3(0.0, 0.05, -6.0), Arena.CHAINER)
	check(await _wait_for(boss, Enemy.State.ATTACK, 300), "attacks")
	check(boss._attack.shape == AttackData.Shape.LASH, "throws the chain from afar")
	var far: float = boss.global_position.distance_to(_arena.player.global_position)
	await wait_ticks(boss._attack.startup_ticks + 40)
	var near: float = boss.global_position.distance_to(_arena.player.global_position)
	check(near < 2.6 and near > 0.9, "pulled from %.1f to %.1f m" % [far, near])
	await _close()


func test_chain_misses_who_leaves_the_lane() -> void:
	await _open()
	var boss: Enemy = _arena.spawn_enemy(Vector3(0.0, 0.05, -6.0), Arena.CHAINER)
	check(await _wait_for(boss, Enemy.State.ATTACK, 300), "attacks")
	await wait_ticks(roundi(boss._attack.startup_ticks * boss._attack.aim_share) + 2)
	_arena.player.global_position += boss.get_facing().cross(Vector3.UP) * 1.8
	var before: int = _arena.player.health.health
	await wait_ticks(30)
	check(_arena.player.health.health == before, "one step aside is enough")
	await _close()


func test_whirl_only_when_hurt() -> void:
	await _open()
	var boss: Enemy = _arena.spawn_enemy(Vector3(0.0, 0.05, -2.5), Arena.CHAINER)
	boss.set_physics_process(false)
	check(boss._choose(2.0).animation == &"lash", "healthy, the lash")
	boss.health.damage(boss.health.max_health / 2 + 1)
	check(boss._choose(2.0).animation == &"whirl", "hurt, the whirl")
	await _close()


func test_colossal_ones_fall_where_they_stand() -> void:
	await _open()
	var elite: Enemy = _arena.spawn_enemy(Vector3(0.0, 0.05, -5.0), Arena.GUARDIAN)
	await wait_ticks(60)
	var where: Vector3 = elite.global_position
	elite.hurtbox.take(Hit.new(1000000, Vector3.FORWARD, 8.0))
	await wait_ticks(70)
	check(elite.global_position.distance_to(where) < 1.0, "not thrown away")
	await wait_ticks(520)
	check(not is_instance_valid(elite), "leaves")
	await _close()


func test_king_changes_once_calls_help_and_pays() -> void:
	await _open()
	_arena.player.health.setup(1000000)
	var king: King = _arena.spawn_enemy(Vector3(0.0, 0.05, -6.0), Arena.KING) as King
	king.called_help.connect(_arena._spawn_minions.bind(king))
	await wait_ticks(60)
	king.health.damage(king.health.max_health / 2)
	check(king.state == Enemy.State.ROAR and king.hurtbox.invulnerable, "roars and cannot be hurt")
	await wait_ticks(King.ROAR_TICKS + 2)
	check(king.is_angry and not king.hurtbox.invulnerable, "second phase")
	check(_arena.alive_enemies() == 1 + Arena.MINIONS, "four helpers, got %d" % (_arena.alive_enemies() - 1))
	king.hurtbox.take(Hit.new(1, Vector3.FORWARD, 1.0, false, false, true))
	check(king.state != Enemy.State.HURT, "never interrupted")
	king.hurtbox.take(Hit.new(1000000, Vector3.FORWARD, 1.0))
	check(_arena.alive_enemies() == 0, "the helpers fall with it")
	check(Session.boss_wins == 1 and _arena.director.used() == 0, "victory counted")
	var pieces: int = 0
	var others: int = 0
	for node: Node in _arena.find_children("*", "", true, false):
		if node is Pickup and (node as Pickup).item != null:
			var item: ItemInstance = (node as Pickup).item
			pieces += int(item.data.armor_set >= 0)
			others += int(item.data.armor_set < 0)
			check(item.rarity >= Rarity.UNCOMMON, "uncommon or better")
	check(pieces == 1 and others <= 1, "one piece, and at most one other item, got %d and %d" % [pieces, others])
	await _close()


func test_king_never_repeats_three_times() -> void:
	await _open()
	var king: King = _arena.spawn_enemy(Vector3(0.0, 0.05, -3.0), Arena.KING) as King
	king.set_physics_process(false)
	king.is_angry = true
	for i: int in 200:
		var next: AttackData = king._pick(2.0)
		check(king._recent.count(next) < 2, "no third time")
		king._recent.append(next)
		if king._recent.size() > 2:
			king._recent.pop_front()
	await _close()


func test_packs() -> void:
	check(Arena.pack(3).count(Arena.OVERSEER) == 1, "elite in the third pack")
	check(Arena.pack(5).count(Arena.CHAINER) == 1 and Arena.pack(6).count(Arena.GUARDIAN) == 1, "the new ones lead the fifth and the sixth")
	var met: Dictionary[PackedScene, bool] = {}
	for number: int in range(1, 60):
		if Arena.is_boss_wave(number):
			continue
		for way: int in 3:
			var scenes: Array[PackedScene] = Arena.pack(number, way)
			for scene: PackedScene in scenes:
				met[scene] = true
			check(scenes.count(Arena.EMBER) <= 3 and scenes.count(Arena.MINOTAUR) <= 3, "never too many that throw or charge")
			check(number > 1 or scenes.count(Arena.EMBER) + scenes.count(Arena.MINOTAUR) == 0, "the first pack is simple")
	check(met.has(Arena.ZOMBIE) and met.has(Arena.MINOTAUR) and met.has(Arena.THIEF), "the three races are in the hunt")
	check(Arena.pack(8).size() == 1 and Arena.pack(8)[0] == Arena.KING, "the boss closes the danger")


## Three ways in a pack, all with every clip, and never the same blow twice in a row.
func test_common_skeletons_are_not_copies() -> void:
	await _open()
	for scene: PackedScene in [preload("res://scenes/enemies/thief.tscn"), preload("res://scenes/enemies/ember.tscn")]:
		var ways: Dictionary[int, bool] = {}
		for i: int in Enemy.WAYS:
			var enemy: Enemy = _arena.spawn_enemy(Vector3(i * 1.5, 0.05, 6.0), scene)
			ways[enemy._way] = true
			var clips: Array[String] = ["idle", "walk", "left", "right", "hurt_0", "hurt_1"]
			if enemy.data.varies:
				for attack: AttackData in enemy.data.attacks:
					clips.append(attack.animation)
				clips.append_array(["guard", "riposte"])
			else:
				for blow: int in Enemy.BLOWS:
					clips.append("attack_%d" % blow)
			clips.append("roll")
			for clip: String in clips:
				check(enemy.visual.has_clip(StringName("%s_%d" % [clip, enemy._way])), "%s has %s" % [enemy.data.resource_path, clip])
			check(enemy.visual.has_clip(&"held"), "hangs from a blade")
			var last: StringName = &""
			for turn: int in 12:
				if enemy.data.varies:
					enemy._attack = enemy._choose(1.7)
				var blow: StringName = enemy._blow_clip()
				check(blow != last, "another blow each time")
				last = blow
		check(ways.size() == Enemy.WAYS, "one of each way")
	await _close()
