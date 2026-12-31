extends Node
## Writes how the hero turns and leans in each second tick: a run ahead, back, to the side, a roll and a stop.
## Usage: godot --headless --fixed-fps 60 --path . -s res://tools/play.gd -- turn_numbers [class=0]

var _main: Main


func _ready() -> void:
	Session.is_saving = false
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.starts_in_menu = false
	(_main.get_node("World/Arena") as Arena).spawns_waves = false
	add_child(_main)
	await _go([], 40, "")
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("class="):
			_main.player.become(Session.CLASSES[int(word.trim_prefix("class="))])
	_main.player.set_armed(true)
	await _go([], 30, "")
	await _go([&"move_forward"], 40, "ahead")
	await _go([&"move_back"], 60, "back")
	await _go([&"move_right"], 40, "side")
	await _go([&"move_right", &"dodge"], 2, "roll")
	await _go([&"move_right"], 45, "roll")
	await _go([], 40, "stop")
	get_tree().quit()


func _go(keys: Array, ticks: int, title: String) -> void:
	for key: StringName in [&"move_forward", &"move_back", &"move_right", &"dodge"]:
		if keys.has(key):
			Input.action_press(key)
		else:
			Input.action_release(key)
	for i: int in ticks:
		await get_tree().physics_frame
		var who: Player = _main.player
		if title != "" and i % 3 == 0:
			print("T %s %02d yaw %4.0f pitch %5.1f bank %5.1f speed %.1f %s" % [title, i, rad_to_deg(who.visual.rotation.y), rad_to_deg(who.visual.rotation.x),
					rad_to_deg(who.visual.rotation.z), Vector2(who.velocity.x, who.velocity.z).length(), who.visual.current_clip()])
