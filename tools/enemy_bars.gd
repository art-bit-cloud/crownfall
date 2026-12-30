extends SceneTree
## Pictures of the bars over the enemies in the real map, whole, hurt and in the middle of a blow.
## Usage: godot --path . --windowed --resolution 1600x900 -s res://tools/enemy_bars.gd

const KINDS: PackedStringArray = ["thief", "zombie", "minotaur", "guardian"]

var _main: Node
var _camera: Camera3D
var _shots: int = 0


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
	player.global_position = Vector3(0.0, 0.05, 24.0)
	var enemies: Array[Node3D] = []
	for i: int in KINDS.size():
		enemies.append(arena.call("spawn_enemy", Vector3(-3.3 + 2.2 * i, 0.05, 20.5), load("res://scenes/enemies/%s.tscn" % KINDS[i])))
	_camera = Camera3D.new()
	_main.add_child(_camera)
	_camera.fov = 50.0
	_camera.make_current()
	_camera.global_position = Vector3(0.0, 2.9, 27.6)
	_camera.look_at(Vector3(0.0, 1.5, 20.5))
	await _wait(70)
	await _shoot("inteiros")
	for i: int in enemies.size():
		var health: Node = enemies[i].get("health")
		health.call("damage", int(health.get("max_health") * [0.25, 0.7, 0.45, 0.4][i]))
	await _wait(8)
	await _shoot("feridos")
	for enemy: Node3D in enemies:
		enemy.set("_attack", enemy.get("data").get("attacks")[0])
		enemy.call("_change_state", 3)
	await _wait(26)
	await _shoot("atacando")
	for enemy: Node3D in enemies:
		print(enemy.name, " mark: ", enemy.get("_warning"), " seen: ", enemy.get("_warning") != null and enemy.get("_warning").visible)
	quit()


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await physics_frame
		if paused:
			_main.get("screens").call("close_all")


func _shoot(what: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/captures/barra_%d_%s.png" % [_shots, what])
	_shots += 1
