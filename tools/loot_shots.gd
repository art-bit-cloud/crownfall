extends SceneTree
## Shows the light of the four rarities on the ground, side by side and in the real pace.
## Usage: godot --path . --windowed --resolution 1600x900 --fixed-fps 60 -s res://tools/loot_shots.gd

var _main: Node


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
	await _ticks(120)
	for enemy: Node in get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	_main.get("hud").hide()
	var eye: Camera3D = root.get_camera_3d()
	var ahead: Vector3 = -eye.global_basis.z
	ahead = Vector3(ahead.x, 0.0, ahead.z).normalized()
	var side: Vector3 = ahead.cross(Vector3.UP)
	for item: Node3D in _drop(arena, player.global_position, ahead, side):
		item.set("_velocity", Vector3.UP * 6.0)
	await _ticks(36)
	await _save("loot_opens")
	# Holds them on the ground.
	for i: int in 60:
		for item: Node in arena.get_node("Pickups").get_children():
			item.set("_landed_ticks", mini(item.get("_landed_ticks"), 30))
		await _step()
	await _save("loot_all")
	var near: Camera3D = Camera3D.new()
	near.fov = 40.0
	root.add_child(near)
	near.make_current()
	for item: Node3D in arena.get_node("Pickups").get_children():
		near.global_position = item.global_position - ahead * 4.2 + Vector3.UP * 1.6
		near.look_at(item.global_position + Vector3.UP * 0.1)
		for i: int in 20:
			for other: Node in arena.get_node("Pickups").get_children():
				other.set("_landed_ticks", 30)
			await _step()
		await _save("loot_%d" % item.get("item").get("rarity"))
	eye.make_current()
	await _ticks(20)
	await _save("loot_flies")
	quit()


func _drop(arena: Node, from: Vector3, ahead: Vector3, side: Vector3) -> Array:
	var items: Array = (load("res://data/item_catalog.tres") as Resource).get("items")
	for rarity: int in 4:
		var item: RefCounted = (load("res://scripts/item_instance.gd") as GDScript).new(items[[1, 3, 4, 5][rarity]], rarity, 130)
		var where: Vector3 = from + ahead * 3.5 + side * (rarity * 2.0 - 3.0)
		arena.call("drop", 2, arena.get("effects").call("ground", where), 0, item)
	return arena.get_node("Pickups").get_children()


func _ticks(amount: int) -> void:
	for i: int in amount:
		await _step()


func _save(title: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/captures/%s.png" % title)


## The game pauses when the window loses the focus.
func _step() -> void:
	await physics_frame
	if paused:
		_main.get("screens").call("close_all")
