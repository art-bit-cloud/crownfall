extends SceneTree
## Shows the light of what is collected: experience of a pack, gold, orb and the four rarities, with the HUD.
## Usage: godot --path . --windowed --resolution 1920x1080 --write-movie out.avi --fixed-fps 60 -s res://tools/collect_film.gd
## With "-- shots" it saves pictures in build/captures instead of needing a film.

var _main: Node
var _frame: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.set("starts_in_menu", false)
	root.add_child(_main)
	var arena: Node = _main.get("arena")
	arena.set("spawns_waves", false)
	var player: Node3D = _main.get("player")
	await _ticks(100)
	for enemy: Node in get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	var eye: Camera3D = root.get_camera_3d()
	var ahead: Vector3 = -eye.global_basis.z
	ahead = Vector3(ahead.x, 0.0, ahead.z).normalized()
	var side: Vector3 = ahead.cross(Vector3.UP)
	var effects: Node = arena.get("effects")
	var pack: Array[Node] = []
	for i: int in 3:
		var where: Vector3 = player.global_position + ahead * 3.2 + side * (i - 1) * 2.0
		pack.append(arena.call("spawn_enemy", effects.call("ground", where)))
	await _ticks(70)
	for enemy: Node in pack:
		var hit: RefCounted = (load("res://scripts/hit.gd") as GDScript).new(99999, ahead, 6.0)
		enemy.get("hurtbox").call("take", hit)
		await _ticks(12)
	await _shots("xp", 14, 7)
	await _ticks(50)
	arena.call("drop", 1, effects.call("ground", player.global_position + ahead * 2.5))
	await _ticks(50)
	for orb: Node in arena.get_node("Pickups").get_children():
		orb.call("attract")
	await _shots("orb", 9, 5)
	await _ticks(40)
	var items: Array = (load("res://data/item_catalog.tres") as Resource).get("items")
	for rarity: int in 4:
		var item: RefCounted = (load("res://scripts/item_instance.gd") as GDScript).new(items[[1, 3, 4, 5][rarity]], rarity, 100 + 60 * rarity)
		arena.call("drop", 2, effects.call("ground", player.global_position + ahead * 4.0), 0, item)
		await _ticks(118 if rarity == 3 else 82)
		await _shots("item_%d" % rarity, 10, 5)
		await _ticks(40)
	await _ticks(60)
	quit()


func _shots(title: String, amount: int, every: int) -> void:
	for i: int in amount:
		if "shots" in OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
			var picture: Image = root.get_texture().get_image()
			picture.resize(960, 540)
			picture.save_jpg("res://build/captures/%s_%02d.jpg" % [title, i], 0.9)
		await _ticks(every)


func _ticks(amount: int) -> void:
	for i: int in amount:
		await physics_frame
		if paused:
			_main.get("screens").call("close_all")
