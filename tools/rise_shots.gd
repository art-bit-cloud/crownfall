extends SceneTree
## Shows three enemies that rise from the ground, moment by moment.
## Usage: godot --path . --windowed --resolution 1600x900 --fixed-fps 60 -s res://tools/rise_shots.gd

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
	_main.get("hud").hide()
	var middle: Vector3 = player.global_position + ahead * 4.0
	for i: int in 3:
		var where: Vector3 = arena.get("effects").call("ground", middle + side * (i - 1) * 2.6)
		arena.call("spawn_enemy", where, load("res://scenes/enemies/%s.tscn" % ["thief", "overseer", "zombie"][i]))
	var near: Camera3D = Camera3D.new()
	near.fov = 45.0
	root.add_child(near)
	near.global_position = middle - ahead * 5.0 + Vector3.UP * 3.0
	near.look_at(middle + Vector3.UP * 0.6)
	near.make_current()
	var now: int = 0
	for moment: int in [6, 16, 30, 48, 70]:
		await _ticks(moment - now)
		now = moment
		await _save("rise_%02d" % moment)
	quit()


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
