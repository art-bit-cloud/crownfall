extends Node
## The gauntlets of the Lutador from near, in the hands, in some moments of his clips.
## Usage: tools/film.sh -- glove_look [tag]     Pictures: build/captures/glove_<tag>_<clip>_<view>.png

const MOMENTS: Array[Array] = [["relax", 20, true], ["idle", 20, false], ["attack_2", 14, false]]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var tree: SceneTree = get_tree()
	tree.create_timer(50.0).timeout.connect(tree.quit)
	tree.physics_interpolation = false
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	var words: PackedStringArray = OS.get_cmdline_user_args().slice(1)
	var tag: String = words[0] if not words.is_empty() else "new"
	var sky: WorldEnvironment = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.36, 0.38, 0.42)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	add_child(sky)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_energy = 1.7
	add_child(sun)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.01
	add_child(camera)
	var session: Node = tree.root.get_node("Session")
	var hero: Resource = session.get("CLASSES").filter(func(one: Resource) -> bool: return String(one.get("id")) == "fighter")[0]
	session.call("_become", hero)
	var player: Node3D = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	tree.root.add_child(player)
	await tree.physics_frame
	player.call("become", hero)
	player.set_physics_process(false)
	player.set_process(false)
	camera.make_current()
	var visual: CharacterVisual = player.get("visual")
	visual.hold_gear((hero.get("looks") as Array)[0], hero.get("id"), 0, false)
	for moment: Array in MOMENTS:
		visual.sheathe(moment[2])
		visual.play(moment[0], 0, 0.0)
		for i: int in moment[1]:
			await tree.physics_frame
		tree.paused = true
		for view: String in ["front", "right", "left", "palm"]:
			var side: String = "l" if view == "left" else "r"
			var hand: Vector3 = visual.skeleton().global_transform * visual.skeleton().get_bone_global_pose(visual.skeleton().find_bone("hand_" + side)).origin
			var from: Vector3 = {"front": Vector3(0.3, 0.1, -1), "right": Vector3(1, 0.1, -0.25), "left": Vector3(-1, 0.1, -0.25), "palm": Vector3(-0.5, -0.3, -1)}[view]
			var middle: Vector3 = visual.global_position + Vector3.UP * 1.05 if view == "front" else hand
			camera.size = 2.2 if view == "front" else 0.75
			# near enough for the body not to come between
			camera.look_at_from_position(middle + from.normalized() * (4.0 if view == "front" else 0.45), middle)
			sun.look_at_from_position(from.rotated(Vector3.UP, 0.6) + Vector3.UP * 0.7, Vector3.ZERO)
			for i: int in 3:
				await RenderingServer.frame_post_draw
			tree.root.get_texture().get_image().save_png("res://build/captures/glove_%s_%s_%s.png" % [tag, moment[0], view])
		tree.paused = false
	tree.quit()
