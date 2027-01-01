extends TestCase
## The gate of the circus kingdom: the way in is open, the canvas and the edge of the land are not, and every piece has its material.

var _lab: CircusLab


func _open() -> void:
	seed(7)
	Session.reset()
	_lab = (load("res://scenes/lab/circus_lab.tscn") as PackedScene).instantiate()
	tree.root.add_child(_lab)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_lab.player.has_controls = false
	await wait_ticks(4)


func _close() -> void:
	HitStop.clear()
	Engine.time_scale = 1.0
	_lab.free()
	await tree.process_frame


## What a body as wide as the hero touches on the way from a place to another.
func _touched(from: Vector3, to: Vector3) -> bool:
	var shape: SphereShape3D = SphereShape3D.new()
	shape.radius = 0.45
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	query.transform.origin = from + Vector3.UP
	query.motion = to - from
	return _lab.get_world_3d().direct_space_state.cast_motion(query)[0] < 1.0


func test_the_way_is_open_and_the_canvas_is_not() -> void:
	await _open()
	var last: Vector3 = CircusKingdom.START
	for gone: int in range(-12, 122, 2):
		var here: Vector3 = Vector3(CircusKingdom.lane_x(-gone), 0.05, -gone)
		check(not _touched(last, here), "the way is free up to z %d" % -gone)
		last = here
	for x: float in [-28.0, -15.0, -10.4, 10.4, 15.0, 28.0]:
		check(_touched(Vector3(x, 0.05, 14.0), Vector3(x, 0.05, -14.0)), "the canvas stops the hero at x %d" % int(x))
	check(_touched(Vector3(0.0, 0.05, 20.0), Vector3(0.0, 0.05, 60.0)), "nobody leaves by the back")
	for side: float in [-1.0, 1.0]:
		check(_touched(Vector3(0.0, 0.05, 20.0), Vector3(side * 60.0, 0.05, 20.0)), "nobody leaves by the woods")
	check(_touched(Vector3(side_free(), 0.05, -130.0), Vector3(14.0, 0.05, -158.0)), "the great tent is shut")
	await _close()


func test_no_piece_is_left_without_its_material() -> void:
	await _open()
	for node: Node in _lab.land.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		for i: int in part.mesh.get_surface_count():
			var paint: Material = part.get_active_material(i)
			var is_image: bool = paint is BaseMaterial3D and (paint as BaseMaterial3D).albedo_texture != null
			check(paint != null and (is_image or part.material_override != null or part.get_surface_override_material(i) != null), "%s has its material" % part.name)
	await _close()


func test_the_hero_stands_on_the_ground() -> void:
	await _open()
	await wait_ticks(40)
	check_near(_lab.player.global_position.y, 0.0, 0.1, "the hero stands on the ground")
	await _close()


func side_free() -> float:
	return CircusKingdom.lane_x(-130.0)


func test_the_wall_goes_all_around() -> void:
	await _open()
	var corners: PackedVector2Array = CircusKingdom.ring_corners()
	check(corners[0].distance_to(Vector2(-46.0, -15.5)) < 0.1 and corners[-1].distance_to(Vector2(46.0, -15.5)) < 0.1, "it starts and ends at the gate")
	for i: int in corners.size() - 1:
		for share: float in [0.05, 0.5, 0.95]:
			var spot: Vector2 = corners[i].lerp(corners[i + 1], share)
			var out: Vector2 = (corners[i + 1] - corners[i]).orthogonal().normalized() * 3.0
			check(_touched(Vector3(spot.x - out.x, 0.05, spot.y - out.y), Vector3(spot.x + out.x, 0.05, spot.y + out.y)), "no hole in piece %d" % i)
	await _close()


func test_a_doll_only_turns_when_nobody_looks() -> void:
	await _open()
	var eye: Camera3D = _lab.get_node("CameraRig/Camera3D")
	var ahead: Vector3 = eye.global_position - eye.global_basis.z * 10.0
	check(not CircusKingdom.is_unseen(eye, ahead - Vector3.UP), "what is in front is seen")
	check(CircusKingdom.is_unseen(eye, eye.global_position + eye.global_basis.z * 10.0), "what is behind is not")
	var doll: Node3D = _lab.land._dolls[0]
	doll.global_position = ahead
	doll.rotation.y = 1.0
	var before: float = _head_turn(doll)
	await wait_ticks(5)
	check_near(_head_turn(doll), before, 0.001, "it stays still in front of the lens")
	doll.global_position = eye.global_position + eye.global_basis.z * 10.0 + eye.global_basis.x * 4.0
	await wait_ticks(5)
	var way: Vector3 = _lab.player.global_position - doll.global_position
	check_near(angle_difference(doll.rotation.y + _head_turn(doll), atan2(way.x, way.z)), 0.0, 0.05, "behind the lens its head looks at the hero")
	check_near(doll.rotation.y, 1.0, 0.001, "and its body does not move")
	await _close()


func _head_turn(doll: Node3D) -> float:
	var turn: Variant = (doll.get_meta(&"head") as MeshInstance3D).get_instance_shader_parameter(&"head_turn")
	return 0.0 if turn == null else turn


func test_the_king_is_gone_when_somebody_comes_near() -> void:
	await _open()
	var land: CircusKingdom = _lab.land
	check(land._king.visible and land._king_spot == 0, "he waits behind the gate")
	_lab.player.respawn(Vector3(0.0, 0.05, 2.0))
	await wait_ticks(4)
	check(not land._king.visible, "he is gone")
	await wait_ticks(int(CircusKingdom.KING_REST * 60.0) + 10)
	check(land._king.visible and land._king_spot == 1, "and is at the next place")
	await _close()


