extends "res://tools/skill_film.gd"
## The abilities of the Necromante that leave the ground, and his dodge, against enemies that fight.
## godot_console --path . --windowed --resolution 1920x1080 --write-movie out.avi --fixed-fps 60 -s res://tools/rites_film.gd -- "" class=4 one [part=2]

func _one() -> void:
	var part: int = 0
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("part="):
			part = int(word.trim_prefix("part="))
	if part in [0, 2]:
		_label.text = "2  Cortejo"
		await _enemies(3, 5.0)
		await _cast(&"skill_2", 260)
		_label.text = "2  Cortejo de novo: eles correm e explodem"
		await _enemies(3, 5.0)
		(_hero.get("skill_ticks") as Array).fill(0)
		await _tap(&"skill_2")
		await _go(150)
	if part in [0, 3]:
		_label.text = "3  Espinhaço"
		for turn: int in 2:
			_side = 1.0 if turn == 0 else -1.0
			await _enemies(3, 5.0)
			await _cast(&"skill_3", 200)
	if part in [0, 4]:
		_label.text = "4  O Rei Enterrado"
		for turn: int in 2:
			_side = 1.0 if turn == 0 else -1.0
			await _enemies(3, 5.0)
			await _cast(&"skill_4", 230)
	if part in [0, 5]:
		_label.text = "Esquiva"
		for turn: int in 3:
			_side = 1.0 if turn == 0 else -1.0
			await _enemies(1, 5.0)
			await _go(20)
			var key: StringName = [&"move_forward", &"move_right", &"move_left"][turn]
			Input.action_press(key)
			await _tap(&"dodge")
			await _go(20)
			Input.action_release(key)
			await _go(70)


func _cast(key: StringName, ticks: int) -> void:
	(_hero.get("skill_ticks") as Array).fill(0)
	await _go(10)
	await _tap(key)
	await _go(ticks)
