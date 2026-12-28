extends Node
## Pictures of the talk with the smith: one for each view, while he speaks. Usage: ... -s res://tools/play.gd -- talk_probe


func _ready() -> void:
	(func() -> void:
		Session.store.folder = "user://film_saves"
		var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
		get_tree().root.add_child(main)
		for argument: String in OS.get_cmdline_user_args():
			if argument.begins_with("--size="):
				var sides: PackedStringArray = argument.trim_prefix("--size=").split("x")
				get_window().mode = Window.MODE_WINDOWED
				get_window().size = Vector2i(int(sides[0]), int(sides[1]))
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
			if number == 1 and "--wall" in OS.get_cmdline_user_args(): await _wall(main)
			if number == 1 and "--parts" in OS.get_cmdline_user_args(): await _parts(main)
			print("HEAD ", main.field.dornak.to_local(bones.to_global(bones.get_bone_global_pose(bones.find_bone(&"head")).origin)))
			for node: Node in main.field.get_children():
				if node is SmithTalk: (node as SmithTalk)._can_answer = false
		get_tree().quit()).call_deferred()


func _take(number: int) -> void:
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_jpg("res://build/captures/open_talk_%d.jpg" % number, 0.92)


## The same picture without one light at a time, to find from where a stain comes.
func _parts(main: Main) -> void:
	var lights: Array[Node] = main.field.find_children("*", "Light3D", true, false)
	for node: Node in lights:
		print("LIGHT ", node.name, " ", (node as Light3D).light_energy, " ", main.field.dornak.to_local((node as Node3D).global_position))
	for i: int in lights.size():
		for other: Node in lights: (other as Light3D).visible = other == lights[i]
		for wait: int in 12: await get_tree().process_frame
		await _take(100 + i)
	for other: Node in lights: (other as Light3D).visible = true


## The wall from near, without the bars.
func _wall(main: Main) -> void:
	var eye: Camera3D = Camera3D.new()
	main.field.add_child(eye)
	var before: Camera3D = get_viewport().get_camera_3d()
	var smith: Node3D = main.field.dornak
	eye.fov = 42.0
	eye.look_at_from_position(smith.to_global(Vector3(-1.0, 1.55, -0.9)), smith.to_global(Vector3(-2.6, 1.15, -4.0)))
	eye.make_current()
	main.story.hide()
	smith.hide()
	for i: int in 20: await get_tree().process_frame
	await _take(9)
	smith.show()
	main.story.show()
	before.make_current()
	eye.queue_free()
