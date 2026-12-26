extends SceneTree
## Runs each new enemy against a hero that stands still and saves pictures of its attacks.
## Usage: godot --path . --windowed --resolution 1280x720 -s res://tools/enemy_shots.gd -- ember|overseer|devourer|guardian|chainer|king

var _main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(70.0).timeout.connect(quit)
	var kind: String = OS.get_cmdline_user_args()[0]
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	(_main.get_node("World/Arena") as Node).set("spawns_waves", false)
	_main.set("starts_in_menu", false)
	root.add_child(_main)
	var arena: Node = _main.get("arena")
	var player: Node3D = _main.get("player")
	player.get("health").call("setup", 1000000)
	await physics_frame
	var enemy: Node3D = arena.call("spawn_enemy", Vector3(4.5, 0.05, -3.0), load("res://scenes/enemies/%s.tscn" % kind))
	if kind == "king":
		arena.emit_signal("boss_came", enemy)
	var before: int = 0
	var shots: int = 0
	var log: PackedStringArray = []
	for tick: int in 1500:
		await physics_frame
		if paused:
			_main.get("screens").call("close_all")
		if not is_instance_valid(enemy):
			break
		Input.action_release(&"attack")
		player.get("hurtbox").set("invulnerable", false)
		var state: int = enemy.get("state")
		var ticks: int = enemy.get("_state_ticks")
		if state != before:
			var attack: Resource = enemy.get("_attack")
			log.append("%d:%d%s" % [tick, state, (":" + String(attack.get("animation"))) if state == 3 else ""])
			before = state
		if tick == 700 and kind == "king":
			enemy.get("health").call("damage", 23000)
		if state == 3 or state == 6:
			var attack: Resource = enemy.get("_attack")
			var start: int = attack.get("startup_ticks")
			if ticks in [start * 3 / 4, start + 2, start + 14] and shots < 24:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://build/captures/e_%s_%02d.png" % [kind, shots])
				shots += 1
	print(kind, " ", " ".join(log))
	print("damage taken ", 1000000 - int(player.get("health").get("health")))
	quit()
