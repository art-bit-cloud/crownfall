extends Node
## Pictures of the talk with the smith: one for each view, while he speaks. Usage: ... -s res://tools/play.gd -- talk_probe


func _ready() -> void:
	(func() -> void:
		Session.store.folder = "user://film_saves"
		var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
		get_tree().root.add_child(main)
		for i: int in 30: await get_tree().process_frame
		main._begin_new(Session.CLASSES[0], null, "Arthur")
		while main.opening == null or not main.opening._is_running: await get_tree().process_frame
		main.opening.skip()
		while not main.is_playing: await get_tree().process_frame
		main.player.global_position = main.field.dornak.to_global(Vector3(0.3, 0.05, 2.9))
		for i: int in 40: await get_tree().physics_frame
		main._meet_smith()
		var number: int = 0
		await get_tree().create_timer(1.5).timeout
		await _take(number)
		for i: int in 3:
			while main.story.spoken() != String(SmithTalk.LINES[i][0]): await get_tree().process_frame
			await get_tree().create_timer(1.3 if i == 1 else 1.6).timeout
			number += 1
			await _take(number)
			var bones: Skeleton3D = main.field.dornak._skeleton
			print("HEAD ", main.field.dornak.to_local(bones.to_global(bones.get_bone_global_pose(bones.find_bone(&"head")).origin)))
			for node: Node in main.field.get_children():
				if node is SmithTalk: (node as SmithTalk)._can_answer = false
		get_tree().quit()).call_deferred()


func _take(number: int) -> void:
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_jpg("res://build/captures/open_talk_%d.jpg" % number, 0.92)
