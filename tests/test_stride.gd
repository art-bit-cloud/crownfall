extends TestCase
## Walking and running of the Guerreiro as one movement.

const BONES: Array[StringName] = [&"leg_l", &"shin_l", &"leg_r", &"shin_r"]

var _arena: Arena
var _hero: Player
var _legs: Array[Quaternion] = []
## The most that a bone of the legs turned from one picture to the next, in degrees.
var _most: float = 0.0


func _open() -> void:
	Session.reset()
	HitStop.clear()
	Settings.using_controller = false
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	_hero = _arena.player
	_hero.view_yaw = 0.0
	_hero.visual.skeleton().skeleton_updated.connect(_note)
	await wait_ticks(10)


func _close() -> void:
	for key: StringName in [&"move_right", &"move_forward", &"move_back", &"walk", &"attack", &"dodge"]:
		Input.action_release(key)
	HitStop.clear()
	_arena.queue_free()
	await tree.process_frame
	Session.reset()


func _note() -> void:
	var bones: Skeleton3D = _hero.visual.skeleton()
	var now: Array[Quaternion] = []
	for bone: StringName in BONES:
		now.append(bones.get_bone_pose_rotation(bones.find_bone(bone)).normalized())
	for i: int in _legs.size():
		_most = maxf(_most, rad_to_deg(now[i].angle_to(_legs[i])))
	_legs = now


func _blend() -> StrideBlend:
	var found: Array[Node] = _hero.visual.skeleton().find_children("*", "StrideBlend", false, false)
	return found[0] as StrideBlend if not found.is_empty() else null


func test_only_the_pilot_has_it() -> void:
	for hero: HeroClass in Session.CLASSES:
		check(hero.blends_steps == (hero.id in [&"warrior", &"fighter", &"ninja", &"reaper", &"necromancer", &"algoz", &"bellringer", &"crow_mage"]), "%s" % hero.id)


func test_between_walking_and_running_there_is_a_mix() -> void:
	await _open()
	check(_blend().get_index() == 0, "it comes before everything that works over the pose")
	Input.action_press(&"move_forward", 0.7)
	await wait_ticks(60)
	var runs: float = _blend().share_of(&"run")
	check(runs > 0.15 and runs < 0.85, "half way of the stick, %.2f of running" % runs)
	Input.action_press(&"move_forward", 1.0)
	await wait_ticks(40)
	check(_blend().share_of(&"run") == 1.0 and _hero.visual.current_clip() == "run", "at full speed only the approved run")
	Input.action_press(&"walk")
	await wait_ticks(40)
	check(_blend().share_of(&"walk") == 1.0 and _hero.visual.current_clip() == "walk", "with the walk key only the approved walk")
	await _close()


func test_no_leg_jumps_when_the_speed_changes() -> void:
	await _open()
	Input.action_press(&"move_forward")
	await wait_ticks(60)
	_most = 0.0
	await wait_ticks(60)
	var running: float = _most
	_most = 0.0
	for i: int in 8:
		if i % 2 == 0:
			Input.action_press(&"walk")
		else:
			Input.action_release(&"walk")
		await wait_ticks(17)
	check(_most < running * 1.35, "walk and run in turns: %.1f degrees in a tick, running %.1f" % [_most, running])
	_most = 0.0
	Input.action_release(&"move_forward")
	Input.action_press(&"move_right")
	await wait_ticks(40)
	check(_most < running * 1.35, "turn of 90 degrees: %.1f degrees in a tick, running %.1f" % [_most, running])
	await _close()


func test_commands_do_not_wait_for_the_steps() -> void:
	for command: Array in [[&"attack", Player.State.ATTACK], [&"dodge", Player.State.DODGE]]:
		await _open()
		Input.action_press(&"move_forward", 0.7)
		await wait_ticks(40)
		Input.action_press(command[0])
		await wait_ticks(2)
		check(_hero.state == command[1] and not _blend().is_on, "%s begins at once" % command[0])
		await _close()
