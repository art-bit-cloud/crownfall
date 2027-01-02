extends "res://tools/new_bodies.gd"
## Films one skin of armor: still, running, rolling, striking and with its abilities, with a camera that goes around it.
## Usage: tools/film.sh --write-movie build/vulto.avi -- shade_film algoz_wraith

var _turn: float = 0.5
var _far: float = 3.4


func _play_as(skin: GearSkin, home: Vector3) -> void:
	var player: Player = _main.player
	var hero: HeroClass = Session.find_class(String(skin.hero))
	Session.choose(hero)
	Session.wear_skin(ItemData.Slot.ARMOR, skin)
	player.become(hero)
	player.set_armed(true)
	_look(PI)
	player.global_position = home
	await _step(6)
	_camera.make_current()
	await _wait(200)
	_far = 4.6
	_look(0.0)
	await _step(80)
	_look(PI)
	await _step(80)
	for action: StringName in [&"dodge", &"attack", &"attack", &"attack"] + Array(Player.SKILLS):
		player.global_position = Vector3(clampf(player.global_position.x, -4.0, 4.0), player.global_position.y, clampf(player.global_position.z, -4.0, 4.0)) if action in Player.SKILLS else player.global_position
		Input.action_press(action)
		await _wait(2)
		Input.action_release(action)
		await _wait(26 if action == &"attack" else 60 if action == &"dodge" else 110)
	await _wait(30)


func _sheet(_skin: GearSkin) -> void:
	pass


func _process(delta: float) -> void:
	if _camera == null or not _camera.current:
		return
	_turn += delta * 0.45
	var feet: Vector3 = _main.player.global_position
	_camera.global_position = feet + Vector3(sin(_turn) * _far, 1.5, -cos(_turn) * _far)
	_camera.look_at(feet + Vector3.UP * 0.98)
