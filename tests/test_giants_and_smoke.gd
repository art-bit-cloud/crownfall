extends TestCase
## Ciclope and Mago da Fumaça: the stone falls where it was marked, the ring holds the feet, the cloud blinds one side, and the mage is never cornered.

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
	_arena.player.health.setup(100000)


func _close() -> void:
	tree.physics_frame.disconnect(HitStop.advance)
	HitStop.clear()
	Engine.time_scale = 1.0
	_arena.queue_free()
	await tree.process_frame


## Out of the ground, still, and striking with that blow.
func _strikes(enemy: Enemy, clip: StringName) -> AttackData:
	await wait_ticks(Enemy.SPAWN_TICKS + 2)
	for attack: AttackData in enemy.data.attacks:
		if attack.animation == clip:
			enemy._attack = attack
	enemy._face(enemy._toward_player(), TAU)
	enemy._change_state(Enemy.State.ATTACK)
	return enemy._attack


func _boulders() -> int:
	return _arena.effects.get_children().filter(func(one: Node) -> bool: return one is Boulder and not one.is_queued_for_deletion()).size()


func test_the_stone_falls_on_the_mark() -> void:
	await _open()
	var giant: Enemy = _arena.spawn_enemy(Vector3(0.0, 0.05, -9.0), Arena.CYCLOPS)
	var took: Array[Hit] = []
	_arena.player.hurtbox.hit_taken.connect(func(hit: Hit) -> void: took.append(hit))
	var rock: AttackData = await _strikes(giant, &"attack_rock")
	await wait_ticks(rock.startup_ticks / 2)
	check(_boulders() == 1, "the stone is in his hands")
	check(took.is_empty(), "and hurts nobody yet")
	await wait_ticks(rock.startup_ticks / 2 + 60)
	check(took.size() == 1 and took[0].heavy, "who stays on the mark is thrown once")
	check(_boulders() == 0, "the stone is gone")
	took.clear()
	await wait_ticks(120)
	giant.global_position = Vector3(0.0, 0.05, -9.0)
	await _strikes(giant, &"attack_rock")
	await wait_ticks(rock.startup_ticks)
	_arena.player.global_position += Vector3(5.0, 0.0, 0.0)
	await wait_ticks(60)
	check(took.is_empty(), "who leaves the mark is safe")
	await _close()


func test_a_blow_breaks_the_stone_in_his_hands() -> void:
	await _open()
	var giant: Enemy = _arena.spawn_enemy(Vector3(0.0, 0.05, -9.0), Arena.CYCLOPS)
	await _strikes(giant, &"attack_rock")
	await wait_ticks(40)
	check(_boulders() == 1, "the stone is in his hands")
	giant.stun(60)
	await wait_ticks(3)
	check(_boulders() == 0, "it broke")
	await _close()


func test_the_ring_holds_the_feet() -> void:
	await _open()
	var mage: Enemy = _arena.spawn_enemy(Vector3(0.0, 0.05, -7.0), Arena.MAGE)
	var ring: AttackData = await _strikes(mage, &"attack_ring")
	var was_held: bool = false
	for i: int in ring.startup_ticks + 90:
		await wait_ticks(1)
		was_held = was_held or _arena.player.is_stuck()
	check(was_held, "the ring closed around the legs")
	mage.queue_free()
	await wait_ticks(SmokeShot.HELD_TICKS + 5)
	check(not _arena.player.is_stuck(), "and it lets go")
	await _close()


func test_the_mage_is_smoke_when_he_is_reached() -> void:
	await _open()
	var mage: SmokeMage = _arena.spawn_enemy(Vector3(0.0, 0.05, -2.0), Arena.MAGE) as SmokeMage
	mage._vanish_wait = 0
	var vanished: bool = false
	for i: int in 200:
		await wait_ticks(1)
		vanished = vanished or not mage.visual.visible
		if vanished and mage.visual.visible:
			break
	check(vanished, "nobody is there for a moment")
	check(mage.visual.visible and mage.collision_layer != 0, "and he is back")
	check(mage.global_position.distance_to(_arena.player.global_position) > 5.0, "far from who reached him")
	mage._change_state(Enemy.State.CHASE)
	mage._vanish_wait = 0
	mage._roll_away()
	await wait_ticks(SmokeMage.GONE_FROM + 4)
	check(not mage.visual.visible, "gone again")
	mage.stun(30)
	check(mage.visual.visible and mage.collision_layer != 0, "whatever stops him brings him back")
	await _close()


