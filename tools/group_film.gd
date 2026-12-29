extends SceneTree
## Films the breach and the guard in the test of the group, through the camera of the game, with the HUD and the sound.
## godot_console --path . --windowed --resolution 1920x1080 --write-movie out.avi --fixed-fps 60 -s res://tools/group_film.gd -- --group [algoz] [stills=3] [part=guard]
## fighter: the four abilities of the Lutador; parts stone, rush, cry, quake, all.
## parts: guard, alone, duo, boss. Without one, all of them. stills: a picture each so many ticks in build/captures/gf_<part>_*.png.

var _main: Node
var _hero: Node3D
var _trial: Node
var _label: Label
var _every: int = 0
var _tick: int = 0
var _shot: int = 0
var _part: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _option(name: String, otherwise: String = "") -> String:
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with(name + "="):
			return word.trim_prefix(name + "=")
	return otherwise


func _go(ticks: int) -> void:
	for i: int in ticks:
		paused = false
		(_main.get("camera_rig") as Node).set("_yaw", deg_to_rad(-90.0))
		await physics_frame
		_tick += 1
		if _every > 0 and _tick % _every == 0:
			await RenderingServer.frame_post_draw
			var picture: Image = root.get_texture().get_image()
			picture.resize(960, 540, Image.INTERPOLATE_BILINEAR)
			picture.save_png("res://build/captures/gf_%s_%03d.png" % [_part, _shot])
			_shot += 1


func _tap(action: StringName) -> void:
	for is_pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = is_pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		if is_pressed:
			await _go(1)


func _begin(part: String, title: String, foes: int, strikes: bool = false, arrival: int = 75) -> void:
	_label.text = title
	_trial.set("foes", foes)
	_trial.set("foes_strike", strikes)
	_trial.call("_start")
	(_trial.get("ally") as Node).set("opens", false)
	(_hero.get("skill_ticks") as Array).fill(0)
	(_hero.get("status") as Node).call("clear")
	(_main.get("hud") as Node).call("show_near", &"", false)
	(_main.get("hud") as Node).call("_say", "", 0.0)
	# They come near by themselves.
	await _go(arrival)
	_part = part
	_shot = 0
	_every = int(_option("stills", "0"))


func _wants(part: String) -> bool:
	return part in _option("part", part).split(",")


## The blow of an enemy on the hero, without waiting for it to want to.
func _hurt(points: int) -> void:
	var from: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, randf_range(-0.6, 0.6))
	var hit: RefCounted = (load("res://scripts/hit.gd") as GDScript).new(points, -from, 0.0)
	_hero.set("_hurt_safe", 0)
	(_hero.get("hurtbox") as Node).set("invulnerable", false)
	(_hero.get("hurtbox") as Node).call("take", hit)


