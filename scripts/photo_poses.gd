class_name PhotoPoses
extends RefCounted
## The poses of each class for the photos: the strongest moment of a blow or of an ability, held. tools/pose_sheet.gd shows all of them.

## hero: [clip, share of it].
const OF: Dictionary[StringName, Array] = {
	&"warrior": [[&"shoulder", 0.5], [&"skill_2", 0.22], [&"attack_3", 0.82], [&"skill_3", 0.46]],
	&"fighter": [[&"skill_4", 0.46], [&"attack_4", 0.4], [&"idle", 0.5], [&"skill_2", 0.46]],
	&"ninja": [[&"skill_3_back", 0.34], [&"attack_1", 0.1], [&"skill_4", 0.22], [&"attack_2", 0.22]],
	&"reaper": [[&"attack_3", 0.94], [&"shoulder", 0.5], [&"attack_1_shoulder", 0.1], [&"skill_3", 0.58]],
	&"necromancer": [[&"skill_4", 0.34], [&"attack_4", 0.46], [&"skill_2", 0.34], [&"attack_1", 0.22]],
	&"algoz": [[&"skill_4", 0.82], [&"skill_2", 0.34], [&"attack_2", 0.46], [&"attack_3", 0.4]],
	&"bellringer": [[&"skill_3", 0.34], [&"attack_2", 0.58], [&"attack_1", 0.1], [&"skill_2", 0.34]],
	&"crow_mage": [[&"skill_4", 0.58], [&"spin", 0.46], [&"skill_2", 0.22], [&"skill_3", 0.1]],
}


## number goes round: any whole number is a pose.
static func strike(visual: CharacterVisual, hero: StringName, number: int) -> void:
	var poses: Array = OF.get(hero, [[&"idle", 0.0]])
	var pose: Array = poses[posmod(number, poses.size())]
	visual.hold_pose(pose[0], pose[1])
