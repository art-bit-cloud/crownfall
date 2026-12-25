extends SceneTree
## Saves screenshots of a short scripted fight to build/captures.
## Usage: godot --path . --windowed --resolution 1920x1080 -s res://tools/capture.gd

# Untyped on purpose: autoloads do not exist yet when this script compiles.
var _main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	FileAccess.open("res://build/.gdignore", FileAccess.WRITE)
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	var arena: Node = _main.get("arena")
	var player: Node3D = _main.get("player")
	root.get_node("Session").get("inventory").equipped[1] = (load("res://scripts/item_instance.gd") as GDScript).new((load("res://data/item_catalog.tres") as Resource).get("items")[3], 1, 9000)
	root.get_node("Session").emit_signal("stats_changed")
	await _ticks(150)
	await _save("1_wave")
	for i: int in 900:
		await physics_frame
		_unpause()
		if i % 3 == 0:
			_aim(player)
		if i == 60:
			_action(&"attack", true)
		if i in [75, 84, 96, 110, 150]:
			await _save("2_fight_%d" % i)
		if i == 200:
			_action(&"spin", true)
			_action(&"spin", false)
		if i == 211:
			await _save("3_spin")
	_action(&"attack", false)
	var session: Node = root.get_node("Session")
	for rarity: int in 4:
		var catalog: Resource = load("res://data/item_catalog.tres")
		var item: RefCounted = (load("res://scripts/item_instance.gd") as GDScript).new(catalog.get("items")[[1, 3, 4, 5][rarity]], rarity, 130 + 30 * rarity)
		arena.call("drop", 2, player.position + Vector3(rarity * 2.0 - 3.0, 0, -3), 0, item)
	await _ticks(42)
	await _save("4_loot")
	await _ticks(80)
	await _save("5_card")
	_main.get("inventory_screen").call("set_open", true)
	await _ticks(10)
	await _save("6_inventory")
	_main.get("inventory_screen").call("set_open", false)
	_main.get("camera_rig").call("set_mode", 0)
	player.get("visual").rotation.y = 2.6
	await _ticks(20)
	await _save("7_third_person")
	player.global_position = Vector3(0, 0.05, 2)
	_main.get("camera_rig").set("_free_pitch", deg_to_rad(-16.0))
	_main.get("hud").hide()
	for enemy: Node in get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	player.get("visual").rotation.y = 0.5
	await _ticks(30)
	await _save("8_gate")
	# hero against three skeletons, seen from near
	for i: int in 3:
		var foe: Node3D = (load("res://assets/models/skeleton.glb") as PackedScene).instantiate()
		arena.add_child(foe)
		foe.global_position = player.global_position + [Vector3(1.0, 0, -1.7), Vector3(-0.7, 0, -2.4), Vector3(2.4, 0, -2.6)][i]
		foe.look_at(player.global_position)
		var clips: AnimationPlayer = foe.find_children("*", "AnimationPlayer", true, false)[0]
		clips.play(["attack", "walk", "idle"][i])
		clips.seek([0.5, 0.2, 0.1][i], true)
		clips.pause()
	player.get("visual").rotation.y = -0.45
	var camera: Camera3D = Camera3D.new()
	arena.add_child(camera)
	camera.fov = 38.0
	camera.global_position = player.global_position + Vector3(-3.6, 1.7, 2.0)
	camera.look_at(player.global_position + Vector3(0.45, 1.0, -0.8))
	camera.make_current()
	await _ticks(3)
	await _save("9_duel")
	print("level %s gold %s kills %s" % [session.get("level"), session.get("gold"), session.get("roller").get("kills")])
	quit()


func _aim(player: Node3D) -> void:
	var best: Node3D = null
	for enemy: Node in get_nodes_in_group(&"enemies"):
		if best == null or (enemy as Node3D).position.distance_to(player.position) < best.position.distance_to(player.position):
			best = enemy
	if best != null:
		var mouse: InputEventMouseMotion = InputEventMouseMotion.new()
		mouse.position = root.get_final_transform() * root.get_camera_3d().unproject_position(best.global_position)
		Input.parse_input_event(mouse)


func _action(action: StringName, pressed: bool) -> void:
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _unpause() -> void:
	if paused:
		_main.get("pause_menu").call("set_paused", false)


func _ticks(amount: int) -> void:
	for i: int in amount:
		_unpause()
		await physics_frame


func _save(file: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/captures/%s.png" % file)
