extends SceneTree
## Close pictures of one enemy in the real map: each attack in the moments that matter, and the fall.
## Usage: godot --path . --windowed --resolution 1280x720 -s res://tools/enemy_close.gd -- guardian

var _main: Node
var _enemy: Node3D
var _camera: Camera3D
var _kind: String
var _shots: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(60.0).timeout.connect(quit)
	_kind = OS.get_cmdline_user_args()[0]
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	(_main.get_node("World/Arena") as Node).set("spawns_waves", false)
	_main.set("starts_in_menu", false)
	root.add_child(_main)
	var arena: Node = _main.get("arena")
	var player: Node3D = _main.get("player")
	player.get("health").call("setup", 1000000)
	await physics_frame
	_main.get("hud").hide()
	player.global_position = Vector3(0.0, 0.05, 24.0)
	_enemy = arena.call("spawn_enemy", Vector3(0.0, 0.05, 20.5), load("res://scenes/enemies/%s.tscn" % _kind))
	_camera = Camera3D.new()
	_main.add_child(_camera)
	_camera.fov = 45.0
	_camera.make_current()
	arena.get("director").set("camera", null)
	await _wait(60)
	for attack: Resource in _enemy.get("data").get("attacks"):
		player.global_position = Vector3(0.0, 0.05, 20.5 + maxf(attack.get("min_range") + 1.0, 2.2))
		_enemy.global_position = Vector3(0.0, 0.05, 20.5)
		_enemy.set("_attack", attack)
		_enemy.get("visual").set("rotation", Vector3(0.0, PI, 0.0))
		_enemy.call("_change_state", 3)
		var start: int = attack.get("startup_ticks")
		var active: int = attack.get("active_ticks")
		var at: int = 0
		for moment: int in [start * 3 / 4, start + active / 2 + 1, start + active + 8]:
			await _wait(moment - at)
			at = moment
			await _shoot()
		await _wait(int(attack.call("total_ticks")) - at + 4)
	_enemy.global_position = Vector3(0.0, 0.05, 20.5)
	await _wait(20)
	await _shoot()
	_enemy.get("hurtbox").call("take", load("res://scripts/hit.gd").new(1000000, Vector3.FORWARD, 3.0))
	for i: int in 3:
		await _wait(30)
		await _shoot()
	quit()


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await physics_frame
		if paused:
			_main.get("screens").call("close_all")
		_main.get("player").get("hurtbox").set("invulnerable", false)
		if is_instance_valid(_enemy):
			var height: float = _enemy.get("data").get("height")
			_camera.global_position = _enemy.global_position + Vector3(3.6, height * 0.72, 3.4)
			_camera.look_at(_enemy.global_position + Vector3(0.0, height * 0.46, 0.9))


func _shoot() -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/captures/c_%s_%02d.png" % [_kind, _shots])
	_shots += 1
