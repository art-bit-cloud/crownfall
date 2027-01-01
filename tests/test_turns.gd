extends TestCase
## The turns of the Guerreiro: the foot on the ground stays there, and nothing waits for it.

const KEYS: Array[StringName] = [&"move_right", &"move_left", &"move_forward", &"move_back", &"attack", &"dodge"]

## Who has the new steps, and who is tested here.
const HAVE: Array[StringName] = [&"warrior", &"fighter", &"ninja", &"reaper", &"necromancer", &"algoz", &"bellringer", &"crow_mage"]

var who: StringName = &"warrior"
var _arena: Arena
var _hero: Player
var _slid: float = 0.0
var _was_on: bool = true
var _last: PackedVector3Array = []


func _open(on: bool = true) -> void:
	Session.reset()
	HitStop.clear()
	Settings.using_controller = false
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	_hero = _arena.player
	if who != &"warrior":
		_hero.become(load("res://data/classes/%s.tres" % who) as HeroClass)
	_hero.view_yaw = 0.0
	_arena.add_child(LongFloor.new())
	_hero.respawn(LongFloor.TOP + Vector3(0.0, 0.05, 0.0))
	_hero.set_armed(true)
	_hero.visual.rotation.y = 0.0
	_was_on = _hero.hero.turns_on_foot
	_hero.hero.turns_on_foot = on
	_hero.visual.turn_on_foot(on)
	_last = []
	_hero.visual.skeleton().skeleton_updated.connect(_note)
	await wait_ticks(10)


func _close() -> void:
	for key: StringName in KEYS:
		Input.action_release(key)
	_hero.hero.turns_on_foot = _was_on
	HitStop.clear()
	_arena.queue_free()
	await tree.process_frame
	Session.reset()


## How far the feet that are on the ground went.
func _note() -> void:
	var bones: Skeleton3D = _hero.visual.skeleton()
	var now: PackedVector3Array = []
	for foot: StringName in [&"foot_l", &"foot_r"]:
		var bone: int = bones.find_bone(foot)
		var at: Vector3 = bones.global_transform * bones.get_bone_global_pose(bone).origin
		at.y = bones.get_bone_global_pose(bone).origin.y - bones.get_bone_global_rest(bone).origin.y
		now.append(at)
	for i: int in _last.size():
		if now[i].y < 0.035 and _last[i].y < 0.035:
			_slid += Vector2(now[i].x - _last[i].x, now[i].z - _last[i].z).length()
	_last = now


func _turns() -> TurnSteps:
	var found: Array[Node] = _hero.visual.skeleton().find_children("*", "TurnSteps", false, false)
	return found[0] as TurnSteps if not found.is_empty() else null


func test_only_the_pilot_has_it() -> void:
	for hero: HeroClass in Session.CLASSES:
		check(hero.turns_on_foot == (hero.id in HAVE), "%s" % hero.id)


func test_straight_ahead_nothing_is_changed() -> void:
	await _open()
	Input.action_press(&"move_forward")
	await wait_ticks(60)
	check(_turns().share() == 0.0, "running straight, the approved run: %.3f" % _turns().share())
	check(_turns().get_index() == 1, "after the mix of the steps and before the bridge")
	Input.action_release(&"move_forward")
	Input.action_press(&"move_right")
	await wait_ticks(8)
	check(_turns().share() > 0.4, "in the turn it works, %.2f" % _turns().share())
	await wait_ticks(60)
	check(_turns().share() == 0.0, "and then it goes away: %.3f, %s, at %s" % [_turns().share(), _hero.velocity, _hero.global_position])
	await _close()


func test_the_feet_slide_less_in_a_turn() -> void:
	var ways: PackedFloat32Array = []
	for on: bool in [false, true]:
		var all: float = 0.0
		for wait: int in [40, 47, 54]:
			await _open(on)
			Input.action_press(&"move_forward")
			await wait_ticks(wait)
			_slid = 0.0
			Input.action_release(&"move_forward")
			Input.action_press(&"move_back")
			await wait_ticks(40)
			all += _slid
			await _close()
		ways.append(all / 3.0)
	check(ways[1] < ways[0] * 0.8, "turning back: %.2f m, and %.2f m before" % [ways[1], ways[0]])


func test_he_goes_back_at_once_and_blows_do_not_wait() -> void:
	await _open()
	Input.action_press(&"move_back")
	await wait_ticks(6)
	check(_hero.velocity.z > 0.5, "standing with the back to the way, he already goes: %.2f m/s" % _hero.velocity.z)
	await _close()
	for command: Array in [[&"attack", Player.State.ATTACK], [&"dodge", Player.State.DODGE]]:
		await _open()
		Input.action_press(&"move_forward")
		await wait_ticks(40)
		Input.action_release(&"move_forward")
		Input.action_press(&"move_right")
		await wait_ticks(6)
		Input.action_press(command[0])
		await wait_ticks(2)
		check(_hero.state == command[1] and not _turns().is_on, "%s in the middle of a turn begins at once" % command[0])
		await _close()
