extends SceneTree
## Films a common enemy in the real map: each attack from the side, the guard, the roll and a real fight against a hero who plays alone.
## godot_console --path . --windowed --position 6000,200 --resolution 1280x720 --write-movie out.avi --fixed-fps 60 -s res://tools/beast_film.gd -- thief [only=attacks,guard,roll,fight] [way=0] [count=4]

const START: Vector3 = Vector3(0.0, 0.05, 18.0)
const NAMES: Dictionary[String, String] = {
	"attack_chop": "Machadada de cima", "attack_sweep": "Varrida", "attack_thrust": "Estocada", "attack_spin": "Giro", "attack_leap": "Salto com pancada",
	"attack_claw": "Garra", "attack_slam": "Pancada com os dois braços", "attack_bite": "Bote com mordida", "attack_grab": "Agarrão", "attack_vomit": "Vômito",
	"attack_charge": "Investida com os chifres", "attack_gore": "Chifrada", "attack_stomp": "Pisão", "attack_punch": "Soco", "attack_backhand": "Revés"}

## Not typed by class: a script of the main loop is compiled before the autoloads exist.
var _main: Node
var _arena: Node
var _hero: Node3D
var _eye: Camera3D
var _label: Label
var _kind: String = "thief"
var _words: PackedStringArray
var _pack: Array[Node3D] = []


func _initialize() -> void:
	_run.call_deferred()


func _word(key: String, usual: String) -> String:
	for word: String in _words:
		if word.begins_with(key + "="):
			return word.trim_prefix(key + "=")
	return usual


func _begin(part: String, title: String) -> bool:
	if not _word("only", part).split(",").has(part):
		return false
	_label.text = title
	for old: Node3D in _pack:
		if is_instance_valid(old):
			old.queue_free()
	_pack.clear()
	return true


func _go(ticks: int) -> void:
	for i: int in ticks:
		paused = false
		await physics_frame


func _spawn(where: Vector3, kind: String = "") -> Node3D:
	var enemy: Node3D = _arena.call("spawn_enemy", _arena.get("effects").call("ground", where + Vector3.UP * 0.5), load("res://scenes/enemies/%s.tscn" % (_kind if kind == "" else kind)))
	_pack.append(enemy)
	return enemy


func _place_hero(where: Vector3) -> void:
	_hero.global_position = _arena.get("effects").call("ground", where + Vector3.UP * 0.5)
	_hero.set("velocity", Vector3.ZERO)
	_hero.reset_physics_interpolation()


func _run() -> void:
	seed(5)
	_words = OS.get_cmdline_user_args()
	_kind = _words[0]
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_arena = _main.get_node("World/Arena")
	_arena.set("spawns_waves", false)
	_main.set("starts_in_menu", false)
	root.add_child(_main)
	(_main.get_node("GUI") as CanvasLayer).visible = false
	_eye = Camera3D.new()
	_eye.fov = 42.0
	_main.add_child(_eye)
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 60
	_label = Label.new()
	_label.position = Vector2(32, 20)
	_label.add_theme_font_size_override(&"font_size", 38)
	_label.add_theme_constant_override(&"outline_size", 10)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(_label)
	root.add_child(layer)
	_hero = _main.get("player") as Node3D
	if _word("class", "") != "":
		await _go(10)
		var session: Node = root.get_node("Session")
		var chosen: Resource = session.get("CLASSES")[int(_word("class", "0"))]
		session.call("choose", chosen)
		_hero.call("become", chosen)
	_hero.get("health").call("setup", 100000000)
	_place_hero(START + Vector3(-2.2, 0.0, 0.0))
	await _go(30)
	if _begin("attacks", ""):
		await _attacks()
	if _begin("guard", "Apara e contra-ataca"):
		await _guard()
	if _begin("pair", "Ataque em dupla: um agarra, o outro morde"):
		await _pair()
	if _begin("roll", "Rola para fora da habilidade"):
		await _roll()
	if _begin("fight", "Luta de verdade: bando com esqueletos, zumbis e Minotauros"):
		await _fight()
	quit()


## The hero stays where the attack ends, and takes it.
func _attacks() -> void:
	_eye.make_current()
	var attacks: Array = (load("res://data/enemies/%s.tres" % _kind) as Resource).get("attacks")
	for i: int in attacks.size():
		var attack: Resource = attacks[i]
		_label.text = "%d. %s" % [i + 1, NAMES.get(String(attack.get("animation")), attack.get("animation"))]
		var far: float = clampf(float(attack.get("max_range")) * 0.85, 1.5, 6.0)
		var start: Vector3 = START + Vector3(3.0 if far > 4.0 else 0.0, 0.0, 0.0)
		_place_hero(start + Vector3(-far, 0.0, 0.0))
		_eye.look_at_from_position(start + Vector3(-far * 0.5 - 0.6, 1.7, 5.0 + far * 0.35), start + Vector3(-far * 0.5, 0.95, 0.0))
		var enemy: Node3D = _spawn(start)
		enemy.set("_way", posmod(int(_word("way", "0")) + i, 3) if int(enemy.get("_way")) >= 0 else -1)
		(enemy.get("visual") as Node3D).rotation.y = PI / 2.0
		enemy.get("health").call("setup", 1000000)
		await _go(38)
		enemy.set("_slot_ticks", 0)
		enemy.set("_attack", attack)
		enemy.call("_face", Vector3.LEFT, TAU)
		enemy.call("_change_state", 3)
		await _go(int(attack.call("total_ticks")) + 6)
		enemy.queue_free()
		await _go(70 if bool(attack.get("heavy")) else 14)