func test_the_lamps_behind_the_hero_die() -> void:
	await _open()
	_lab.player.respawn(Vector3(CircusKingdom.lane_x(-24.0), 0.05, -24.0))
	await wait_ticks(4)
	var lamps: Array[Dictionary] = _lab.land._way_lamps
	check(lamps.size() == CircusKingdom.POSTS.size(), "every post has its lamp")
	check(not lamps[0].burns and (lamps[0].light as OmniLight3D).light_energy == 0.0, "the first is dead")
	check(lamps[3].burns, "the ones ahead burn")
	await _close()


func test_the_guests_surround_him_in_the_blackout_and_f4_starts_again() -> void:
	await _open()
	var land: CircusKingdom = _lab.land
	var ambient: float = land.world.ambient_light_energy
	_lab.player.respawn(Vector3(3.6, 0.05, -44.0))
	await wait_ticks(150)
	check(land.world.ambient_light_energy < ambient * 0.1, "it is dark")
	await wait_ticks(150)
	check_near(land.world.ambient_light_energy, ambient, 0.001, "the light comes back")
	check(land._circle.size() == 7, "seven guests")
	for guest: Node3D in land._circle:
		check(guest.global_position.distance_to(_lab.player.global_position) < 5.0, "a guest is near")
	_lab._make_land()
	await wait_ticks(4)
	check(_lab.land._dark_time < 0.0 or _lab.land._dark_time < 0.2, "a new circus has not gone dark yet")
	check(_lab.land._circle[0].global_position.distance_to(_lab.player.global_position) > 6.0, "and its guests are on their benches")
	await _close()


func _enter() -> void:
	await _open()
	_lab.player.respawn(CircusKingdom.DOOR)
	await wait_ticks(80)
	check(_lab.is_inside() and not _lab.land.visible, "the door leads into the great tent")
	_lab.player.has_controls = false


func test_the_great_tent_is_open_to_the_throne_and_shut_to_the_benches() -> void:
	await _enter()
	var far: Vector3 = CircusLab.FAR
	check(not _touched(far + CircusTent.START, far + Vector3(0.0, 0.05, -13.5)), "the way to the stage is free")
	for turn: float in [-60.0, -20.0, 20.0, 50.0, 130.0, 170.0, 210.0, 245.0]:
		var out: Vector3 = Vector3(cos(deg_to_rad(turn)), 0.0, -sin(deg_to_rad(turn)))
		check(_touched(far + out * 8.0, far + out * 24.0), "nobody climbs to the guests at %d" % int(turn))
	check(_lab.tent.guests.instance_count > 200, "the tent is full")
	_lab.player.respawn(far + Vector3(0.0, 0.05, CircusTent.DOOR + 0.4))
	await wait_ticks(80)
	check(not _lab.is_inside() and _lab.land.visible, "and the same door leads out")
	check(_lab.player.global_position.distance_to(CircusKingdom.OUTSIDE) < 1.0, "in front of the tent")
	await _close()


func test_the_show_of_the_king() -> void:
	await _enter()
	var tent: CircusTent = _lab.tent
	await wait_ticks(60)
	check(tent.show_time < 0.0 and not tent.is_lit() and not tent.king_stands(), "nothing happens at the door")
	_lab.player.respawn(CircusLab.FAR + Vector3(0.0, 0.05, 4.0))
	await wait_ticks(int(CircusTent.LIT * 60.0) + 20)
	check(tent.is_lit() and not tent.king_stands(), "the lamps are lit")
	await wait_ticks(int((CircusTent.KING - CircusTent.LIT) * 60.0) + 60)
	check(tent.king_stands() and tent._king.position.z < -18.0, "the king is on the stage")
	_lab.player.respawn(CircusLab.FAR + Vector3(0.0, 0.05, -13.5))
	await wait_ticks(20)
	check(not tent.king_stands(), "he is gone")
	await wait_ticks(int(CircusTent.GONE * 60.0) + 20)
	check(tent.king_stands() and tent._king.position.z > 18.0, "he is behind, at the door")
	_lab.player.respawn(CircusLab.FAR + Vector3(0.0, 0.05, 14.0))
	await wait_ticks(10)
	check(not tent.king_stands(), "and gone again")
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_F4
	key.pressed = true
	_lab._unhandled_key_input(key)
	check(_lab.is_inside() and _lab.tent.show_time < 0.0, "F4 starts the show again")
	await _close()


func test_the_hero_walks_in_and_up_to_the_throne() -> void:
	await _open()
	_lab.player.respawn(CircusKingdom.OUTSIDE)
	_lab.rig.look_to(Vector3.FORWARD, CircusLab.VIEW)
	_lab.player.has_controls = true
	Input.action_press(&"move_forward")
	await wait_ticks(150)
	check(_lab.is_inside(), "he walks through the door")
	_lab.player.respawn(CircusLab.FAR + Vector3(0.0, 0.05, -12.5))
	_lab.rig.look_to(Vector3.FORWARD, CircusLab.VIEW)
	await wait_ticks(150)
	Input.action_release(&"move_forward")
	var here: Vector3 = _lab.player.global_position - CircusLab.FAR
	check(here.y > 1.0 and here.z < -18.0, "he climbs the stage, and is at %s" % here)
	await _close()
