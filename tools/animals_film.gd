extends Node
## The hero hunts the game of the open world with the camera of the game: a stag that runs, two boars, a pack of wolves.
## Usage: godot --path . --windowed --position 6000,200 --resolution 1280x720 --fixed-fps 60 [--write-movie build/films/animals.avi] -s res://tools/play.gd -- animals_film --mundo --film [act=stag,boar,wolf] [every=ticks of a picture] [meal]
## With the word meal, only how they eat, from near; with far too, from where the camera of the game sees them.

const ACTS: Dictionary[String, int] = {"stag": 0, "boar": 1, "wolf": 2}
## Pictures from the side before the hero comes in, in ticks.
const WATCHED: int = 260
const MEAL: int = 420

var _main: Main
var _world: OpenWorld
var _herds: Herds
var _eye: Camera3D = Camera3D.new()
var _every: int = 0
var _is_meal: bool = false
var _is_far: bool = false
var _act: String = ""
var _tick: int = 0


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	seed(7)
	var acts: PackedStringArray = ACTS.keys()
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("act="):
			acts = word.trim_prefix("act=").split(",")
		elif word.begins_with("every="):
			_every = int(word.trim_prefix("every="))
		elif word == "meal":
			_is_meal = true
		elif word == "far":
			_is_far = true
	DirAccess.make_dir_recursive_absolute("res://build/captures/animals")
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await get_tree().process_frame
	_world = _main.field
	_herds = _main.expedition.herds
	_main.expedition.beaten.fill(true)
	_main.is_playing = false
	_main._update_mouse()
	_eye.fov = 46.0
	_eye.far = Main.FIELD_SIGHT
	add_child(_eye)
	for act: String in acts:
		_act = act
		_tick = 0
		if _is_meal:
			await _dine(ACTS[act])
		else:
			await _hunt(ACTS[act])
	print("ANIMALS_FILM done")
	get_tree().quit()


func _physics_process(_delta: float) -> void:
	_tick += 1
	if _every > 0 and _act != "" and _tick % _every == 0:
		get_viewport().get_texture().get_image().save_jpg("res://build/captures/animals/%s_%04d.jpg" % [_act, _tick], 0.9)


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame


func _hunt(index: int) -> void:
	_herds.gather()
	_herds.set_physics_process(false)
	var home: Vector2 = Herds.PLACES[index][0]
	# from the side of the road
	var from: Vector2 = home + (Vector2(0.0, home.y) - home).normalized() * 46.0
	_world.prepare(home)
	_main._put_hero(_world.ground_point(from.x, from.y) + Vector3.UP * 0.05, _way(from, home), true)
	await _wait(10)
	_herds._raise(index)
	var near: Vector2 = home + (from - home).normalized().rotated(0.7) * 9.5
	_eye.look_at_from_position(_world.ground_point(near.x, near.y) + Vector3.UP * 1.7, _world.ground_point(home.x, home.y) + Vector3.UP * 0.8)
	_eye.make_current()
	_main.hud.visible = false
	await _wait(WATCHED)
	_main.hud.visible = true
	_main.camera.make_current()
	var start: Vector2 = home + (from - home).normalized() * 17.0
	_main._put_hero(_world.ground_point(start.x, start.y) + Vector3.UP * 0.05, _way(start, home), true)
	await _wait(20)
	for blow: int in 60:
		var prey: Animal = _nearest(index)
		if prey == null or _tick > 60 * 32:
			break
		_main.player.health.heal(100000)
		await _chase(prey)
		Input.action_press(&"attack")
		await _wait(6)
		Input.action_release(&"attack")
		await _wait(24)
	await _wait(150)


## One of the herd eats in front of the camera, seen from its side.
func _dine(index: int) -> void:
	_herds.gather()
	_herds.set_physics_process(false)
	var home: Vector2 = Herds.PLACES[index][0]
	var from: Vector2 = home + (Vector2(0.0, home.y) - home).normalized() * 40.0
	_world.prepare(home)
	_main._put_hero(_world.ground_point(from.x, from.y) + Vector3.UP * 0.05, _way(from, home), true)
	await _wait(10)
	_herds._raise(index)
	var star: Animal = _herds.herds[index][0]
	var meal: Carcass = _herds.carcasses[index]
	if meal != null:
		# the same side for every film
		meal.lay(_world, home, 0.5)
		for i: int in _herds.herds[index].size():
			var one: Animal = _herds.herds[index][i]
			one.global_position = meal.seat(i) + Vector3.UP * 0.1
			one.dine(meal, i)
	for one: Animal in _herds.herds[index]:
		one._eats = true
		one._calm_ticks = 100000
	if meal == null:
		star.visual.rotation.y = 0.0
	_eye.fov = 40.0
	_eye.look_at_from_position(star.global_position + Vector3(2.7, 1.15, -1.7), star.global_position + Vector3(0.0, 0.55, -0.55))
	if meal != null:
		_eye.look_at_from_position(meal.to_global(Vector3(1.9, 1.9, 2.7)), meal.to_global(Vector3(-0.15, 0.35, -0.05)))
	if _is_far:
		_eye.fov = _main.camera.fov
		_eye.look_at_from_position(_world.ground_point(home.x + 9.0, home.y + 17.0) + Vector3.UP * 2.6, star.global_position + Vector3.UP * 0.6)
	_eye.make_current()
	_main.hud.visible = false
	await _wait(MEAL)


func _way(from: Vector2, to: Vector2) -> Vector3:
	return Vector3(to.x - from.x, 0.0, to.y - from.y).normalized()


func _nearest(index: int) -> Animal:
	var best: Animal = null
	for one: Variant in _herds.herds[index]:
		if Herds._lives(one) and (best == null or _far(one) < _far(best)):
			best = one
	return best


func _far(one: Animal) -> float:
	return one.global_position.distance_to(_main.player.global_position)


func _chase(prey: Animal) -> void:
	for i: int in 60 * 6:
		if not Herds._lives(prey):
			break
		var way: Vector3 = prey.global_position - _main.player.global_position
		way.y = 0.0
		_main.camera_rig._yaw += clampf(angle_difference(_main.camera_rig._yaw, ViewMath.facing_yaw(way.normalized())), -0.06, 0.06)
		if way.length() < 2.3:
			break
		Input.action_press(&"move_forward")
		await get_tree().physics_frame
	Input.action_release(&"move_forward")
