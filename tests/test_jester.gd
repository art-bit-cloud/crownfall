extends TestCase
## The fight with the king of the circus: blows, the vanishing, the boxes that strike him too, the false ones, the change and the end.

var _lab: CircusLab
var _king: JesterKing
var _hero: Player
var _took: Array[int] = []


func _open() -> void:
	seed(7)
	Session.reset()
	Settings.using_controller = false
	_lab = (load("res://scenes/lab/circus_lab.tscn") as PackedScene).instantiate()
	tree.root.add_child(_lab)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_lab.go_in()
	_lab.fight()
	_hero = _lab.player
	_hero.has_controls = false
	_took.clear()
	_hero.hurtbox.hit_taken.connect(func(hit: Hit) -> void: _took.append(hit.damage))
	_king = _lab.king
	await wait_ticks(3)


func _close() -> void:
	HitStop.clear()
	Engine.time_scale = 1.0
	_lab.free()
	await tree.process_frame


## He looks along -Z from the middle of the ring.
func _place(hero: Vector3) -> void:
	HitStop.clear()
	_king.clean()
	_king._hello = 0
	_king.hurtbox.invulnerable = false
	_king._change_state(Enemy.State.CHASE)
	_king.rests = 1000000
	_king.global_position = CircusLab.FAR + Vector3(0.0, 0.05, 0.0)
	_king._was = _king.global_position
	_king.visual.rotation.y = 0.0
	_hero.respawn(CircusLab.FAR + hero + Vector3.UP * 0.05)
	_hero.health.setup(1000000)
	_hero.hurtbox.invulnerable = false
	_hero._hurt_safe = 0
	await wait_ticks(2)
	_took.clear()


func _strike(path: String) -> void:
	_king.strike_with(load("res://data/attacks/jester_%s.tres" % path) as BossAttack)
	_king.rests = 1000000


func _finish(limit: int = 600) -> void:
	for i: int in limit:
		if _king.state == Enemy.State.CHASE:
			return
		await wait_ticks(1)


func _change() -> void:
	_king.health.damage(_king.health.health - _king.health.max_health / 2)
	await wait_ticks(3)
	await _finish()


func _inside(who: Node3D) -> bool:
	var here: Vector3 = who.global_position - CircusLab.FAR
	return Vector2(here.x, here.z).length() < CircusTent.RING + 0.6 and absf(here.y) < 0.6


func test_every_blow_is_announced_and_has_its_clip() -> void:
	var data: EnemyData = load("res://data/enemies/jester_king.tres")
	for attack: BossAttack in data.attacks:
		var clip: Dictionary = JesterClips.ALL.get(attack.animation, {})
		check(not clip.is_empty(), "%s has a clip" % attack.kind)
		check(attack.startup_ticks >= 35, "%s warns before" % attack.kind)
		if attack.kind not in [&"vanish", &"cannon"]:
			check_equal(attack.total_ticks(), int(clip["ticks"]), "%s keeps the pace of its clip" % attack.kind)
		if JesterKing.BEATS.has(attack.kind):
			check(attack.active_ticks >= int(JesterKing.BEATS[attack.kind][-1]) + JesterKing.BEAT_TICKS, "%s: the last beat counts" % attack.kind)


func test_he_bows_first_and_the_ways_are_shut() -> void:
	await _open()
	check(_king._hello > 0 and _king.hurtbox.invulnerable, "he bows, and nobody strikes him")
	check(_lab.tent.has_fight() and is_instance_valid(_lab.tent._gates), "guests stand in the ways out")
	for ahead: Vector3 in [Vector3(0.0, 0.0, 22.0), Vector3(0.0, 0.0, -20.0)]:
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(CircusLab.FAR + Vector3.UP * 2.0, CircusLab.FAR + ahead + Vector3.UP * 2.0, _hero.collision_mask)
		var hit: Dictionary = _lab.get_world_3d().direct_space_state.intersect_ray(ray)
		check(not hit.is_empty() and absf((hit["position"] as Vector3).z - CircusLab.FAR.z) < 17.0, "nobody leaves by %s" % ahead)
	await wait_ticks(JesterKing.HELLO + 4)
	check(not _king.hurtbox.invulnerable, "and then he may be struck")
	await _close()


