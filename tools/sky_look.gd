extends Node
## Photographs the fight of the hero against the dragon that flies, in the open world, with the aim locked.
## Usage: tools/film.sh -- sky_look --mundo [class=0] [skill=-1: the common blow]

const PLACE: Vector2 = Vector2(-2.0, 562.0)

var _main: Main


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	seed(11)
	var number: int = 0
	var skill: int = -1
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("class="):
			number = int(word.trim_prefix("class="))
		elif word.begins_with("skill="):
			skill = int(word.trim_prefix("skill="))
	DirAccess.make_dir_recursive_absolute("res://build/captures/sky")
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await get_tree().process_frame
	Session.choose(Session.CLASSES[number])
	await get_tree().process_frame
	var battles: Battles = _main.expedition.battles
	battles._wait = INF
	var from: Vector2 = PLACE + Vector2(0.0, -7.0)
	_main._put_hero(_main.field.ground_point(from.x, from.y) + Vector3.UP * 0.05, Vector3.BACK, true)
	await _wait(30)
	battles.start(PLACE, Battles.SIDES[6])
	await _wait(100)
	var dragon: Dragon = null
	for one: Variant in battles.bodies:
		if one is Dragon:
			dragon = one
	_main.player.health.setup(1000000)
	dragon.health.setup(10000000)
	dragon._limit = 1000000
	var tag: String = "%d_%d" % [number, skill]
	_shoot(tag + "_free")
	_main.player._lock(dragon)
	await _wait(90)
	var hero: HeroClass = _main.player.hero
	var before: int = dragon.health.health
	_main.player._start_attack(hero.combo[0] if skill < 0 else hero.skills()[skill], Vector3.ZERO)
	for i: int in 9:
		await _wait(8)
		_shoot("%s_%d" % [tag, i])
	await _wait(60)
	print("SKY_LOOK %s: the dragon lost %d" % [hero.id, before - dragon.health.health])
	get_tree().quit()


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame


func _shoot(title: String) -> void:
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/sky/%s.jpg" % title, 0.9)
