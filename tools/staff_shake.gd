extends SceneTree
## Measures how much the staff shakes in the hand of the Necromante, clip by clip: the turn of the staff that changes its way from one
## frame to the next one. A movement that is smooth gives almost nothing.
## godot_console --headless --path . -s res://tools/staff_shake.gd -- [clip ...]

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var visual: Node3D = (load("res://assets/models/necromancer.glb") as PackedScene).instantiate()
	root.add_child(visual)
	var player: AnimationPlayer = visual.find_children("*", "AnimationPlayer", true, false)[0]
	var bones: Skeleton3D = visual.find_children("*", "Skeleton3D", true, false)[0]
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var grip: int = bones.find_bone("grip_r")
	var hand: int = bones.find_bone("hand_r")
	var names: PackedStringArray = OS.get_cmdline_user_args()
	if names.is_empty():
		names = player.get_animation_list()
	for clip: String in names:
		var way: PackedVector3Array = []
		var place: PackedVector3Array = []
		var held: PackedVector3Array = []
		var animation: Animation = player.get_animation(clip)
		player.play(clip)
		for i: int in int(animation.length * 60.0) + 1:
			player.seek(minf(i / 60.0, animation.length), true)
			bones.force_update_all_bone_transforms()
			var pose: Transform3D = bones.get_bone_global_pose(grip)
			var ahead: Vector3 = bones.get_bone_global_rest(grip).basis.inverse() * Vector3.FORWARD
			way.append((pose.basis * ahead).normalized())
			place.append(pose.origin)
			held.append((bones.get_bone_global_pose(hand).basis.inverse() * pose.basis * ahead).normalized())
		var worst: float = 0.0
		var worst_at: int = 0
		var sum: float = 0.0
		var flips: int = 0
		var moved: float = 0.0
		var before: Vector3 = Vector3.ZERO
		for i: int in range(1, way.size() - 1):
			var jolt: Vector3 = way[i + 1] - 2.0 * way[i] + way[i - 1]
			var size: float = rad_to_deg(jolt.length())
			sum += size
			moved = maxf(moved, (place[i + 1] - 2.0 * place[i] + place[i - 1]).length() * 1000.0)
			if size > worst:
				worst = size
				worst_at = i
			if jolt.dot(before) < 0.0 and size > 0.08:
				flips += 1
			before = jolt
		var turn: float = 0.0
		for i: int in range(1, held.size()):
			turn = maxf(turn, rad_to_deg(held[i].angle_to(held[i - 1])))
		print("S %-14s %3d q  tranco medio %.3f pior %.2f no q%d  vaivens %d  punho %.1f mm  no pulso %.2f  emenda %.2f" % [clip, way.size(), sum / maxi(way.size() - 2, 1), worst, worst_at, flips, moved, turn, rad_to_deg(way[0].angle_to(way[-1]))])
	quit()