func test_the_blows_count_once_for_each_beat() -> void:
	await _open()
	for case: Array in [["slash", Vector3(0.0, 0.0, -2.2), 3], ["spin", Vector3(0.0, 0.0, -3.0), 2], ["stab", Vector3(0.0, 0.0, -2.4), 2]]:
		await _place(case[1])
		_strike(case[0])
		for i: int in 200:
			_hero._hurt_safe = 0
			_hero.hurtbox.invulnerable = false
			_hero.global_position = CircusLab.FAR + (case[1] as Vector3) + (_king.global_position - CircusLab.FAR) * Vector3(1.0, 0.0, 1.0)
			await wait_ticks(1)
			if _king.state == Enemy.State.CHASE:
				break
		check_equal(_took.size(), case[2], "%s: blows that reached" % case[0])
		await _place(Vector3(0.0, 0.0, 9.0))
		_strike(case[0])
		await _finish()
		check_equal(_took.size(), 0, "%s: far away nothing happens" % case[0])
	await _close()


func test_the_leap_falls_where_the_hero_was() -> void:
	await _open()
	await _place(Vector3(0.0, 0.0, -9.0))
	_strike("leap")
	await _finish()
	check_equal(_took.size(), 1, "it reaches who stays")
	check(_king._far_from(_hero) < 4.0, "and he is there")
	await _place(Vector3(0.0, 0.0, -9.0))
	_strike("leap")
	await wait_ticks(JesterKing.LEAP_FROM + 2)
	_hero.global_position += Vector3(5.0, 0.0, 0.0)
	await _finish()
	check_equal(_took.size(), 0, "who leaves is free")
	await _close()


func test_he_vanishes_and_comes_from_behind() -> void:
	await _open()
	await _place(Vector3(0.0, 0.0, -6.0))
	_hero.visual.rotation.y = PI
	_strike("vanish")
	await wait_ticks(60)
	check(_king.is_gone() and not _king.visual.visible and _king.hurtbox.invulnerable, "he is gone")
	check(not _king.is_in_group(&"enemies"), "and nobody aims at him")
	for i: int in 200:
		if not _king.is_gone():
			break
		await wait_ticks(1)
	check(_king.visual.visible and _king.kind() == &"stab" and _king.is_in_group(&"enemies"), "he is back with the daggers")
	var way: Vector3 = _king.global_position - _hero.global_position
	check(way.dot(_hero.get_facing()) < 0.0 and way.length() < 3.6, "behind the hero, at %s" % way)
	check(_inside(_king), "inside of the ring")
	await _finish()
	await _place(Vector3(0.0, 0.0, -12.5))
	_hero.visual.rotation.y = PI
	_strike("vanish")
	await _finish()
	check(_inside(_king), "also when the hero has the fence behind him")
	await _close()


func test_the_fan_of_daggers() -> void:
	await _open()
	await _place(Vector3(0.0, 0.0, -7.0))
	_strike("throw")
	await _finish()
	check_equal(_took.size(), 1, "one of them reaches who stays in front")
	await _place(Vector3(7.0, 0.0, -1.0))
	_king.visual.rotation.y = 0.0
	_king._attack = null
	_strike("throw")
	_king.turn_rate = 0.0
	await _finish()
	check_equal(_took.size(), 0, "who is at his side is free")
	_king.turn_rate = 3.4
	_king.is_second = true
	await _place(Vector3(0.0, 0.0, -7.0))
	_strike("throw")
	await wait_ticks(64)
	check_equal(_king.litter.get_children().filter(func(one: Node) -> bool: return one is JesterKnife).size(), JesterKing.KNIVES[1], "more of them in the second part")
	# they come back by who stands between them and him
	_took.clear()
	_hero._hurt_safe = 0
	for i: int in 160:
		_hero._hurt_safe = 0
		_hero.hurtbox.invulnerable = false
		await wait_ticks(1)
	check(_took.size() >= 1, "and they go back through the hero")
	check(_king.litter.get_child_count() == 0, "none stays")
	await _close()


func test_the_run_goes_through_the_hero() -> void:
	await _open()
	await _place(Vector3(0.0, 0.0, -6.0))
	_strike("rush")
	await wait_ticks(41 + JesterKing.RUN_TICKS + 3)
	check(_took.size() == 1, "he cuts when he goes by")
	check(_king.global_position.z < _hero.global_position.z - 1.5, "and he is on the other side")
	for i: int in 160:
		_hero._hurt_safe = 0
		_hero.hurtbox.invulnerable = false
		await wait_ticks(1)
		if _king.state == Enemy.State.CHASE:
			break
	check_equal(_took.size(), 3, "three times")
	check(_inside(_king) and _king.collision_layer == _king._body_layer, "inside of the ring, and solid again")
	await _close()


