extends SceneTree
## Writes where every bone of the hero is, tick by tick, as the game plays the clips. Blender reads the same file with another left arm,
## so the measures of art/check_fit.py start from here.
## Usage: godot --headless --path . -s res://tools/dump_poses.gd -- res://assets/models/hero.glb out.json


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var words: PackedStringArray = OS.get_cmdline_user_args()
	var model: Node = (load(words[0]) as PackedScene).instantiate()
	root.add_child(model)
	await process_frame
	var player: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var bones: Array[String] = []
	for bone: int in skeleton.get_bone_count():
		bones.append(skeleton.get_bone_name(bone))
	var clips: Dictionary = {}
	for clip: String in player.get_animation_list():
		var frames: Array = []
		player.play(clip)
		player.pause()
		for tick: int in int(round(player.get_animation(clip).length * 60.0)) + 1:
			player.seek(minf(tick / 60.0, player.get_animation(clip).length), true)
			skeleton.force_update_all_bone_transforms()
			var row: Array = []
			for bone: int in skeleton.get_bone_count():
				var move: Transform3D = skeleton.get_bone_global_pose(bone) * skeleton.get_bone_global_rest(bone).affine_inverse()
				for axis: Vector3 in [move.basis.x, move.basis.y, move.basis.z, move.origin]:
					for value: float in [axis.x, axis.y, axis.z]:
						row.append(snappedf(value, 0.00001))
			frames.append(row)
		clips[clip] = frames
	var file: FileAccess = FileAccess.open(words[1], FileAccess.WRITE)
	file.store_string(JSON.stringify({"bones": bones, "clips": clips}))
	file.close()
	print("POSES ", clips.size())
	quit()
