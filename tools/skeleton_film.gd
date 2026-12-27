extends SceneTree
## Films the common skeletons in the real map: standing together, walking past, each blow close up, a whole fight, blows taken and the fall.
## godot_console --path . --windowed --resolution 1280x720 --write-movie out.avi --fixed-fps 60 -s res://tools/skeleton_film.gd -- "ANTES" [thief|ember] [stills] [only=blows] [out=folder of build]
## stills: a picture each 4 ticks in build/captures/sk_<part>_*.png.

const START: Vector3 = Vector3(0.0, 0.05, 18.0)

## Not typed by class: a script of the main loop is compiled before the autoloads exist.
const FIGHT: Vector3 = Vector3(-30.5, 2.6, 2.5)

var _main: Node
var _arena: Node
var _hero: Node3D
var _eye: Camera3D
var _label: Label
var _pack: Array[Node3D] = []
var _tag: String
var _part: String = ""
var _shot: int = 0
var _tick: int = 0
var _is_stills: bool = false
var _kind: String = "thief"
var _look: Callable
var _yaw: float = deg_to_rad(-90.0)
var _speed: float
var _blows: int = 6
var _first_way: int = 0
var _out: String = "res://build/captures"


func _initialize() -> void:
	_run.call_deferred()


## The seed with which the next choice of an enemy is this blow.
func _seed_of(blow: int) -> int:
	for number: int in 1000:
		seed(number)
		if randi() % 4 == blow:
			return number
	return 0


func _go(ticks: int) -> void:
	for i: int in ticks:
		paused = false
		(_main.get("camera_rig") as Node).set("_yaw", _yaw)
		if _look.is_valid():
			_look.call()
		await physics_frame
		_tick += 1
		if _is_stills and _tick % 4 == 0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/sk_%s_%03d.png" % [_out, _part, _shot])
			_shot += 1


func _begin(part: String, title: String) -> bool:
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("only=") and not option.trim_prefix("only=").split(",").has(part):
			return false
	_part = part
	_shot = 0
	_tick = 0
	_label.text = (_tag + ": " + title) if _tag != "" else title
	for old: Node3D in _pack:
		if is_instance_valid(old):
			old.queue_free()
	_pack.clear()
	return true


func _spawn(offset: Vector3, yaw: float) -> Node3D:
	var enemy: Node3D = _arena.call("spawn_enemy", _arena.get("effects").call("ground", START + offset + Vector3.UP * 0.3), load("res://scenes/enemies/%s.tscn" % _kind))
	(enemy.get("visual") as Node3D).rotation.y = yaw
	_pack.append(enemy)
	return enemy


## Stands or walks without thinking: the film says what it does.
func _tame(enemy: Node3D) -> void:
	enemy.set_physics_process(false)
	(enemy.get("visual") as Node3D).position.y = 0.0


func _from(eye: Vector3, at: Vector3) -> void:
	_eye.look_at_from_position(START + eye, START + at)


