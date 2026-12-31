extends "res://tests/test_case.gd"
## The beginning of a new match: the field, the scene at the castle, its guard, and the gate that leads to the square.

const FOLDER: String = "user://test_saves"


func _until(done: Callable, ticks: int = 900) -> bool:
	for i: int in ticks:
		if done.call():
			return true
		await wait_ticks(1)
	return false


## Opening and closing the pause in the middle of a scene does not bring the HUD back over it.
func _pause(main: Main) -> void:
	main.screens.open(main.pause_menu)
	await wait_ticks(5)
	main.screens.close_all()
	await wait_ticks(5)


func test_the_guard_falls_and_the_gate_opens() -> void:
	Session.store.folder = FOLDER
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(main)
	await wait_ticks(10)
	main._begin_new(Session.CLASSES[2])
	check(await _until(func() -> bool: return main.journey != null and not main._curtain.visible), "a new game starts in the field")
	check(await _until(func() -> bool: return main.journey.intro != null and main.journey.intro.is_running), "the land is shown first")
	check(not main.player.has_controls and not main.hud.visible, "nobody plays while it is shown")
	await _pause(main)
	check(not main.hud.visible and not tree.paused, "after a pause the land goes on without the HUD")
	main.journey.intro.skip()
	check(await _until(func() -> bool: return main.journey.intro == null), "it can be skipped")
	check(main.player.has_controls and main.hud.visible and main.camera.current and Session.campaign.has_seen(&"intro"), "and the hero is ready")
	var story: Arrival = main.journey.arrival
	main.player.respawn(story._ground(0.0, Arrival.HERO_FROM))
	check(await _until(func() -> bool: return story.is_running), "the scene begins on the hill")
	check(not main.player.has_controls and not main.hud.visible, "nobody plays during it")
	await wait_ticks(60)
	await _pause(main)
	check(not main.hud.visible and not tree.paused, "after a pause the scene goes on without the HUD")
	story.skip()
	check(await _until(func() -> bool: return story.is_done), "it can be skipped")
	check(main.player.has_controls and main.hud.visible and main.player.is_armed and main.camera.current, "the hero is ready")
	check(story.guard.is_alive() and story.guard is Chainer and story.guard.is_physics_processing(), "the guard is there")
	await _pause(main)
	check(main.hud.visible, "in the fight the HUD comes back from the pause")
	main.player.health.damage(100000000)
	check(await _until(func() -> bool: return not main.player.is_dead()), "the hero stands up again")
	check(story.is_done and story.guard.is_alive() and main.journey.arrival == story, "and the scene is not seen twice")
	check(not story.is_beaten(), "the guard waits for him")
	for i: int in 400:
		if story.is_beaten():
			break
		story.guard.hurtbox.take(Hit.new(100000000, Vector3.FORWARD, 1.0))
		await wait_ticks(1)
	check(story.is_beaten(), "the guard falls")
	check(await _until(func() -> bool: return story._block.disabled), "the bars go up")
	main.player.respawn(story._ground(0.0, 12.0))
	check(await _until(func() -> bool: return main.hall_walk != null and not main._curtain.visible), "the gate leads to the halls of the castle")
	check(main.field == null and main.hall.visible and main.throne == null and Session.campaign.chapter == &"hall", "only the halls are left")
	Session.is_saving = false
	tree.paused = false
	main.queue_free()
	await wait_ticks(5)
	Session.store.folder = "user://saves"
	Session.reset()
