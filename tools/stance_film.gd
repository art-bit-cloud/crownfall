extends "res://tools/greatsword_film.gd"
## The pose with the sword up and the way in and out of it: from the side (left) and through the camera of the game (right).
## godot_console --path . --windowed --resolution 1920x1080 --write-movie out.avi --fixed-fps 60 -s res://tools/stance_film.gd -- "Homem" male helm|<hair> -1 wings_bone

const SKILLS: Array[StringName] = [&"spin", &"skill_2", &"skill_3", &"skill_4"]

var _says: Label
var _ahead: Vector3 = Vector3.LEFT


func _aim() -> void:
	if _hero == null:
		return
	var eye: Camera3D = _main.get("camera") as Camera3D
	_game.global_transform = eye.global_transform
	_game.fov = eye.fov
	var at: Vector3 = _hero.get_global_transform_interpolated().origin
	_front.fov = 34.0
	_front.look_at_from_position(at + _ahead.cross(Vector3.UP) * 7.4 + Vector3.UP * 1.5, at + Vector3.UP * 1.35 + _ahead * 0.3)


## The camera stays behind the hero while the button goes down.
func _go(ticks: int, yaw: float = 90.0 if _ahead == Vector3.LEFT else -90.0, push: float = 0.0) -> void:
	await super(ticks, yaw, push)


func _say(text: String) -> void:
	_says.text = text


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	seed(5)
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.get_node("World/Arena").set("spawns_waves", false)
	_main.set("starts_in_menu", false)
	root.add_child(_main)
	(_main.get_node("GUI") as CanvasLayer).visible = false
	_front = _view(0, 960)
	_game = _view(960, 960)
	root.disable_3d = true
	_title(args[0])
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 61
	_says = Label.new()
	_says.position = Vector2(24, 70)
	_says.add_theme_font_size_override(&"font_size", 34)
	_says.add_theme_constant_override(&"outline_size", 10)
	_says.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(_says)
	root.add_child(layer)
	process_frame.connect(_aim)
	_hero = _main.get("player") as Node3D
	_hero.global_position = START
	_hero.reset_physics_interpolation()
	var visual: Node3D = _hero.get("visual")
	visual.rotation.y = PI / 2.0
	await _go(20)
	var look: GDScript = load(_class_path(&"BodyLook"))
	visual.call("take_look", look.call("make", StringName(args[1]), &"short" if args[2] == "helm" else StringName(args[2]), args[2] == "helm"))
	visual.call("wear", int(args[3]))
	var session: Node = root.get_node("Session")
	for pair: Resource in session.get("GEAR").get("gear"):
		if String(pair.get("id")) == args[4]:
			visual.call("wear_wings", pair, &"warrior", false)
	if not _hero.get("is_armed"):
		_hero.call("_toggle_stance")
	await _go(20, 90.0, 0.4)
	_say("Parado")
	await _go(110, 90.0)
	_say("Primeiro golpe")
	await _tap(&"attack")
	await _go(75, 90.0)
	_say("Combo")
	for blow: int in 3:
		await _tap(&"attack")
		await _go(19 if blow < 2 else 85, 90.0)
	_say("Corrida")
	await _go(100, 90.0, 1.0)
	await _go(50, 90.0)
	_ahead = Vector3.RIGHT
	await _go(30, -90.0, 1.0)
	_say("Esquiva")
	await _tap(&"dodge")
	await _go(65, -90.0)
	_say("Dano forte")
	(_hero.get("hurtbox") as Node).call("take", (load(_class_path(&"Hit")) as GDScript).call("new", 1, Vector3.LEFT, 3.0, true))
	await _go(85, -90.0)
	for i: int in SKILLS.size():
		_say("Habilidade %d" % (i + 1))
		await _tap(SKILLS[i])
		await _go([75, 95, 125, 145][i], -90.0)
	quit()


func _class_path(title: StringName) -> String:
	for one: Dictionary in ProjectSettings.get_global_class_list():
		if one["class"] == title:
			return one["path"]
	return ""