func _run() -> void:
	seed(7)
	var words: PackedStringArray = OS.get_cmdline_user_args()
	_tag = words[0]
	_is_stills = words.has("stills")
	if words.has("ember"):
		_kind = "ember"
	_speed = (load("res://data/enemies/%s.tres" % _kind) as Resource).get("speed")
	for word: String in words:
		if word.begins_with("blows="):
			_blows = int(word.trim_prefix("blows="))
		if word.begins_with("way="):
			_first_way = int(word.trim_prefix("way="))
		if word.begins_with("out="):
			_out = "res://build/" + word.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(_out)
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_arena = _main.get_node("World/Arena")
	_arena.set("spawns_waves", false)
	_main.set("starts_in_menu", false)
	root.add_child(_main)
	(_main.get_node("GUI") as CanvasLayer).visible = false
	_eye = Camera3D.new()
	_eye.fov = 40.0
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
	_hero.get("health").call("setup", 100000000)
	_hero.global_position = START + Vector3(-14.0, 0.0, 0.0)
	_hero.reset_physics_interpolation()
	await _go(30)
	_eye.make_current()
	if _begin("idle", "parados"):
		for i: int in 5:
			_tame(_spawn(Vector3(absf(i - 2.0) * 0.5, 0.0, (i - 2) * 1.35), PI / 2.0))
		_from(Vector3(-6.4, 1.7, 1.6), Vector3(0.6, 0.85, 0.0))
		await _go(240)
	if _begin("walk", "andando"):
		for i: int in 4:
			_tame(_spawn(Vector3(5.0 + i * 1.5, 0.0, 1.0 - (i % 2) * 1.5), PI / 2.0))
		await _go(2)
		for enemy: Node3D in _pack:
			enemy.call("_change_state", 1)
		for i: int in 170:
			for enemy: Node3D in _pack:
				enemy.position.x -= float(enemy.get("data").get("speed")) / 60.0
				if enemy.has_method("_roam"):
					enemy.set("velocity", Vector3(-float(enemy.get("data").get("speed")), 0.0, 0.0))
					enemy.call("_roam")
			_from(Vector3(5.6 - i * 4.0 / 60.0, 1.5, 6.6), Vector3(7.0 - i * 4.0 / 60.0, 0.9, 0.0))
			await _go(1)
	if _begin("blows", "golpes"):
		var enemy: Node3D = _spawn(Vector3.ZERO, PI / 2.0)
		_tame(enemy)
		_from(Vector3(-2.6, 1.5, 3.6), Vector3(-0.4, 1.0, 0.0))
		await _go(20)
		for i: int in _blows:
			enemy.set("_attack", enemy.get("data").get("attacks")[0])
			if enemy.get("_way") != null:
				# All of them in order, and the way changes in the middle.
				enemy.set("_way", _first_way + i / 4)
				enemy.set("_last_blow", -1)
				seed(_seed_of(i % 4))
			enemy.call("_change_state", 3)
			await _go(int(enemy.get("_attack").call("total_ticks")))
			enemy.call("_change_state", 1)
			if enemy.get("_way") != null and enemy.get("_way") >= 0:
				enemy.call("_stand", 0.2)
			else:
				enemy.get("visual").call("play", &"idle")
			if enemy.get("_warning") != null:
				enemy.get("_warning").queue_free()
				enemy.set("_warning", null)
			await _go(16)
	if _begin("hurt", "levando dano e morrendo"):
		_from(Vector3(-2.6, 1.7, 5.4), Vector3(0.6, 0.8, 0.0))
		for i: int in 3:
			_spawn(Vector3(0.0, 0.0, (i - 1) * 1.6), PI / 2.0)
			_pack[i].get("data").set("speed", 0.0)
		await _go(50)
		for blow: int in 3:
			for enemy: Node3D in _pack:
				if is_instance_valid(enemy):
					var hit: Object = load("res://scripts/hit.gd").new(1 if blow < 2 else 1000000, Vector3.RIGHT, 3.0)
					enemy.get("hurtbox").call("take", hit)
			await _go(45 if blow < 2 else 130)
	(load("res://data/enemies/%s.tres" % _kind) as Resource).set("speed", _speed)
	if _begin("fight", "bando cercando e atacando"):
		_yaw = deg_to_rad(-90.0)
		_hero.global_position = FIGHT
		_hero.reset_physics_interpolation()
		_eye.look_at_from_position(FIGHT + Vector3(-3.4, 0.4, 3.4), FIGHT + Vector3(1.0, -1.7, -0.2))
		_look = func() -> void: _hero.get("health").call("setup", 100000000)
		for i: int in 5:
			_spawn(FIGHT - START + Vector3(6.5, 0.0, 0.0).rotated(Vector3.UP, (i - 2) * 0.4), PI / 2.0)
		await _go(280)
		await _go(280)
		# Everybody goes down and gets up again.
		_label.text = (_tag + ": " if _tag != "" else "") + "caindo e levantando"
		for enemy: Node3D in _pack:
			enemy.get_node(^"ImpactReceiver").set("poise", 0.1)
			var hit: Object = load("res://scripts/hit.gd").new(1, (enemy.global_position - _hero.global_position).normalized(), 3.0, false, false, true)
			enemy.get("hurtbox").call("take", hit)
		await _go(330)
	quit()