func test_the_balls_burst_and_know_no_friends() -> void:
	await _open()
	await _place(Vector3(0.0, 0.0, -8.0))
	_strike("juggle")
	await wait_ticks(52 + JesterBomb.FLIGHT)
	check_equal(_took.size(), 0, "nothing bursts before the fuse ends")
	await wait_ticks(JesterBomb.FUSE + 4)
	check(_took.size() >= 1, "it strikes who stays")
	check(_king.state != Enemy.State.HURT, "he is far from it")
	await _place(Vector3(0.0, 0.0, -1.6))
	_strike("juggle")
	await wait_ticks(52 + JesterBomb.FLIGHT + JesterBomb.FUSE + 6)
	check(_king.state == Enemy.State.HURT, "brought to him, it makes him fall on his knees")
	await _close()


func test_the_cannon() -> void:
	await _open()
	for stays: bool in [true, false]:
		await _place(Vector3(0.0, 0.0, -9.0))
		_strike("cannon")
		await wait_ticks(JesterKing.CANNON_COMES + 4)
		check(_king.is_gone() and is_instance_valid(_king._cannon), "he is gone, and the cannon is there")
		check(_king._far_from(_hero) > 12.0, "on the other side")
		await wait_ticks(JesterKing.CANNON_LOCKS - JesterKing.CANNON_COMES)
		if not stays:
			_hero.global_position += Vector3(5.0, 0.0, 0.0)
		await wait_ticks(20)
		check(_king.visual.visible and not _king.hurtbox.invulnerable, "he flies, and he may be struck")
		for i: int in 80:
			if _king.state == Enemy.State.HURT:
				break
			await wait_ticks(1)
		check_equal(_took.size(), 1 if stays else 0, "it reaches only who stays in the way")
		check(_king.state == Enemy.State.HURT and _king._hurt_ticks >= 120, "and he falls on his knees at the end")
		check(_inside(_king) and _king.collision_layer == _king._body_layer, "inside of the ring")
	await _close()


func test_the_box_strikes_the_king_too() -> void:
	await _open()
	await _place(Vector3(0.0, 0.0, -8.0))
	_strike("box")
	await wait_ticks(50)
	var boxes: Array[Node] = tree.get_nodes_in_group(&"boxes")
	check_equal(boxes.size(), 1, "one box in the first part")
	await _finish()
	await wait_ticks(60)
	check_equal((boxes[0] as JesterBox).part, JesterBox.Part.WAIT, "it waits while nobody is near")
	_hero.respawn((boxes[0] as JesterBox).global_position + Vector3(0.0, 0.05, -2.0))
	_king.global_position = (boxes[0] as JesterBox).global_position + Vector3(0.0, 0.05, 2.2)
	_hero._hurt_safe = 0
	_hero.hurtbox.invulnerable = false
	_took.clear()
	await wait_ticks(JesterBox.SHAKE_TICKS + 6)
	check_equal(_took.size(), 1, "it strikes who stays near")
	check(_king.state == Enemy.State.HURT, "and the king, who was beside it, is on his knees")
	check(_king._hurt_ticks >= 120, "for long enough (%d)" % _king._hurt_ticks)
	await _finish()
	check(_king.state == Enemy.State.CHASE, "and he gets up")
	await _close()


