extends Node
## How long the hilt of each weapon of the warrior is: its radius at each centimetre behind the right hand.
## Usage: godot --headless --path . --fixed-fps 60 -s res://tools/play.gd -- hilt_look


func _ready() -> void:
	await get_tree().process_frame
	var player: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	add_child(player)
	await get_tree().physics_frame
	var hero: HeroClass = Session.find_class("warrior")
	Session.choose(hero)
	player.become(hero)
	for skin: GearSkin in GearSkin.of(hero, ItemData.Slot.WEAPON):
		Session.wear_skin(ItemData.Slot.WEAPON, skin)
		player.show_sheet(Session.sheet())
		player.visual.sheathe(false)
		await get_tree().physics_frame
		await get_tree().process_frame
		var skeleton: Skeleton3D = player.visual.skeleton()
		var grip: Transform3D = (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("grip_r"))).orthonormalized().affine_inverse()
		var rings: Dictionary[int, float] = {}
		for held: Variant in player.visual.get("_held"):
			for node: Node in [held.node] + held.node.find_children("*", "MeshInstance3D", true, false):
				if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
					for at: Vector3 in (node as MeshInstance3D).mesh.get_faces():
						at = grip * (node as MeshInstance3D).global_transform * at
						if at.z > -0.16:
							var ring: int = roundi(at.z * 50.0)
							rings[ring] = maxf(rings.get(ring, 0.0), Vector2(at.x, at.y).length())
		var keys: Array = rings.keys()
		keys.sort()
		print("HILT %s %s" % [skin.id, " ".join(keys.map(func(ring: int) -> String: return "%d:%.1f" % [ring * 2, rings[ring] * 100.0]))])
	get_tree().quit()
