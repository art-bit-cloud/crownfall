class_name TitlePose
extends RefCounted
## How each class waits on the mountain: the calm clip of its own, and where it rests its weapon (TitleStance).

## hero: [way, place of the hand, lowest, highest, where the weapon leans to]. Who is not here keeps the arms of the clip.
const RESTS: Dictionary[StringName, Array] = {
	&"warrior": [TitleStance.Way.BLADE, Vector3(0.50, 1.0, -0.12), 0.84, 0.98, Vector3(0.85, 0.0, -0.5)],
	&"reaper": [TitleStance.Way.STAFF, Vector3(0.50, 1.0, -0.26), 0.95, 1.30, Vector3(0.3, 0.0, 0.1)],
	&"necromancer": [TitleStance.Way.STAFF, Vector3(0.42, 1.0, -0.25), 0.95, 1.30, Vector3(0.3, 0.0, 0.1)],
	&"bellringer": [TitleStance.Way.STAFF, Vector3(0.46, 1.0, -0.28), 0.95, 1.30, Vector3(0.3, 0.0, 0.1)],
	&"crow_mage": [TitleStance.Way.STAFF, Vector3(0.52, 1.0, -0.28), 0.95, 1.30, Vector3(0.3, 0.0, 0.1)],
}


static func take(visual: CharacterVisual, hero: StringName) -> void:
	visual.play(&"relax" if visual.has_clip(&"relax") else &"idle")
	var skeleton: Skeleton3D = visual.skeleton()
	if skeleton == null:
		return
	var before: Node = skeleton.get_node_or_null(^"TitleStance")
	if before != null:
		skeleton.remove_child(before)
		before.queue_free()
	if not RESTS.has(hero):
		return
	var rest: Array = RESTS[hero]
	var stance: TitleStance = TitleStance.new()
	stance.name = "TitleStance"
	stance.visual = visual
	stance.way = rest[0]
	stance.hand_at = rest[1]
	stance.lowest = rest[2]
	stance.highest = rest[3]
	stance.lean = rest[4]
	skeleton.add_child(stance)
