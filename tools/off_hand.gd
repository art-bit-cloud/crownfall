extends Node
## Where the left hand of the warrior is from the hilt, in every clip: metres from the line of the hilt, and along it from the right hand.
## And the point of the hand that is on the hilt, for scenes/components/hilt_hand.gd.
## Usage: godot --headless --path . --fixed-fps 60 -s res://tools/play.gd -- off_hand


func _ready() -> void:
	var hero: HeroClass = Session.find_class("warrior")
	var visual: CharacterVisual = CharacterVisual.new()
	var body: Node = hero.model.instantiate()
	body.name = "Model"
	visual.add_child(body)
	add_child(visual)
	await get_tree().process_frame
	var skeleton: Skeleton3D = visual.skeleton()
	var animation: AnimationPlayer = visual.get("_animation")
	var right: int = skeleton.find_bone("grip_r")
	var left: int = skeleton.find_bone("hand_l")
	var sum: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var total: Vector3 = Vector3.ZERO
	var holds: Array[Transform3D] = []
	for clip: StringName in animation.get_animation_list():
		animation.play(clip)
		var words: PackedStringArray = PackedStringArray()
		var tick: int = 0
		var length: float = animation.get_animation(clip).length
		while tick / 60.0 <= length:
			animation.seek(tick / 60.0, true)
			var at: Vector3 = skeleton.get_bone_global_pose(right).orthonormalized().affine_inverse() * skeleton.get_bone_global_pose(left).origin
			var hand: Transform3D = skeleton.get_bone_global_pose(right).orthonormalized().affine_inverse() * skeleton.get_bone_global_pose(left).orthonormalized()
			if Vector2(at.x, at.y).length() < 0.08 and at.z > -0.02 and at.z < 0.27:
				holds.append(hand)
				for axis: int in 2:
					var row: Vector3 = Vector3(hand.basis.x[axis], hand.basis.y[axis], hand.basis.z[axis])
					for k: int in 3:
						sum[k] += row * row[k]
					total -= row * hand.origin[axis]
			words.append("%d(%.0f %.0f %.0f)" % [tick, at.x * 100, at.y * 100, at.z * 100])
			tick += 6
		print("HAND %s %s" % [clip, " ".join(words)])
	var palm: Vector3 = Basis(sum[0], sum[1], sum[2]).inverse() * total
	var far: float = 0.0
	var most: float = 0.0
	var low: float = 9.0
	var high: float = -9.0
	for hand: Transform3D in holds:
		var at: Vector3 = hand * palm
		far += Vector2(at.x, at.y).length() / holds.size()
		most = maxf(most, Vector2(at.x, at.y).length())
		low = minf(low, at.z)
		high = maxf(high, at.z)
	print("PALM %s: %.3f from the hilt, %.3f at most, along %.2f..%.2f, %d poses" % [palm, far, most, low, high, holds.size()])
	get_tree().quit()
