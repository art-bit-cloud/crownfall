extends SceneTree
## Pictures of the square of the lobby, with a hero in it for the size.
## Usage: godot --path . --windowed --resolution 1920x1080 -s res://tools/lobby_shots.gd -- <tag>

## Where the camera is, and what it looks at.
const VIEWS: Array[Array] = [
	[Vector3(1.6, 2.1, 15.5), Vector3(0.0, 2.7, 0.0)], [Vector3(2.6, 2.2, -8.8), Vector3(0.0, 4.2, -21.0)], [Vector3(6.6, 2.4, 6.6), Vector3(12.8, 1.9, 12.0)], [Vector3(-8.4, 2.2, 5.0), Vector3(-16.0, 2.6, 9.4)], [Vector3(-13.0, 8.0, 13.5), Vector3(0.0, 1.5, 0.0)],
	[Vector3(9.5, 1.5, 4.5), Vector3(-1.0, 3.4, -1.0)], [Vector3(2.0, 24.0, 27.0), Vector3(0.0, 0.0, -2.0)],
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(60.0).timeout.connect(quit)
	var tag: String = (OS.get_cmdline_user_args() as Array).front()
	var lobby: Node3D = (load("res://scenes/areas/lobby.tscn") as PackedScene).instantiate()
	root.add_child(lobby)
	var hero: Node3D = (load("res://assets/models/hero.glb") as PackedScene).instantiate()
	lobby.add_child(hero)
	hero.position = Vector3(0.3, 0.0, 9.8)
	(hero.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).play("relax")
	var camera: Camera3D = Camera3D.new()
	camera.fov = 60.0
	root.add_child(camera)
	camera.make_current()
	for i: int in VIEWS.size():
		camera.look_at_from_position(VIEWS[i][0], VIEWS[i][1])
		for frame: int in (170 if i == 0 else 40):
			await process_frame
		root.get_texture().get_image().save_jpg("res://build/captures/lobby_%s_%d.jpg" % [tag, i], 0.92)
	quit()
