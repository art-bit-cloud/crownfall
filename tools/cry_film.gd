extends SceneTree
## Films Grito de Guerra through the camera of the game, then from a fixed camera: tools/small.sh --write-movie build/x.avi --fixed-fps 60 -s res://tools/cry_film.gd -- --group
## ticks: only says in which tick after the key the first enemy loses life, without and with Pressa.

var _main: Node
var _hero: Node3D
var _trial: Node
var _eye: Camera3D
var _wide: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _go(ticks: int) -> void:
	for i: int in ticks:
		paused = false
		(_main.get("camera_rig") as Node).set("_yaw", deg_to_rad(-90.0))
		await physics_frame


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
	for tick: int in 260:
		await _go(1)
		if not told and _life() < before:
			told = true
			print("first damage: tick ", tick, " haste ", hasted, " lost ", before - _life())


func _run() -> void:
	seed(5)
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	for child: Node in _main.get_children():
		if child.get_script() != null and child.get_script().get_global_name() == &"GroupTrial":
			_trial = child
	(_trial.get("_list") as Label).hide()
	_hero = _main.get("player") as Node3D
	await _go(20)
	_trial.call("take_class", 1)
	await _go(20)
	var words: PackedStringArray = OS.get_cmdline_user_args()
	await _cry(false)
	if words.has("ticks"):
		await _cry(true)
	else:
		_eye = Camera3D.new()
		_eye.fov = 45.0
		root.add_child(_eye)
		_eye.look_at_from_position(_hero.global_position + Vector3(-6.0, 7.5, 9.5), _hero.global_position + Vector3(1.0, 0.6, 0.0))
		(_main.get("hud") as CanvasLayer).hide()
		_eye.make_current()
		await _cry(false)
	quit()
