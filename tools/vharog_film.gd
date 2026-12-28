extends SceneTree
## Films Vharog in his arena, by parts. Each part begins from zero.
## godot_console --path . --windowed --resolution 1280x720 --write-movie out.avi --fixed-fps 60 -s res://tools/vharog_film.gd -- only=noble,king [stills=N] [out=folder] [side=front|profile|back|far] [bare]
## bare: no pictures, no bars. stills=N: a picture each N ticks instead of looking at the film.

var _lab: Node
var _boss: Node3D
var _hero: Node3D
var _eye: Camera3D
var _label: Label
var _args: Dictionary[String, String] = {}
var _tick: int = 0
var _part: String = ""
var _follow: bool = true
var _angle: float = 0.0
var _far: float = 6.4
var _high: float = 2.4
var _game_eye: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _process(_delta: float) -> bool:
	if _eye != null and is_instance_valid(_boss) and not _game_eye:
		var middle: Vector3 = _boss.get_global_transform_interpolated().origin
		var facing: float = _angle
		_eye.global_position = middle + Vector3(sin(facing), 0.0, cos(facing)) * _far + Vector3.UP * _high
		_eye.look_at(middle + Vector3.UP * 1.35)
	return false


func _go(ticks: int) -> void:
	for i: int in ticks:
		await physics_frame
		_tick += 1
		if _args.has("stills") and _tick % int(_args["stills"]) == 0:
			await RenderingServer.frame_post_draw
			var picture: Image = root.get_texture().get_image()
			picture.resize(480, 270, Image.INTERPOLATE_LANCZOS)
			picture.save_png("%s/%s_%04d.png" % [_args.get("out", "res://build/captures"), _part, _tick])


func _wants(part: String, title: String) -> bool:
	if _args.has("only") and not _args["only"].split(",").has(part):
		return false
	_part = part
	_tick = 0
	_label.text = title
	_lab.call("restart")
	_boss = _lab.get("boss")
	_hero.set("has_controls", false)
	_boss.set("is_awake", true)
	_boss.set("rests", 100000)
	(_hero.get("hurtbox") as Object).set("invulnerable", false)
	(_hero.get("health") as Object).call("setup", 100000)
	return true


func _king() -> void:
	_boss.set("is_king", false)
	_boss.call("_become_king")
	_boss.call("_loop", "idle", 0.0)
	_boss.set("rests", 100000)


func _strike(blow: String) -> void:
	_boss.call("_strike_with", load("res://data/attacks/vharog_%s.tres" % blow))
	_boss.set("rests", 100000)


func _place(boss: Vector3, hero: Vector3) -> void:
	_boss.position = boss
	_hero.position = hero
	var way: Vector3 = hero - boss
	(_boss.get("visual") as Node3D).rotation.y = atan2(-way.x, -way.z)
	_boss.reset_physics_interpolation()
	_hero.reset_physics_interpolation()


func _run() -> void:
	for option: String in OS.get_cmdline_user_args():
		var pair: PackedStringArray = option.split("=")
		_args[pair[0]] = pair[1] if pair.size() > 1 else ""
	seed(5)
	await process_frame
	root.get_node("Session").set("is_saving", false)
	if _args.has("bare"):
		root.get_node("Settings").set("shows_effects", false)
	_lab = (load("res://scenes/lab/vharog_lab.tscn") as PackedScene).instantiate()
	root.add_child(_lab)
	current_scene = _lab
	_hero = _lab.get("player")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	(_lab.get_node("Gui") as CanvasLayer).visible = _args.has("bars")
	_eye = Camera3D.new()
	_eye.fov = 50.0
	_eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_lab.add_child(_eye)
	_eye.make_current()
	var over: CanvasLayer = CanvasLayer.new()
	_lab.add_child(over)
	_label = Label.new()
	_label.position = Vector2(36.0, 28.0)
	_label.add_theme_font_size_override(&"font_size", 34)
	_label.visible = not _args.has("bare")
	over.add_child(_label)
	match _args.get("side", "three"):
		"front":
			_angle = 0.0
		"profile":
			_angle = PI * 0.5
		"back":
			_angle = PI
		"far":
			_angle = 0.4
			_far = 12.0
			_high = 7.0
		_:
			_angle = 0.75
	# He looks to +Z, where the hero is.
	for king: bool in [false, true]:
		var who: String = "king" if king else "noble"
		var title: String = "Rei Sapo do Brejo" if king else "Vharog, o nobre"
		if _wants(who + "_walk", title + ": andar, parar e olhar"):
			if king:
				_king()
			_place(Vector3(0.0, 0.05, -9.0), Vector3(0.0, 0.05, 4.0))
			await _go(420 if king else 330)
		if _wants(who + "_round", title + ": rodear e virar"):
			if king:
				_king()
			_place(Vector3(0.0, 0.05, 0.0), Vector3(0.0, 0.05, 3.0))
			await _go(150)
			_hero.position = Vector3(0.0, 0.05, -3.0)
			await _go(200)
			_hero.position = Vector3(-3.0, 0.05, 0.0)
			await _go(120)
		for blow: Array in ([["leap", 5.5], ["lash", 4.6], ["spew", 3.4], ["wrath", 2.6], ["tide", 3.0]] if king else [["thrust", 2.8], ["lunge", 5.0], ["parry", 2.2], ["riposte", 2.0], ["seed", 6.0]]):
			if _wants(blow[0], title + ": " + {"leap": "salto", "lash": "língua", "spew": "regurgitação", "wrath": "Ira do Brejo", "tide": "maré tóxica", "thrust": "estocada", "lunge": "investida", "parry": "contraguarda", "riposte": "resposta", "seed": "semente tóxica"}[blow[0]]):
				if king:
					_king()
				_place(Vector3(0.0, 0.05, 0.0), Vector3(0.0, 0.05, blow[1]))
				await _go(30)
				_strike(blow[0])
				await _go({"seed": 200, "tide": 260, "spew": 230}.get(blow[0], 170))
	if _wants("change", "Metade da vida: a transformação"):
		_place(Vector3(0.0, 0.05, 0.0), Vector3(0.0, 0.05, 4.5))
		await _go(50)
		_lab.call("bring_to", 0.5)
		await _go(270)
	for king: bool in [false, true]:
		if _wants("king_death" if king else "noble_death", "A queda do rei" if king else "A queda do nobre"):
			if king:
				_king()
			_place(Vector3(0.0, 0.05, 0.0), Vector3(0.0, 0.05, 3.0))
			await _go(40)
			var hit: Object = load("res://scripts/hit.gd").new(1000000, Vector3(0.0, 0.0, -1.0), 2.0, true)
			(_boss.get("hurtbox") as Object).call("take", hit)
			await _go(260)
	if _wants("fight", ""):
		_game_eye = true
		(_lab.get_node("Gui") as CanvasLayer).visible = true
		(_lab.get("rig") as Node).get_node("Camera3D").call("make_current")
	quit()
