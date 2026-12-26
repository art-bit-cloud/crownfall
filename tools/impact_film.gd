extends SceneTree
## Films the impact hall: the blows of each class on bodies, falls and getting up, blows on each part, the big ones and a crowd.
## Usage: godot --path . --fixed-fps 60 --write-movie out.avi --windowed --resolution 1280x720 -s res://tools/impact_film.gd [-- classes|falls|crowd]

var _lab: Node
var _title: Label


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_lab = (load("res://scenes/lab/impact_lab.tscn") as PackedScene).instantiate()
	root.add_child(_lab)
	_lab.call("panel", false)
	var layer: CanvasLayer = CanvasLayer.new()
	root.add_child(layer)
	_title = Label.new()
	_title.position = Vector2(48.0, 36.0)
	_title.add_theme_font_size_override("font_size", 34)
	layer.add_child(_title)
	var part: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "classes"
	await call("_" + part)
	quit()


func _classes() -> void:
	for hero: Resource in root.get_node("Session").get("CLASSES"):
		_lab.set("amount", 3)
		_lab.call("take", hero)
		_view(-58.0, 14.0, 7.5)
		var blows: Array = (hero.get("combo") as Array).slice(-1) + [hero.get("skill")]
		for i: int in blows.size():
			_title.text = "%s: %s" % [TranslationServer.translate(hero.get("name_key")), "último golpe do combo" if i == 0 else TranslationServer.translate(hero.get("skill_key"))]
			_lab.call("again")
			await _wait(50)
			for enemy: Node in _lab.get_node("Dummies").get_children():
				enemy.get("health").call("setup", 1)
			_lab.call("strike", blows[i])
			await _wait(130)


func _falls() -> void:
	_far()
	for side: int in [0, 2]:
		_lab.set("amount", 1)
		_lab.set("kind", 0)
		_lab.set("way", side)
		_lab.call("again")
		_title.text = "Postura quebrada: cai e levanta %s" % ("de costas" if side == 0 else "de bruços")
		await _follow(60)
		_lab.call("strike_all", 1)
		await _follow(270)
	_lab.set("way", 0)
	for place: StringName in [&"head", &"fore_r", &"fore_l", &"hips", &"shin_r"]:
		_title.text = "Reação no local: %s" % TranslationServer.translate(StringName("IMPACT_PLACE_" + place))
		_lab.set("place", place)
		_lab.call("again")
		await _follow(50)
		Engine.time_scale = 0.5
		_lab.call("strike_all", 0)
		await _follow(50)
		Engine.time_scale = 1.0
	_lab.set("place", &"spine")
	for kind: int in [3, 5, 4, 6]:
		_lab.set("kind", kind)
		_lab.call("again")
		_title.text = "Morte: %s" % ["", "", "", "Capataz", "Acorrentador", "Guardião", "Rei Migalha"][kind]
		await _follow(100)
		_lab.call("strike_all", 2)
		await _follow(170)


func _crowd() -> void:
	_far()
	_view(-25.0, 26.0, 13.0)
	for amount: int in [10, 30, 50]:
		_title.text = "%d inimigos, no máximo 10 corpos com física ao mesmo tempo" % amount
		_lab.set("amount", amount)
		_lab.set("kind", 0)
		_lab.call("again")
		await _wait(60)
		_lab.call("strike_all", 2)
		await _wait(180)
	await _wait(400)


func _far() -> void:
	var hero: Node3D = _lab.get("player")
	hero.position = Vector3(0.0, 0.0, 30.0)
	hero.visible = false


func _view(yaw: float, height: float, distance: float) -> void:
	_lab.set("orbit", Vector2(deg_to_rad(yaw), deg_to_rad(-height)))
	_lab.set("distance", distance)


func _follow(frames: int) -> void:
	_lab.set_process(false)
	var eye: Camera3D = _lab.get_node("Eye")
	for i: int in frames:
		await physics_frame
		var enemy: Node3D = _lab.get_node("Dummies").get_child(0)
		var tall: float = enemy.get("data").get("height")
		var aim: Vector3 = Vector3(enemy.global_position.x, tall * 0.42, enemy.global_position.z)
		var doll: Node3D = enemy.get("_ragdoll") if is_instance_valid(enemy.get("_ragdoll")) else null
		if doll != null:
			var middle: Vector3 = doll.call("center")
			aim = Vector3(middle.x, tall * 0.42, middle.z)
		var place: Vector3 = aim + Vector3(-0.85, 0.35, 0.8) * tall * 1.75
		var pace: float = 1.0 if i == 0 and eye.global_position.distance_to(place) > 5.0 else 0.09
		eye.global_position = eye.global_position.lerp(place, pace)
		eye.look_at(eye.global_position + (aim - place))


func _wait(frames: int) -> void:
	for i: int in frames:
		await physics_frame


## The real map with its own camera: packs that fight back, with the combo and the ability of three classes.
func _map() -> void:
	_lab.free()
	_title.text = ""
	var session: Node = root.get_node("Session")
	session.get("store").folder = "user://shots_saves"
	for file: String in DirAccess.get_files_at("user://shots_saves"):
		DirAccess.remove_absolute("user://shots_saves/" + file)
	session.call("reset")
	var main: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(60)
	main.call("_begin")
	await _wait(30)
	var player: Node3D = main.get("player")
	var arena: Node = main.get("arena")
	arena.set("spawns_waves", false)
	var classes: Array = session.get("CLASSES")
	for stage: Array in [[0, Vector3(-1.0, 3.1, -40.0), Vector3(-0.5, 0.0, -1.0)], [3, Vector3(38.0, 3.1, -35.0), Vector3(0.0, 0.0, -1.0)], [1, Vector3(30.0, 0.1, 3.0), Vector3(1.0, 0.0, -0.2)]]:
		session.call("choose", classes[stage[0]])
		player.call("become", classes[stage[0]])
		player.get("health").call("setup", 100000)
		player.global_position = stage[1]
		player.call("reset_physics_interpolation")
		main.get_node("CameraRig").call("look_to", stage[2])
		var ahead: Vector3 = (stage[2] as Vector3).normalized()
		for i: int in 6:
			arena.call("spawn_enemy", player.global_position + ahead * (3.2 + i / 3 * 1.6) + ahead.cross(Vector3.UP) * (i % 3 - 1.0) * 1.7)
		await _wait(50)
		Input.action_press(&"attack")
		await _wait(200)
		Input.action_release(&"attack")
		Input.action_press(&"spin")
		await _wait(6)
		Input.action_release(&"spin")
		await _wait(60)
		Input.action_press(&"attack")
		await _wait(150)
		Input.action_release(&"attack")
		await _wait(60)
