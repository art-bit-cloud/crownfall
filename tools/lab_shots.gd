extends SceneTree
## Pictures of the test hall. Usage: godot --path . --windowed --resolution 960x720 -s res://tools/lab_shots.gd -- <class> <steps...>
## A step: angle,height,distance:what@tick  what is a clip, blow1..4, skill, limp, wings.

var _lab: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(170.0).timeout.connect(quit)
	var words: PackedStringArray = OS.get_cmdline_user_args()
	var session: Node = root.get_node("Session")
	session.set("hero", session.get("CLASSES")[int(words[0])])
	_lab = (load("res://scenes/lab/class_lab.tscn") as PackedScene).instantiate()
	root.add_child(_lab)
	_lab.call("panel", false)
	await _wait(50)
	var player: Node = _lab.get("player")
	for i: int in words.size() - 1:
		var parts: PackedStringArray = words[i + 1].split(":")
		var place: PackedStringArray = parts[0].split(",")
		_lab.set("orbit", Vector2(deg_to_rad(float(place[0])), deg_to_rad(-float(place[1]))))
		_lab.set("distance", float(place[2]))
		var what: PackedStringArray = parts[1].split("@")
		var hero: Resource = player.get("hero")
		if what[0] == "wings":
			_lab.call("next_wings")
			await _wait(40)
			await _save(i)
			continue
		var is_move: bool = (_lab.get("MOVES") as Array).has(StringName(what[0]))
		_lab.call("place_dummies", 0 if is_move else 3)
		await _wait(40)
		if is_move:
			_lab.call("show_move", StringName(what[0]))
		elif what[0] == "skill":
			_lab.call("strike", hero.get("skill"))
		elif what[0] == "limp":
			_lab.call("weaken")
		else:
			_lab.call("strike", (hero.get("combo") as Array)[int(what[0]) - 1])
		var before: int = 0
		for tick: String in what[1].split("+"):
			await _wait(int(tick) - before)
			before = int(tick)
			await _save(i, tick)
		if not is_move:
			await _wait(70)
	quit()


func _wait(frames: int) -> void:
	for i: int in frames:
		await physics_frame


func _save(step: int, tick: String = "0") -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/captures/l_%02d_%03d.png" % [step, int(tick)])
