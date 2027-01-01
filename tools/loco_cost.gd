extends Node
## What each layer over the skeleton of a class costs in a frame, in microseconds of the processor: standing, running and in a turn.
## Usage: godot --headless --fixed-fps 60 --path . -s res://tools/play.gd -- loco_cost [class ...]

const TIMES: int = 300

var _hero: Player


func _ready() -> void:
	Settings.set_process_input(false)
	Session.reset()
	var arena: Arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	arena.spawns_waves = false
	get_tree().root.add_child.call_deferred(arena)
	await arena.ready
	_hero = arena.player
	arena.add_child(LongFloor.new())
	var names: PackedStringArray = OS.get_cmdline_user_args().slice(1)
	for id: String in names if not names.is_empty() else PackedStringArray(["warrior"]):
		_hero.become(load("res://data/classes/%s.tres" % id) as HeroClass)
		for part: Array in [["parado", "", 90], ["correndo", "move_forward", 90], ["virando", "move_right", 6]]:
			if part[0] != "virando":
				_hero.respawn(LongFloor.TOP + Vector3(0.0, 0.05, 0.0))
			for key: String in ["move_forward", "move_right"]:
				Input.action_release(key)
			if part[1] != "":
				Input.action_press(part[1])
			for i: int in part[2]:
				await get_tree().physics_frame
			await _hero.visual.skeleton().skeleton_updated
			_measure(id, part[0])
		Input.action_release("move_right")
	get_tree().quit()


func _measure(id: String, moment: String) -> void:
	var all: float = 0.0
	var line: String = ""
	for child: Node in _hero.visual.skeleton().get_children():
		if not child is SkeletonModifier3D or child.get_script() == null or not child.has_method("_process_modification_with_delta") or not child.active:
			continue
		var from: int = Time.get_ticks_usec()
		for i: int in TIMES:
			child._process_modification_with_delta(0.0001)
		var cost: float = float(Time.get_ticks_usec() - from) / TIMES
		all += cost
		line += " %s %.0f" % [(child.get_script() as Script).get_global_name(), cost]
	print("CUSTO %s %s: %.0f us |%s" % [id, moment, all, line])
