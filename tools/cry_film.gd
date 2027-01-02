extends SceneTree
## Films the last ability of a class (Grito de Guerra) through the camera of the game, then from a fixed camera: tools/small.sh --write-movie build/x.avi --fixed-fps 60 -s res://tools/cry_film.gd -- --group
## ticks: only says in which tick after the key the first enemy loses life, without and with Pressa.
## weigh: what it costs to the graphics card (BIG=1, without --write-movie nor --fixed-fps).

var _main: Node
var _hero: Node3D
var _trial: Node
var _eye: Camera3D
var _times: Array[float] = []


func _initialize() -> void:
	_run.call_deferred()


func _go(ticks: int) -> void:
	for i: int in ticks:
		paused = false
		(_main.get("camera_rig") as Node).set("_yaw", deg_to_rad(-90.0))
		await physics_frame


## class=3: another class, in the order of Session.CLASSES. Without it, the Lutador.
func _class_index() -> int:
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("class="):
			return int(word.trim_prefix("class="))
	return 1


func _life() -> int:
	var all: int = 0
	for enemy: Node in get_nodes_in_group(&"enemies"):
		all += (enemy.get("health") as Node).get("health")
	return all


func _cry(hasted: bool) -> void:
	_trial.set("foes", 0)
	_trial.set("foes_strike", false)
	_trial.call("_start")
	(_trial.get("ally") as Node).set("opens", false)
	(_hero.get("skill_ticks") as Array).fill(0)
	(_hero.get("status") as Node).call("clear")
	(_main.get("hud") as Node).call("show_near", &"", false)
	await _go(75)
	if hasted:
		(_hero.get("status") as Node).call("share", load("res://data/buffs/haste.tres"))
		await _go(2)
	var before: int = _life()
	for is_pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = &"skill_4"
		event.pressed = is_pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		if is_pressed:
			await _go(1)
	var told: bool = false
	for tick: int in 230:
		await _go(1)
		if not told and _life() < before:
			told = true
			print("first damage: tick ", tick, " haste ", hasted, " lost ", before - _life())


## What one cry costs to the graphics card, in the picture of the game.
func _weigh() -> void:
	Engine.max_fps = 120
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var view: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	await _cry(false)
	for turn: int in 3:
		_times.clear()
		var note: Callable = func() -> void: _times.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
		RenderingServer.frame_post_draw.connect(note)
		await _cry(false)
		RenderingServer.frame_post_draw.disconnect(note)
		_times.sort()
		print("gpu ms at %s: middle %.2f p95 %.2f p99 %.2f most %.2f frames %d" % [root.size, _times[_times.size() / 2], _times[int(_times.size() * 0.95)], _times[int(_times.size() * 0.99)], _times[-1], _times.size()])


func _run() -> void:
	seed(5)
	create_timer(60.0).timeout.connect(quit.bind(1))
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	for child: Node in _main.get_children():
		if child.get_script() != null and child.get_script().get_global_name() == &"GroupTrial":
			_trial = child
	(_trial.get("_list") as Label).hide()
	_hero = _main.get("player") as Node3D
	await _go(20)
	_trial.call("take_class", _class_index())
	await _go(20)
	var words: PackedStringArray = OS.get_cmdline_user_args()
	if words.has("weigh"):
		await _weigh()
		quit()
		return
	await _cry(false)
	if words.has("ticks"):
		await _cry(true)
	else:
		_eye = Camera3D.new()
		_eye.fov = 45.0
		root.add_child(_eye)
		_eye.look_at_from_position(_hero.global_position + Vector3(-6.0, 7.5, 9.5), _hero.global_position + Vector3(1.0, 0.6, 0.0))
		(_main.get("hud") as Node).set("visible", false)
		_eye.make_current()
		await _cry(false)
	quit()
