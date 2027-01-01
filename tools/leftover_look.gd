extends Node
## What is left of the effects beside the hero some seconds after he arrives in the open world: nothing should be. It writes what it finds.
## Usage: tools/small.sh -s res://tools/play.gd -- leftover_look --mundo --film [tag=name]     Picture: build/captures/leftover_<name>_<side>.jpg


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	get_tree().create_timer(70.0).timeout.connect(get_tree().quit)
	Session.store.folder = "user://look_saves"
	var tag: String = "now"
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("tag="):
			tag = word.trim_prefix("tag=")
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(main)
	await get_tree().process_frame
	while main._curtain.visible or main._is_moving or not main.is_playing:
		await get_tree().process_frame
	await get_tree().create_timer(4.0).timeout
	var effects: Effects = main.arena.effects
	for card: FxCards.Card in effects._cards._live:
		print("LEFT ", (card.material.get_shader_parameter(&"sheet") as Texture2D).resource_path.get_file(), " repeats ", card.repeats, " at ", main.player.to_local(card.mesh.global_position))
	print("LEFT cards ", effects._cards.count(), "  others ", effects._vfx.get_children().filter(func(one: Node) -> bool: return one is MeshInstance3D).size(),
			"  class ", main.player.hero.id, "  rehearsed ", Rehearsal._done.keys(), "  quality ", Settings.effects_quality)
	var sides: Array[Vector3] = [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT]
	for i: int in sides.size():
		main.camera_rig.look_to_open(sides[i], Main.FIELD_PITCH)
		await get_tree().create_timer(0.8).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("res://build/captures/leftover_%s_%d.jpg" % [tag, i], 0.9)
	get_tree().quit()
