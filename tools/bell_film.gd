extends "res://tools/skill_film.gd"
## The four abilities of the Sineira with an ally by her side.
## godot_console --path . --windowed --resolution 1920x1080 --write-movie out.avi --fixed-fps 60 -s res://tools/bell_film.gd -- "" class=6 one [part=2]

var _ally: Node3D


func _one() -> void:
	var part: int = 0
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("part="):
			part = int(word.trim_prefix("part="))
	var arena: Node = _main.get_node("World/Arena")
	_ally = (load("res://scenes/group/ally_hero.gd") as GDScript).call("make", root.get_node("Session").get("CLASSES")[0], _hero, _hero.get("effects"))
	_ally.set("opens", false)
	_ally.position = START + Vector3(0.0, 0.0, 2.3)
	arena.add_child(_ally)
	if part in [0, 1]:
		_label.text = "Q  Badalada"
		for turn: int in 2:
			_side = 1.0 if turn == 0 else -1.0
			await _enemies(3, 5.0)
			await _cast(&"spin", 130)
	if part in [0, 2]:
		_side = 1.0
		_label.text = "E  Manto de Bronze"
		await _enemies(3, 3.4)
		await _cast(&"skill_2", 110)
		_label.text = "E  Manto de Bronze: segura os golpes, racha e estoura"
		for blow: int in 4:
			_wound(_hero, 0.07)
			await _go(32)
		await _go(60)
	if part in [0, 3]:
		_side = 1.0
		_label.text = "F  Vigília: cura quem fica dentro"
		await _enemies(0, 5.0)
		_clean()
		for one: Node in [_hero, _ally]:
			_leave(one, 0.4)
		await _cast(&"skill_3", 600)
	if part in [0, 4]:
		_side = 1.0
		_label.text = "R  Último Toque: o caído levanta"
		_clean()
		await _enemies(3, 5.0)
		_ally.set("_hurt_safe", 0)
		_wound(_ally, 3.0)
		await _go(70)
		await _cast(&"skill_4", 110)
		_label.text = "R  Último Toque: ninguém morre por 5 segundos"
		for blow: int in 3:
			_wound(_hero, 2.0)
			await _go(50)
		await _go(130)


func _clean() -> void:
	for one: Node in [_hero, _ally]:
		(one.get("status") as Node).call("clear")


func _leave(who: Node, part: float) -> void:
	var health: Node = who.get("health")
	health.set("health", roundi(health.get("max_health") * part))
	health.emit_signal("changed", health.get("health"), health.get("max_health"))


## A blow on a hero, without waiting for an enemy to want to.
func _wound(who: Node, part: float) -> void:
	var from: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, randf_range(-0.6, 0.6))
	var hit: RefCounted = (load("res://scripts/hit.gd") as GDScript).new(roundi((who.get("health") as Node).get("max_health") * part), -from, 0.0)
	who.set("_hurt_safe", 0)
	(who.get("hurtbox") as Node).set("invulnerable", false)
	(who.get("hurtbox") as Node).call("take", hit)


func _cast(key: StringName, ticks: int) -> void:
	(_hero.get("skill_ticks") as Array).fill(0)
	await _go(10)
	await _tap(key)
	await _go(ticks)
