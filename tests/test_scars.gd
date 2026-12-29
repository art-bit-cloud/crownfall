extends TestCase
## The ground that the Lutador breaks.

var _arena: Arena


func _open() -> GroundScars:
	Session.reset()
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	await wait_ticks(5)
	var scars: GroundScars = _arena.effects.scars
	# the time runs here by hand
	scars.set_process(false)
	return scars


func _close() -> void:
	_arena.queue_free()
	await tree.process_frame
	Session.reset()


func _pass(scars: GroundScars, seconds: float) -> void:
	for i: int in ceili(seconds * 4.0):
		scars._process(0.25)


func test_broken_ground_lasts_two_minutes_while_it_is_seen() -> void:
	var scars: GroundScars = await _open()
	var here: Vector3 = _arena.player.global_position
	scars.break_at(here, 2.9)
	scars.set_process(false)
	check(scars.open.size() == 1, "The blow breaks the ground")
	var stays: bool = true
	for i: int in 118 * 4:
		scars.open[0].unseen = 0.0
		scars._process(0.25)
		stays = stays and scars.open.size() == 1 and scars.open[0].closing == 0.0
	check(stays, "It is still open at 118 s")
	for i: int in 8 * 4:
		scars._process(0.25)
	check(scars.open.is_empty(), "It is closed at 126 s")
	await tree.process_frame
	check(scars.get_child_count() == 0, "And no stone is left")
	await _close()


func test_broken_ground_closes_when_nobody_sees_it() -> void:
	var scars: GroundScars = await _open()
	var camera: Camera3D = Camera3D.new()
	_arena.add_child(camera)
	camera.look_at_from_position(_arena.player.global_position + Vector3(0, 5, 5), _arena.player.global_position)
	camera.make_current()
	scars.break_at(_arena.player.global_position + Vector3(0, 0, 500), 2.9)
	scars.set_process(false)
	_pass(scars, 9.0)
	check(scars.open.size() == 1 and scars.open[0].closing == 0.0, "A turn of the camera does not close it")
	_pass(scars, 8.0)
	check(scars.open.is_empty(), "It closes after some time out of the picture")
	await _close()


func test_there_is_a_limit_of_broken_ground() -> void:
	var scars: GroundScars = await _open()
	var here: Vector3 = _arena.player.global_position
	for i: int in 30:
		scars.break_at(here + Vector3(i * 4.0, 0, 0), 2.9)
	check(scars.open.size() <= 8, "Never more than the ground knows how to show: %d" % scars.open.size())
	for i: int in 8:
		scars._process(0.25)
	var alive: int = scars.open.size()
	check(alive <= scars.most(), "The oldest leave: %d of %d" % [alive, scars.most()])
	var before: int = scars.open.size()
	scars.break_at(scars.open[-1].at, 2.9)
	check(scars.open.size() == before, "The same place does not break twice")
	scars.clear()
	await tree.process_frame
	check(scars.open.is_empty() and scars.get_child_count() == 0, "Everything goes when the place changes")
	await _close()
