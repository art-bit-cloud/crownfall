extends SceneTree
## Pictures of the sketches of the bar over the enemies, all in the same instant of the real map.
## Usage: godot --path . --windowed --resolution 1600x900 -s res://tools/bar_sketches.gd

const STYLES: int = 6

var _main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(60.0).timeout.connect(quit)
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	(_main.get_node("World/Arena") as Node).set("spawns_waves", false)
	_main.set("starts_in_menu", false)
	root.add_child(_main)
	var arena: Node = _main.get("arena")
	var player: Node3D = _main.get("player")
	player.get("health").call("setup", 1000000)
	await physics_frame
	_main.get("hud").hide()
	player.global_position = Vector3(0.0, 0.05, 25.5)
	var enemies: Array[Node3D] = []
	for i: int in 2:
		enemies.append(arena.call("spawn_enemy", Vector3(-1.1 + 2.2 * i, 0.05, 20.5), load("res://scenes/enemies/%s.tscn" % ["thief", "guardian"][i])))
	var camera: Camera3D = Camera3D.new()
	_main.add_child(camera)
	camera.fov = 45.0
	camera.make_current()
	for i: int in 75:
		await physics_frame
		if paused:
			_main.get("screens").call("close_all")
	player.hide()
	var middle: Vector3 = (enemies[0].global_position + enemies[1].global_position) * 0.5
	camera.global_position = middle + Vector3(0.0, 1.5, 4.3)
	camera.look_at(middle + Vector3(0.0, 1.75, 0.0))
	var paints: Array[ShaderMaterial] = []
	for i: int in 2:
		for child: Node in enemies[i].get_children():
			if child is EnemyBar:
				child.queue_free()
		var is_elite: bool = i == 1
		var paint: ShaderMaterial = ShaderMaterial.new()
		paint.shader = load("res://tools/bar_sketches.gdshader")
		paint.set_shader_parameter(&"is_elite", is_elite)
		paint.set_shader_parameter(&"amount", 0.6 if is_elite else 0.5)
		paint.set_shader_parameter(&"lost", 0.75 if is_elite else 0.7)
		var quad: QuadMesh = QuadMesh.new()
		quad.size = Vector2(2.2, 0.9)
		var bar: MeshInstance3D = MeshInstance3D.new()
		bar.mesh = quad
		bar.material_override = paint
		enemies[i].add_child(bar)
		bar.position.y = float(enemies[i].get("data").get("height")) + (0.32 if is_elite else 0.25)
		paints.append(paint)
	paused = true
	for layer: Node in root.find_children("*", "CanvasLayer", true, false):
		layer.set("visible", false)
	for style: int in STYLES:
		for paint: ShaderMaterial in paints:
			paint.set_shader_parameter(&"style", style)
		for i: int in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/captures/esboco_%d.png" % (style + 1))
	quit()
