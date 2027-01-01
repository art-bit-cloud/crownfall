extends TestCase
## The feet of the Guerreiro on a floor that is not flat.

const SIDES: Array[String] = ["l", "r"]

var _arena: Arena
## Height of each sole over the ground under it, in the pose that is drawn.
var _over: Array[float] = [0.0, 0.0]


func _open(turn: Basis = Basis.IDENTITY) -> void:
	Session.reset()
	HitStop.clear()
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	if turn != Basis.IDENTITY:
		var floor_body: StaticBody3D = StaticBody3D.new()
		var shape: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(30.0, 1.0, 30.0)
		shape.shape = box
		floor_body.add_child(shape)
		_arena.add_child(floor_body)
		floor_body.global_transform = Transform3D(turn, Vector3(0.0, 40.0, 0.0))
		_arena.player.global_position = Vector3(0.0, 41.2, 0.0)
		_arena.player.reset_physics_interpolation()
	var bones: Skeleton3D = _arena.player.visual.skeleton()
	bones.skeleton_updated.connect(_measure.bind(bones))
	await wait_ticks(90)


func _measure(bones: Skeleton3D) -> void:
	for i: int in 2:
		var bone: int = bones.find_bone("foot_" + SIDES[i])
		var at: Vector3 = bones.global_transform * bones.get_bone_global_pose(bone).origin
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at - Vector3.UP * 1.2, 1)
		var found: Dictionary = bones.get_world_3d().direct_space_state.intersect_ray(ray)
		_over[i] = at.y - (found.position as Vector3).y - bones.get_bone_global_rest(bone).origin.y if not found.is_empty() else INF


func _close() -> void:
	HitStop.clear()
	_arena.queue_free()
	await tree.process_frame
	Session.reset()


func test_both_feet_touch_a_slope() -> void:
	await _open(Basis(Vector3.BACK, deg_to_rad(20.0)))
	check(_arena.player.is_on_floor(), "he stands on the slope")
	check(absf(_over[0]) < 0.05 and absf(_over[1]) < 0.05, "both soles on it (%.3f and %.3f)" % [_over[0], _over[1]])
	_arena.player.visual.plant_feet(false)
	await wait_ticks(30)
	check(absf(_over[0] - _over[1]) > 0.06, "without it, one foot is in the air or in the ground (%.3f and %.3f)" % [_over[0], _over[1]])
	await _close()


func test_the_flat_floor_changes_nothing() -> void:
	await _open()
	var bones: Skeleton3D = _arena.player.visual.skeleton()
	var gaps: PackedFloat32Array = (bones.find_children("*", "FootPlant", false, false)[0] as FootPlant).gaps()
	check(absf(gaps[0]) < 0.02 and absf(gaps[1]) < 0.02, "nothing to look for (%.3f and %.3f)" % [gaps[0], gaps[1]])
	await _close()


func test_only_who_was_approved_has_it() -> void:
	for hero: HeroClass in Session.CLASSES:
		check(hero.plants_feet == (hero.id in [&"warrior", &"fighter", &"ninja", &"reaper", &"necromancer", &"algoz", &"bellringer", &"crow_mage"]), "%s" % hero.id)


## A target that stands still, ahead.
func _target() -> Enemy:
	var enemy: Enemy = Arena.THIEF.instantiate()
	enemy.data = enemy.data.duplicate()
	enemy.data.temper = null
	enemy.setup(_arena.player, _arena.director, _arena.effects, 1.0, 0.0)
	enemy.position = Vector3(0.0, 0.05, -6.0)
	_arena.get_node("Enemies").add_child(enemy)
	enemy.health.setup(100000)
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	return enemy


