extends TestCase
## The left hand of the warrior stays on the hilt from one blow to the next.

var _far: float = 0.0
var _reach: float = 0.0
var _watch: Skeleton3D


func _look() -> void:
	var hand: Transform3D = _watch.get_bone_global_pose(_watch.find_bone("hand_l")).orthonormalized()
	var grip: Transform3D = _watch.get_bone_global_pose(_watch.find_bone("grip_r")).orthonormalized()
	_far = maxf(_far, HiltHand.to_hilt(grip, hand * HiltHand.PALM, _reach).length())


func test_the_left_hand_stays_on_the_hilt_between_blows() -> void:
	var player: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	tree.root.add_child(player)
	await wait_ticks(2)
	Session.reset()
	player.become(Session.find_class("warrior"))
	player.show_sheet(Session.sheet())
	player.set_physics_process(false)
	var visual: CharacterVisual = player.visual
	visual.sheathe(false)
	_watch = visual.skeleton()
	_watch.skeleton_updated.connect(_look)
	var hilt: HiltHand = visual._hilt
	check(hilt != null, "the warrior has no hilt hand")
	_reach = hilt.reach
	check(_reach < 0.12, "the first sword has a short hilt")
	var open: float = 0.0
	for with_it: bool in [false, true]:
		hilt.active = with_it
		var worst: float = 0.0
		for pair: Array in [[&"attack_1", &"attack_2"], [&"attack_2", &"attack_3"], [&"attack_3", &"idle"], [&"idle", &"attack_1"], [&"attack_1", &"skill_2"], [&"skill_4", &"idle"]]:
			visual.play(pair[0], 36, 0.0)
			await wait_ticks(26)
			_far = 0.0
			visual.play(pair[1], 36 if pair[1] != &"idle" else 0, 0.1)
			await wait_ticks(20)
			worst = maxf(worst, _far)
			print("    %s > %s: %.3f %s" % [pair[0], pair[1], _far, "held" if with_it else "free"])
		if not with_it:
			open = worst
		else:
			# the arm may be a little short for a moment, when the sword goes far
			check(worst < 0.05, "the hand is %.3f m from the hilt" % worst)
			check(worst < open, "it does nothing: %.3f before" % open)
	player.queue_free()
	await tree.process_frame