func test_the_cloud_blinds_only_the_other_side() -> void:
	await _open()
	var friend: Enemy = _arena.spawn_enemy(Vector3(1.0, 0.05, -5.0), Arena.THIEF)
	var foe: Enemy = _arena.spawn_enemy(Vector3(-1.0, 0.05, -5.0), Arena.THIEF)
	friend.side = 1
	foe.side = 2
	friend.turn_to(foe, _arena.director)
	foe.turn_to(friend, _arena.director)
	await wait_ticks(Enemy.SPAWN_TICKS + 2)
	SmokeCloud.leave(_arena.effects, Vector3(0.0, 0.0, -5.0), 3.0, 120, 1)
	await wait_ticks(4)
	check(foe.has_lost_player(), "the other side sees nothing")
	check(not friend.has_lost_player(), "his own side sees")
	await _close()


## The mage of a battle: the hero cannot reach him, and whoever fights him can.
func test_the_hero_never_strikes_a_friend() -> void:
	await _open()
	var mage: SmokeMage = _arena.spawn_enemy(Vector3(0.0, 0.05, -1.6), Arena.MAGE) as SmokeMage
	var bull: Enemy = _arena.spawn_enemy(Vector3(0.0, 0.05, -4.0), Arena.MINOTAUR)
	await wait_ticks(Enemy.SPAWN_TICKS + 2)
	mage.side = 1
	bull.side = 2
	mage.befriend()
	var space: PhysicsDirectSpaceState3D = _arena.get_world_3d().direct_space_state
	await wait_ticks(2)
	var for_hero: Array[Hurtbox] = HitQuery.find(space, mage.global_position, Vector3.FORWARD, 1.0, 360.0, HitQuery.ENEMY_HURTBOX_MASK)
	check(not for_hero.has(mage.hurtbox), "the blows of the hero do not find him")
	check(not mage.hurtbox.take(Hit.new(50, Vector3.FORWARD, 1.0)) and mage.health.health == mage.health.max_health, "nor does anything else of his")
	check(not tree.get_nodes_in_group(&"enemies").has(mage), "and the aim does not hold on him")
	var hit: Hit = Hit.new(50, Vector3.FORWARD, 1.0)
	hit.source = bull
	mage.hurtbox.invulnerable = false
	mage.hurtbox.guard = func(blow: Hit) -> bool: return blow.source == null
	check(mage.hurtbox.take(hit), "who fights him strikes him")
	var whole: int = _arena.player.health.health
	bull.queue_free()
	await wait_ticks(420)
	check(_arena.player.health.health == whole, "alone with the hero, he does him no harm")
	await _close()


func _farewell(gift: int) -> MageFarewell:
	var end: MageFarewell = MageFarewell.new()
	for i: int in 2:
		var mage: SmokeMage = _arena.spawn_enemy(Vector3(-3.0 + 6.0 * i, 0.05, -7.0), Arena.MAGE) as SmokeMage
		mage.side = 1
		mage.befriend()
		end.mages.append(mage)
	await wait_ticks(Enemy.SPAWN_TICKS + 2)
	end.player = _arena.player
	end.effects = _arena.effects
	end.gift = gift
	_arena.add_child(end)
	return end


func test_the_mages_thank_and_leave() -> void:
	await _open()
	var said: Array[StringName] = []
	_arena.enemy_spoke.connect(func(voice: String, line: StringName) -> void:
		if voice == "MAGE":
			said.append(line))
	var xp: int = Session.xp
	var end: MageFarewell = await _farewell(21)
	var nearest: float = INF
	for i: int in 700:
		await wait_ticks(1)
		if end._step == MageFarewell.Step.TOGETHER:
			check(Session.xp - xp == 21, "first the gift, then they walk")
			nearest = end.mages[0].global_position.distance_to(end.mages[1].global_position)
		if tree.get_nodes_in_group(&"friends").is_empty():
			break
	check(nearest < 2.6, "they come together")
	check(said.size() == 1 and _arena.tr(said[0]) != String(said[0]), "one of them thanks")
	check(Session.xp - xp == 21, "the whole gift arrives")
	check(tree.get_nodes_in_group(&"friends").is_empty(), "and they are gone")
	await _close()


func test_who_only_watched_gets_nothing() -> void:
	await _open()
	var xp: int = Session.xp
	await _farewell(0)
	for i: int in 500:
		await wait_ticks(1)
		if tree.get_nodes_in_group(&"friends").is_empty():
			break
	check(Session.xp == xp and tree.get_nodes_in_group(&"friends").is_empty(), "they leave in silence")
	await _close()
