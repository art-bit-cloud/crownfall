extends TestCase
## In a match, who falls waits for somebody, and only with everybody on the ground the hunt is over.

var _arena: Arena
var _company: Company
var _rescue: Rescue
var _guest: GuestHero
var _time: float = 0.0
var _ends: Array[bool] = []


func _open() -> void:
	Session.reset()
	_ends = []
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	_arena.ends_in_square = true
	tree.root.add_child(_arena)
	_arena.hunt_ended.connect(func(won: bool) -> void: _ends.append(won))
	_company = Company.new()
	_company.player = _arena.player
	_company.effects = _arena.effects
	_arena.add_child(_company)
	_guest = GuestHero.make("Bia", Session.sheet(Session.CLASSES[4]), _arena.effects)
	_company._heroes[7] = _guest
	_company.add_child(_guest)
	_rescue = Rescue.new()
	_rescue.company = _company
	_rescue.arena = _arena
	_company.add_child(_rescue)
	# Somebody to fight, far away.
	var enemy: Enemy = Arena.THIEF.instantiate()
	enemy.setup(_arena.player, _arena.director, _arena.effects, 1.0, 1.0)
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	enemy.position = Vector3(0, 0, -40)
	_arena.take_guest(enemy)
	await wait_ticks(4)


func _close() -> void:
	_arena.queue_free()
	await tree.process_frame


## The guest is this far during these ticks.
func _stay(ticks: int, far: float, life: float = 1.0) -> void:
	for i: int in ticks:
		_time += 1.0 / 60.0
		var at: Vector3 = _arena.player.global_position + Vector3(far, 0.0, 0.0)
		if i % 3 == 0:
			_guest.hear(PackedFloat32Array([_time, at.x, at.y, at.z, 0, 0, 1, 0, life]))
		await wait_ticks(1)


func test_a_friend_stands_him_up() -> void:
	await _open()
	await _stay(20, 8.0)
	_arena.player.health.damage(100000)
	await _stay(400, 8.0)
	check(_arena.player.is_dead() and _arena.is_waited_for and _ends.is_empty(), "he waits as long as a friend stands")
	await _stay(90, 1.5)
	check(_arena.help_part > 0.3 and _arena.player.is_dead(), "somebody is near: %.2f" % _arena.help_part)
	await _stay(40, 8.0)
	check(_arena.help_part < 0.5, "who leaves loses what was done")
	await _stay(150, 1.5)
	check(_arena.player.state == Player.State.RISE, "he gets up")
	check(_arena.player.health.health == roundi(_arena.player.health.max_health * Rescue.SHARE), "with half of the life")
	check(_arena.player.is_invulnerable(), "and nobody hurts him meanwhile")
	await _stay(Player.RISE_TICKS + 3, 1.5)
	check(_arena.player.state == Player.State.MOVE, "then he fights again")
	await _stay(200, 1.5)
	check(_ends.is_empty() and not _arena.is_waited_for, "the hunt goes on")
	await _close()


func test_with_everybody_down_it_is_over() -> void:
	await _open()
	await _stay(20, 1.5)
	_arena.player.health.damage(100000)
	await _stay(60, 1.5)
	await _stay(Arena.RESPAWN_TICKS + 30, 1.5, 0.0)
	check(_guest.is_dead(), "both are down")
	check(_ends == [false], "and it is over once: %s" % [_ends])
	await _close()


func test_alone_or_abandoned_it_is_over() -> void:
	await _open()
	await _stay(20, 5.0)
	_arena.player.health.damage(100000)
	await _stay(100, 5.0)
	check(_ends.is_empty(), "she is still here")
	# Back to the lobby.
	await _stay(Arena.RESPAWN_TICKS + 30, 1000.0)
	check(_ends == [false], "nobody is left to help")
	await _close()


func test_with_nobody_to_fight_he_gets_up() -> void:
	await _open()
	await _stay(20, 20.0)
	_arena.player.health.damage(100000)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	await _stay(Rescue.RISE_TICKS + 20, 20.0)
	check(not _arena.player.is_dead(), "the fight is over: he gets up by himself")
	await _close()


func test_the_friend_on_the_ground_is_seen() -> void:
	await _open()
	var names: Array[String] = []
	_arena.ally_fell.connect(func(nick: String) -> void: names.append(nick))
	await _stay(20, 1.5)
	await _stay(80, 1.5, 0.0)
	check(names == ["Bia"], "it is told once: %s" % [names])
	check(_rescue._marks.size() == 1 and _rescue.part_of(_guest) > 0.2, "with the ring that fills")
	_guest.rise_again(1.0)
	check(_guest.is_dead(), "only her own computer stands her up")
	await _stay(20, 1.5, 0.5)
	check(_guest.state == Player.State.RISE and _rescue._marks.is_empty(), "she gets up here too")
	await _stay(Player.RISE_TICKS + 5, 1.5, 0.5)
	check(_guest.state == Player.State.MOVE, "and walks")
	# Somebody who leaves while on the ground.
	await _stay(30, 1.5, 0.0)
	_company._heroes.erase(7)
	_guest.queue_free()
	await wait_ticks(5)
	check(_rescue._parts.is_empty() and _rescue._marks.is_empty(), "nothing is left of who leaves")
	await _close()