func _guard() -> void:
	_eye.make_current()
	for time: int in 2:
		_place_hero(START + Vector3(-1.7, 0.0, 0.0))
		_eye.look_at_from_position(START + Vector3(-1.0, 1.7, 5.0 - time * 1.2), START + Vector3(-0.8, 0.95, 0.0))
		var enemy: Node3D = _spawn(START)
		enemy.set("_way", time if int(enemy.get("_way")) >= 0 else -1)
		enemy.get("health").call("setup", 1000000)
		await _go(40)
		enemy.call("_face", Vector3.LEFT, TAU)
		enemy.call("_change_state", 10)
		await _go(6)
		(_hero.get("visual") as Node3D).rotation.y = -PI / 2.0
		_press(&"attack")
		await _go(12)
		_release()
		await _go(90)
		enemy.queue_free()
		await _go(10)


## The first one closes the hands and the other one comes from the side. The second time there is nobody else.
func _pair() -> void:
	_eye.make_current()
	for time: int in int(_word("times", "2")):
		load("res://scenes/enemies/grapple.gd").call("forget")
		if time == 1:
			_label.text = "Sozinho, agarra e morde mais fraco"
		_place_hero(START + Vector3(-1.6, 0.0, 0.0))
		(_hero.get("visual") as Node3D).rotation.y = -PI / 2.0
		_eye.look_at_from_position(START + Vector3(-1.9, 1.8, 4.6), START + Vector3(-1.9, 1.0, 0.0))
		var enemy: Node3D = _spawn(START)
		if time == 0:
			_spawn(START + Vector3(-3.2, 0.0, -2.6)).set("_slot_ticks", 0)
		for one: Node3D in _pack:
			if is_instance_valid(one):
				one.get("health").call("setup", 1000000)
		await _go(44)
		for attack: Resource in (load("res://data/enemies/%s.tres" % _kind) as Resource).get("attacks"):
			if String(attack.get("animation")) == "attack_grab":
				enemy.set("_attack", attack)
		enemy.call("_face", Vector3.LEFT, TAU)
		enemy.call("_change_state", 3)
		await _go(230)
		for one: Node3D in _pack:
			if is_instance_valid(one):
				one.queue_free()
		_pack.clear()
		await _go(10)


func _roll() -> void:
	_eye.make_current()
	for time: int in 2:
		_place_hero(START + Vector3(-2.0, 0.0, 0.0))
		_eye.look_at_from_position(START + Vector3(-4.6, 2.4, 3.2), START + Vector3(-0.4, 0.8, 0.0))
		var enemy: Node3D = _spawn(START)
		enemy.set("_way", 2 - time if int(enemy.get("_way")) >= 0 else -1)
		enemy.get("health").call("setup", 1000000)
		await _go(40)
		(_hero.get("visual") as Node3D).rotation.y = -PI / 2.0
		_hero.set("spin_ticks", 0)
		_press(&"spin")
		await _go(5)
		enemy.call("_roll_away")
		await _go(70)
		_release()
		enemy.queue_free()
		await _go(10)


func _fight() -> void:
	(_main.get("camera_rig") as Node).find_children("*", "Camera3D", true, false)[0].call("make_current")
	_place_hero(START)
	var count: int = int(_word("count", "4"))
	for i: int in count:
		load("res://scenes/enemies/grapple.gd").call("forget")
		var kind: String = ["minotaur", "zombie", "thief", "zombie", "ember", "minotaur", "thief"][i % 7] if _kind == "mix" else _kind
		_spawn(START + Vector3(0.0, 0.0, -6.0).rotated(Vector3.UP, (i - (count - 1) * 0.5) * 0.24), kind)
	for i: int in int(_word("ticks", "1500")):
		_hero.get("health").call("heal", 100000000) if _hero.get("health").has_method("heal") else _hero.get("health").call("setup", 100000000)
		if get_nodes_in_group(&"enemies").is_empty():
			break
		_play(i)
		await _go(1)
	_release()
	await _go(60)


## Closes in, strikes, uses an ability now and then and leaves some of the warnings.
func _play(tick: int) -> void:
	_release()
	if not bool(_hero.call("has_lock")) and tick % 6 == 0:
		_press(&"lock")
	var nearest: Node3D = null
	for enemy: Node3D in get_nodes_in_group(&"enemies"):
		if nearest == null or enemy.position.distance_to(_hero.position) < nearest.position.distance_to(_hero.position):
			nearest = enemy
	var way: Vector3 = nearest.position - _hero.position
	if int(nearest.get("state")) == 3 and int(nearest.get("_state_ticks")) == 26 and randf() < 0.6:
		_press(&"dodge")
		way = -way
	elif tick % 170 == 169:
		_press(&"spin")
	elif way.length() < 3.0:
		Input.action_press(&"attack")
	if way.length() > 1.8:
		way = way.rotated(Vector3.UP, -float(_main.get("camera_rig").call("get_view_yaw")))
		var push: Vector2 = Vector2(way.x, way.z).normalized()
		Input.action_press(&"move_right" if push.x > 0.0 else &"move_left", absf(push.x))
		Input.action_press(&"move_back" if push.y > 0.0 else &"move_forward", absf(push.y))


func _press(action: StringName) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _release() -> void:
	for action: StringName in [&"attack", &"spin", &"dodge", &"move_left", &"move_right", &"move_forward", &"move_back"]:
		Input.action_release(action)
