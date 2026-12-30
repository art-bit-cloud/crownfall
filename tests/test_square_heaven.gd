extends TestCase
## The Captive Sky keeps the rules of the square (the same tests of the other squares, run in it), and its own:
## the glass answers the steps, the gate answers whoever comes near, and it has its own sounds.

const Squares: GDScript = preload("res://tests/test_square_sketches.gd")
const Square: GDScript = preload("res://tests/test_square.gd")


## A test of the other squares, here.
func _as_the_others(which: GDScript, title: StringName) -> void:
	var other: TestCase = which.new()
	other.tree = tree
	if &"roads" in other:
		other.set(&"roads", {"heaven": [Vector3(12, 0, 5), Vector3(13, 0, -6), Vector3(9.4, 0, -14.8)]} as Dictionary[String, Array])
	LobbySketch.wanted = "heaven"
	await other.call(title)
	LobbySketch.wanted = ""
	checks += other.checks
	failures.append_array(other.failures)


func test_the_whole_way_and_back() -> void:
	await _as_the_others(Squares, &"test_the_whole_way_and_back")


func test_the_king_falls_and_the_hunt_ends() -> void:
	await _as_the_others(Square, &"test_the_king_falls_and_the_hunt_ends")


func test_an_old_save_enters_through_the_square() -> void:
	await _as_the_others(Square, &"test_an_old_save_enters_through_the_square")


func test_nobody_leaves_the_square() -> void:
	await _as_the_others(Squares, &"test_nobody_leaves_the_square")


func test_the_portal_is_reached_on_foot() -> void:
	await _as_the_others(Squares, &"test_the_portal_is_reached_on_foot")


func test_every_player_has_a_place_and_every_spot_can_be_reached() -> void:
	await _as_the_others(Squares, &"test_every_player_has_a_place_and_every_spot_can_be_reached")


func test_the_sky_is_alive() -> void:
	LobbySketch.wanted = "heaven"
	var way: Object = Square.new()
	way.set(&"tree", tree)
	way.call(&"_empty_folder")
	var main: Main = await way.call(&"_open_game")
	main._begin_new(Session.CLASSES[0])
	await way.call(&"_until", Callable(way, &"_in_square").bind(main))
	var sky: LobbyHeaven = main.square
	check(main.pause_menu.calm_place == &"PLACE_HEAVEN" and tr(&"PLACE_HEAVEN") != "PLACE_HEAVEN", "the place has its name")
	check(main.music._place_sound == &"amb_heaven", "and its own air")
	for sound: StringName in [sky.step_sound, sky.gate_sound] as Array[StringName]:
		check(HeavenSounds.EFFECTS.has(sound), "%s exists" % sound)
	for sound: StringName in HeavenSounds.SONGS:
		var wave: AudioStreamWAV = Sounds.looped(Sounds.song(sound)) as AudioStreamWAV
		check(wave.loop_mode == AudioStreamWAV.LOOP_FORWARD and wave.loop_end > wave.mix_rate, "%s goes on: ends at %d" % [sound, wave.loop_end])
	var before: Array[Basis] = []
	for part: Node3D in sky._wheels + sky._cages + [sky._gate_wheel]:
		before.append(part.basis)
	Input.action_press(&"move_forward", 1.0)
	await wait_ticks(60)
	Input.action_release(&"move_forward")
	check(Array(sky._steps).any(func(step: Vector4) -> bool: return step.z >= 0.0 and step.w > 0.0), "the steps leave rings on the glass")
	var parts: Array = sky._wheels + sky._cages + [sky._gate_wheel]
	for i: int in parts.size():
		check(not (parts[i] as Node3D).basis.is_equal_approx(before[i]), "%s turns" % parts[i])
	await way.call(&"_stand_at", main, &"portal")
	await wait_ticks(60)
	check(sky._call > 0.9, "the gate wakes up: %.2f" % sky._call)
	main.player.global_position = sky.spawn_point()
	await wait_ticks(90)
	check(sky._call < 0.1, "and sleeps again: %.2f" % sky._call)
	await way.call(&"_close", main)
	LobbySketch.wanted = ""
	way.call(&"_finish")


## The wall around has no gap, and the crown, the hand and the shops hold the hero.
func test_the_edge_is_closed() -> void:
	var sky: Node3D = (load(LobbySketch.SKETCHES["heaven"]) as PackedScene).instantiate()
	sky.set_script(null)
	tree.root.add_child(sky)
	await wait_ticks(4)
	var space: PhysicsDirectSpaceState3D = sky.get_world_3d().direct_space_state
	for i: int in 720:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 720.0)
		for high: float in [0.4, 1.4, 8.0] as Array[float]:
			check(not space.intersect_ray(PhysicsRayQueryParameters3D.create(way * 10.0 + Vector3.UP * high, way * 26.0 + Vector3.UP * high, 1)).is_empty(), "%.1f degrees at %.1f m is closed" % [i * 0.5, high])
			check(high > 4.0 or not space.intersect_ray(PhysicsRayQueryParameters3D.create(way * 10.0 + Vector3.UP * high, Vector3.UP * high, 1)).is_empty(), "the crown at %.1f degrees" % (i * 0.5))
	sky.queue_free()
	await wait_ticks(2)