func test_the_eyes_stay_on_the_locked_enemy() -> void:
	await _open()
	var hero: Player = _arena.player
	var enemy: Enemy = _target()
	hero.set_armed(true)
	hero._lock(enemy)
	for way: Array in [["move_right", "run_r", 5.1], ["move_left", "run_l", 5.1], ["move_back", "run_b", 4.2], ["move_forward", "run", 6.0]]:
		hero.respawn(Vector3(0.0, 0.05, 0.0))
		hero.set_armed(true)
		hero._lock(enemy)
		hero.view_yaw = 0.0
		Input.action_press(way[0])
		await wait_ticks(26)
		var to: Vector3 = (enemy.global_position - hero.global_position).normalized()
		check(hero.get_facing().dot(to) > 0.94, "%s: he looks at the enemy (%.2f)" % [way[0], hero.get_facing().dot(to)])
		check(hero.visual.current_clip() == way[1], "%s: the steps are %s" % [way[0], hero.visual.current_clip()])
		var pace: float = Vector2(hero.velocity.x, hero.velocity.z).length()
		check(absf(pace - way[2]) < 0.45, "%s: %.1f m/s" % [way[0], pace])
		Input.action_release(way[0])
		await wait_ticks(4)
	await _close()


func test_without_a_target_he_runs_as_always() -> void:
	await _open()
	var hero: Player = _arena.player
	hero.set_armed(true)
	hero.view_yaw = 0.0
	Input.action_press(&"move_right")
	await wait_ticks(40)
	check(hero.visual.current_clip() == "run" and hero.get_facing().x > 0.95, "he turns to where he goes")
	Input.action_release(&"move_right")
	await _close()


func test_the_body_feels_from_where_the_blow_came() -> void:
	await _open()
	var hero: Player = _arena.player
	for way: Array in [[1.0, "hurt_front"], [-1.0, "hurt_back"]]:
		hero.respawn(Vector3(0.0, 0.05, 0.0))
		hero.hurtbox.invulnerable = false
		hero._on_hit_taken(Hit.new(1, -hero.get_facing() * way[0], 5.0, true))
		await wait_ticks(4)
		check(hero.visual.current_clip() == way[1], "heavy blow: %s" % hero.visual.current_clip())
		await wait_ticks(Player.KNOCKDOWN_TICKS + 12)
		check(hero.state == Player.State.MOVE, "he gets back to the fight")
	hero.respawn(Vector3(0.0, 0.05, 0.0))
	hero._on_hit_taken(Hit.new(1, -hero.get_facing(), 2.0))
	await wait_ticks(3)
	check(hero.state == Player.State.MOVE, "a light blow does not stop him")
	hero._on_hit_taken(Hit.new(1, -hero.get_facing(), 2.0))
	hero._on_died()
	await wait_ticks(4)
	check(hero.visual.current_clip() == "death_back", "struck from ahead he falls on the back: %s" % hero.visual.current_clip())
	await _close()


func test_a_blow_takes_the_same_time() -> void:
	await _open()
	var visual: CharacterVisual = _arena.player.visual
	var shares: Array[float] = []
	for on: bool in [false, true]:
		visual.carries_blows = on
		visual.play(&"attack_1", 27, 0.0, 1.0, 0.419, 10)
		await wait_ticks(25)
		shares.append(visual.clip_share())
	check(absf(shares[0] - shares[1]) < 0.05, "after 25 of 27 ticks: %.2f and %.2f" % [shares[0], shares[1]])
	await _close()


func test_running_on_a_slope_no_foot_goes_into_it() -> void:
	await _open()
	_arena.add_child(Hill.new(25.0))
	var hero: Player = _arena.player
	hero.view_yaw = 0.0
	for way: StringName in [&"move_forward", &"move_back"]:
		hero.respawn(Hill.TOP + Vector3(0.0, 0.1, 0.0))
		Input.action_press(way)
		await wait_ticks(50)
		var deep: float = 0.0
		for i: int in 80:
			if i == 40:
				Input.action_release(way)
			await wait_ticks(1)
			deep = minf(deep, minf(_over[0], _over[1]))
		check(deep > -0.03, "%s, running and stopping: %.3f m" % [way, deep])
	await _close()
