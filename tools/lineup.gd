extends SceneTree
## Pictures of one enemy in several moments of its clips, on the arena floor, next to the hero.
## "all" puts the four enemies and the hero side by side.
## Usage: godot --path . --windowed --resolution 1920x1080 -s res://tools/lineup.gd -- ember

const TIMES: Dictionary = {
	"ember": [[&"idle", 0.0], [&"walk", 0.2], [&"attack", 0.5], [&"attack", 0.64], [&"hurt", 0.1], [&"death", 0.3]],
	"overseer": [[&"idle", 0.0], [&"walk", 0.2], [&"attack", 0.55], [&"attack", 0.72], [&"jump", 0.7], [&"jump", 0.95]],
	"king": [[&"idle", 0.0], [&"walk", 0.2], [&"sweep", 0.7], [&"sweep", 0.9], [&"charge", 0.8], [&"slam", 1.0]],
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var file: String = OS.get_cmdline_user_args()[0]
	var main: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.set("starts_in_menu", false)
	root.add_child(main)
	main.get("hud").hide()
	var player: Node3D = main.get("player")
	player.global_position = Vector3(-6.6, 0.05, 2.6)
	var space: float = 3.4 if file == "king" else 2.3
	var cast: Array = [["ember", &"attack", 0.5, -2.15, 1.6], ["skeleton", &"walk", 0.2, -0.45, 2.3], ["king", &"idle", 0.0, 1.7, 0.0], ["overseer", &"idle", 0.0, 4.0, 1.2]]
	for i: int in 4 if file == "all" else 6:
		var model: Node3D = (load("res://assets/models/%s.glb" % (cast[i][0] if file == "all" else file)) as PackedScene).instantiate()
		main.add_child(model)
		model.position = Vector3((i - 2.5) * space, 0.02, 1.0)
		model.rotation.y = PI - 0.45
		var clips: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
		if file == "all":
			model.position = Vector3(cast[i][3], 0.02, cast[i][4])
			model.rotation.y = PI - 0.12 * cast[i][3]
			clips.play(cast[i][1])
			clips.seek(cast[i][2], true)
		else:
			clips.play(TIMES[file][i][0])
			clips.seek(TIMES[file][i][1], true)
		clips.pause()
	var camera: Camera3D = Camera3D.new()
	main.add_child(camera)
	camera.fov = 36.0
	camera.position = Vector3(-1.0, 2.6, 1.0 + space * 5.2)
	camera.look_at(Vector3(-0.6, 1.1, 1.0))
	camera.make_current()
	if file == "all":
		player.global_position = Vector3(-2.75, 0.05, 4.3)
		camera.fov = 40.0
		camera.position = Vector3(0.3, 1.75, 9.4)
		camera.look_at(Vector3(0.6, 1.55, 0.0))
		var lamp: OmniLight3D = OmniLight3D.new()
		main.add_child(lamp)
		lamp.position = Vector3(-1.5, 4.0, 5.5)
		lamp.light_color = Color(1.0, 0.93, 0.82)
		lamp.omni_range = 12.0
		lamp.light_energy = 2.2
	for i: int in 50:
		await physics_frame
		paused = false
		for enemy: Node in get_nodes_in_group(&"enemies"):
			enemy.queue_free()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/captures/lineup_%s.png" % file)
	quit()
