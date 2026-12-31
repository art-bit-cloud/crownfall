extends TestCase
## The halls between the gate and the first king: three packs of weak ones, a fall that costs little, and the door to the throne.

const FOLDER: String = "user://test_saves"


func _until(done: Callable, ticks: int = 900) -> bool:
	for i: int in ticks:
		if done.call():
			return true
		await wait_ticks(1)
	return false


func _open(chapter: StringName, has_fallen: bool) -> Main:
	Session.store.folder = FOLDER
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.reset()
	Session.campaign.go_to(chapter)
	if has_fallen:
		Session.campaign.fell(Campaign.FIRST_KING)
	Session.store.write(Session.to_data())
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(main)
	await wait_ticks(10)
	main._continue()
	return main


func _close(main: Main) -> void:
	# or what this one still had to write would fall on the file of the next one
	Session.finish_saving()
	Session.is_saving = false
	tree.paused = false
	main.queue_free()
	await wait_ticks(5)
	Session.store.folder = "user://saves"
	Session.reset()


## Walks it all, from the gate to the throne, and every pack on the way.
func test_the_whole_way_can_be_walked() -> void:
	var main: Main = await _open(&"hall", false)
	check(await _until(func() -> bool: return main.hall_walk != null and not main._curtain.visible), "the match goes on in the halls")
	var walk: HallWalk = main.hall_walk
	check(main.throne == null and main.arena.alive_enemies() == 0 and not walk.is_open, "nobody is there yet and the door is closed")
	main.player.health.setup(1000000)
	var goals: Array[Vector3] = [Vector3(0.0, 0.0, -7.0), Vector3(0.0, 0.0, -21.0), Vector3(24.0, 0.0, -32.0)]
	for i: int in goals.size():
		if i == 2:
			check(await _go(main, Vector3(4.0, 0.0, -32.0)), "he turns into the gallery")
		check(await _go(main, goals[i]), "he walks to %s, and stops at %s" % [goals[i], main.hall.to_local(main.player.global_position)])
		check(await _until(func() -> bool: return walk._is_up), "the pack %d rises" % i)
		var many: int = main.arena.alive_enemies()
		check(many == (HallWalk.PACKS[i][2] as Array).size(), "all of it: %d" % many)
		for enemy: Node in tree.get_nodes_in_group(&"enemies"):
			var at: Vector3 = main.hall.to_local((enemy as Node3D).global_position)
			check(at.y > -0.5 and at.y < 1.5, "on the floor: %s" % at)
		if i == 1:
			main.player.health.damage(100000000)
			check(await _until(func() -> bool: return not main.player.is_dead()), "the hero stands up again")
			check(walk.beaten == 1 and main.arena.alive_enemies() == 0, "only this pack comes back")
			main.player.health.setup(1000000)
			check(await _go(main, goals[i]) and await _until(func() -> bool: return walk._is_up), "and it rises again")
		check(await _until(func() -> bool:
			for enemy: Node in tree.get_nodes_in_group(&"enemies"):
				(enemy as Enemy).hurtbox.take(Hit.new(100000000, Vector3.FORWARD, 1.0))
			return walk.beaten == i + 1), "it falls")
	check(walk.is_open, "the door opens after the last")
	check(await _go(main, HallWalk.FIRE + Vector3(-0.4, 0.0, -2.2)) and walk.is_at_fire, "he stands beside the fire")
	main.player.health.damage(100)
	var press: InputEventAction = InputEventAction.new()
	press.action = &"interact"
	press.pressed = true
	main._unhandled_input(press)
	check(main.screens.top() == main.build_screen and main.player.health.health == main.player.health.max_health, "whole again, and he may rise in level")
	main.screens.close_all()
	await wait_ticks(5)
	_go(main, Vector3(45.0, 0.0, -32.0))
	check(await _until(func() -> bool: return main.throne != null and not main._curtain.visible), "it leads to the court of the king")
	Input.action_release(&"move_forward")
	check(main.hall == null and main.hall_walk == null and Session.campaign.chapter == &"throne", "only the court is left")
	check(main.player.has_controls and main.throne.part == ThroneFight.Part.WAIT, "and the king waits")
	await _close(main)


func _go(main: Main, goal: Vector3) -> bool:
	Input.action_press(&"move_forward")
	var is_there: bool = await _until(func() -> bool:
		if main.hall == null:
			return true
		var way: Vector3 = main.hall.to_global(goal) - main.player.global_position
		way.y = 0.0
		main.camera_rig._yaw = ViewMath.facing_yaw(way.normalized())
		return way.length() < 0.8, 700)
	Input.action_release(&"move_forward")
	return is_there