func _run() -> void:
	seed(5)
	root.get_node("Settings").set("volume", 100)
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	for child: Node in _main.get_children():
		if child.get_script() != null and child.get_script().get_global_name() == &"GroupTrial":
			_trial = child
	(_trial.get("_list") as Label).hide()
	_hero = _main.get("player") as Node3D
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 60
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label.offset_top = -270
	_label.add_theme_font_size_override(&"font_size", 40)
	_label.add_theme_constant_override(&"outline_size", 10)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(_label)
	root.add_child(layer)
	var algoz: bool = OS.get_cmdline_user_args().has("algoz")
	if algoz:
		_trial.call("take_class", 5)
	await _go(20)
	if OS.get_cmdline_user_args().has("fighter"):
		await _fighter()
		quit()
		return
	var guard: StringName = &"skill_2" if algoz else &"skill_3"
	var opener: StringName = &"spin" if algoz else &"skill_2"
	var closer: StringName = &"skill_3" if algoz else &"spin"
	if _wants("guard"):
		await _begin("guard", "O golpe acerta: Escudo para os dois", 1)
		await _tap(guard)
		await _go(110)
		_label.text = "O Escudo segura e racha"
		var full: int = (_hero.get("health") as Node).get("max_health")
		for blow: int in 3:
			_hurt(roundi(full * 0.045))
			await _go(34)
		_label.text = "Quebrou"
		_hurt(roundi(full * 0.045))
		await _go(80)
		await _begin("fade", "O tempo acaba", 1)
		await _tap(guard)
		await _go(390)
	if _wants("might"):
		await _begin("might", "Força: a arma e os braços incandescem", 1)
		(_hero.get("status") as Node).call("share", load("res://data/buffs/might.tres"))
		await _go(110)
		_label.text = "Os golpes deixam um rastro mais forte"
		for blow: int in 5:
			await _tap(&"attack")
			await _go(26)
		await _go(30)
		await _tap(closer)
		await _go(100)
		_label.text = "O tempo acaba"
		await _go(240)
	if _wants("haste"):
		await _begin("haste", "Pressa: o vento prende nas pernas", 0)
		var trial: Dictionary = _trial.get_script().get_script_constant_map()
		_trial.get("arena").get_node("Enemies").process_mode = Node.PROCESS_MODE_DISABLED
		(_hero.get("status") as Node).call("share", trial["HASTE"])
		await _go(80)
		_label.text = "Correr deixa vultos curtos"
		for way: StringName in [&"move_back", &"move_right", &"move_forward", &"move_left"]:
			Input.action_press(way)
			await _go(52)
			Input.action_release(way)
		_label.text = "O tempo acaba"
		await _go(120)
		_trial.get("arena").get_node("Enemies").process_mode = Node.PROCESS_MODE_INHERIT
	if _wants("mend"):
		await _begin("mend", "Cura: a vida entra no peito e a barra enche junto", 0)
		_trial.get("arena").get_node("Enemies").process_mode = Node.PROCESS_MODE_DISABLED
		_trial.call("_wound")
		await _go(45)
		var mend: Resource = _trial.get_script().get_script_constant_map()["MEND"]
		(_hero.get("status") as Node).call("share", mend)
		await _go(110)
		(_hero.get("status") as Node).call("share", mend)
		await _go(120)
		_trial.get("arena").get_node("Enemies").process_mode = Node.PROCESS_MODE_INHERIT
	if _wants("alone"):
		await _begin("alone", "Abrir e fechar sozinho", 0)
		await _tap(opener)
		await _go(100)
		await _tap(closer)
		await _go(100)
	if _wants("duo"):
		await _begin("duo", "O aliado abre, você fecha", int(_option("foes", "1")))
		(_trial.get("ally") as Node).call("open_now")
		await _go(74)
		await _tap(closer)
		await _go(100)
	if _wants("boss"):
		await _begin("boss", "No chefe: a coroa fica ao lado da vida", 2)
		await _go(60)
		await _tap(opener)
		await _go(110)
		await _tap(closer)
		await _go(90)
	quit()


func _fighter() -> void:
	_trial.call("take_class", 1)
	await _go(20)
	if _wants("stone"):
		await _begin("stone", "2. Pedrada: arranca o chão e deixa o inimigo exposto", 0, false, 30)
		await _tap(&"skill_2")
		await _go(170)
	if _wants("rush"):
		await _begin("rush", "3. Investida: leva todo mundo e dá Escudo ao grupo", 0)
		await _tap(&"skill_3")
		await _go(150)
	if _wants("cry"):
		await _begin("cry", "4. Grito de Guerra: Força e Pressa para o grupo", 0)
		await _tap(&"skill_4")
		await _go(190)
	if _wants("quake"):
		await _begin("quake", "1. Abalo: o chão quebrado dá Força a quem pisa nele", 0)
		var ally: Node3D = _trial.get("ally") as Node3D
		ally.global_position = _hero.global_position + Vector3(0.3, 0.0, 1.9)
		await _tap(&"spin")
		await _go(170)
	if _wants("all"):
		await _begin("all", "Tudo junto", 0)
		for action: StringName in [&"skill_2", &"skill_3", &"skill_4", &"spin"]:
			await _tap(action)
			await _go(105)
		for blow: int in 4:
			await _tap(&"attack")
			await _go(24)
		await _go(60)