func test_the_false_ones() -> void:
	await _open()
	await _place(Vector3(0.0, 0.0, -4.0))
	await _change()
	check(_king.is_second, "the second part")
	await _place(Vector3(0.0, 0.0, -4.0))
	_king._fill_the_ring()
	await wait_ticks(4)
	check_equal(_king.copies.size(), JesterKing.COPIES, "the ring is full of him")
	var mirrored: float = (_king.copies[0].visual.skeleton().get_parent() as Node3D).scale.x
	check(mirrored < 0.0 and (_king.visual.skeleton().get_parent() as Node3D).scale.x > 0.0, "the false ones are seen in a mirror")
	for copy: JesterKing in _king.copies:
		check(_inside(copy), "inside of the ring")
	var false_one: JesterKing = _king.copies[0]
	false_one.hurtbox.take(Hit.new(50, Vector3.FORWARD, 1.0))
	check(false_one.is_alive() and false_one._fuse > 0, "a false one burns before it bursts")
	_hero.global_position = false_one.global_position + Vector3(1.2, 0.0, 0.0)
	_took.clear()
	await wait_ticks(JesterKing.FUSE + 6)
	check(not is_instance_valid(false_one) or not false_one.is_alive(), "it is gone")
	check(_took.size() >= 1, "and it hurt who stayed beside it")
	_king.hurtbox.take(Hit.new(50, Vector3.FORWARD, 1.0))
	await wait_ticks(3)
	check(_king.copies.is_empty() and _king.state == Enemy.State.HURT, "the real one is found: the others go and he falls on his knees")
	await _close()


func test_he_dies_and_the_ways_open() -> void:
	await _open()
	await _place(Vector3(0.0, 0.0, -4.0))
	await _change()
	_king._fill_the_ring()
	await wait_ticks(4)
	_king.health.damage(_king.health.health)
	await wait_ticks(8)
	check(not _king.is_alive() and not _lab.tent.has_fight(), "the king is dead")
	check(not is_instance_valid(_lab.tent._gates), "the ways are open")
	var left: int = tree.get_nodes_in_group(&"enemies").filter(func(one: Node) -> bool: return one is JesterKing and (one as JesterKing).is_alive()).size()
	check_equal(left, 0, "and no false one is left")
	await wait_ticks(420)
	check(not is_instance_valid(_king), "only the smoke is left")
	await _close()


func test_the_show_ends_in_the_fight_and_the_fight_begins_again() -> void:
	await _open()
	_lab._take_king_away()
	_lab.tent._open_ways()
	_lab.tent._cues.erase(&"called")
	_lab.tent._over_time = 0.0
	await wait_ticks(int(CircusTent.PAUSE * 60.0) + 20)
	check(is_instance_valid(_lab.king) and _lab.tent.has_fight(), "he comes to the ring after the show")
	var first: JesterKing = _lab.king
	_hero.health.damage(_hero.health.health)
	await wait_ticks(int(CircusLab.AGAIN * 60.0) + 90)
	check(is_instance_valid(_lab.king) and _lab.king != first and not _hero.is_dead(), "who falls stands up, and the fight begins again")
	await _close()


## Alone against somebody who only stands: whatever he picks, he stays in the ring and never stops.
## The hero stands against the fence, and the king walks, runs, cuts and is shoved after him.
func test_nothing_takes_him_out_of_the_ring() -> void:
	await _open()
	await _place(Vector3(0.0, 0.0, CircusTent.RING + 2.5))
	_king.rests = 100000
	var out: int = 0
	for i: int in 420:
		if i == 200:
			_strike("slash")
		if i > 320:
			_king._slide = Vector3.BACK * 12.0
		await wait_ticks(1)
		if not _inside(_king):
			out += 1
	check_equal(out, 0, "ticks out of the ring")
	check(_king.global_position.z - _king.ring.z > CircusTent.RING - 1.0, "he goes as far as the edge")
	await _close()


func test_a_long_fight() -> void:
	await _open()
	_hero.health.setup(100000000)
	_king._hello = 1
	var kinds: Dictionary[StringName, int] = {}
	var out: int = 0
	var idle: int = 0
	for i: int in 3600:
		if i == 1500:
			_lab.bring_to(0.5)
		await wait_ticks(1)
		if _king.state == Enemy.State.ATTACK:
			kinds[_king.kind()] = kinds.get(_king.kind(), 0) + 1
			idle = 0
		elif _king.state == Enemy.State.CHASE and _king._hello == 0:
			idle += 1
			if idle > 700:
				break
		if not _inside(_king):
			out += 1
	print("    jester blows, in ticks: ", kinds, "; blows taken ", _took.size())
	check(idle <= 700, "he never stops")
	check_equal(out, 0, "ticks out of the ring")
	check(kinds.size() >= 5, "he uses all that he knows")
	check(_king.is_second, "and reaches the second part")
	await _close()


func check_equal(actual: int, expected: int, message: String) -> void:
	check(actual == expected, "%s: %d instead of %d" % [message, actual, expected])
