extends SceneTree
## Pictures of the hero in a plain room, one per clip and moment, with the clips as the game plays them.
## Usage: godot --path . --windowed --resolution 1000x1000 -s res://tools/fit_shots.gd -- <tag> <male|female> <helm|hair[+mask]> <rarity, -1 to 3> clip:frame:angle[:size:height] ...

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(120.0).timeout.connect(quit)
	var words: PackedStringArray = OS.get_cmdline_user_args()
	var room: Node3D = Node3D.new()
	root.add_child(room)
	var sky: WorldEnvironment = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.32, 0.34, 0.38)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	sky.environment.ambient_light_energy = 0.7
	room.add_child(sky)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_energy = 1.6
	room.add_child(sun)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	room.add_child(camera)
	var visual: Node3D = load("res://scenes/components/character_visual.gd").new()
	var model: Node = (load("res://assets/models/hero.glb") as PackedScene).instantiate()
	model.name = "Model"
	visual.add_child(model)
	room.add_child(visual)
	visual.call("take_look", BodyLook.make(StringName(words[1]), StringName(words[2].get_slice("+", 0)), words[2] == "helm", StringName(words[2].get_slice("+", 1)) if "+" in words[2] else &"none"))
	visual.call("wear", int(words[3]))
	visual.set_physics_process(false)
	var player: AnimationPlayer = visual.find_children("*", "AnimationPlayer", true, false)[0]
	var index: int = 0
	for word: String in words.slice(4):
		var part: PackedStringArray = word.split(":")
		player.play(part[0])
		player.seek(float(part[1]) / 60.0, true)
		player.pause()
		var turn: float = deg_to_rad(float(part[2]))
		var height: float = float(part[4]) if part.size() > 4 else 1.0
		camera.size = float(part[3]) if part.size() > 3 else 2.3
		var from: Vector3 = Vector3(sin(turn), 0.12, -cos(turn)).normalized()
		camera.look_at_from_position(Vector3(0.0, height, 0.0) + from * 6.0, Vector3(0.0, height, 0.0))
		sun.look_at_from_position(from.rotated(Vector3.UP, 0.5) + Vector3.UP * 0.7, Vector3.ZERO)
		for i: int in 4:
			await process_frame
		root.get_texture().get_image().save_png("res://build/captures/fit_%s_%02d.png" % [words[0], index])
		index += 1
	quit()
