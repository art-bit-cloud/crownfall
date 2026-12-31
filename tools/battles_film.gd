extends Node
## A battle of the open world, seen from the side and then with the hero in it. With "measure" it only times the pictures, before and during.
## Usage: godot --path . --windowed --position 6000,200 --resolution 1280x720 --fixed-fps 60 [--write-movie build/films/battles.avi] -s res://tools/play.gd -- battles_film --mundo [kind=0] [every=ticks of a picture]
## To measure: without --fixed-fps, with --disable-vsync --max-fps 0 --resolution 1920x1080, and "measure" at the end.
## "herds" puts three wolves at a carcass, three stags and two boars around the battle too: the most that stand at once.

const PLACE: Vector2 = Vector2(-2.0, 562.0)
const WATCHED: int = 900
const TIMED: float = 9.0

var _main: Main
var _world: OpenWorld
var _battles: Battles
var _eye: Camera3D = Camera3D.new()
var _every: int = 0
var _kind: int = 0
## Seen from the side for this long. With "watch=" the hero does not come in.
var _watched: int = WATCHED
var _only_watches: bool = false
## With "near" the camera goes with the first of them.
var _is_near: bool = false
var _tick: int = 0
var _rolls: bool = false


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	seed(11)
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("every="):
			_every = int(word.trim_prefix("every="))
		elif word.begins_with("kind="):
			_kind = int(word.trim_prefix("kind="))
		elif word == "near":
			_is_near = true
		elif word.begins_with("watch="):
			_watched = int(word.trim_prefix("watch="))
			_only_watches = true
	DirAccess.make_dir_recursive_absolute("res://build/captures/battles")
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await get_tree().process_frame
	_world = _main.field
	_battles = _main.expedition.battles
	_battles._wait = INF
	_main.is_playing = false
	_main._update_mouse()
	_eye.fov = 50.0
	_eye.far = Main.FIELD_SIGHT
	add_child(_eye)
	if OS.get_cmdline_user_args().has("measure"):
		await _measure()
	else:
		await _film()
	print("BATTLES_FILM done")
	get_tree().quit()


func _physics_process(_delta: float) -> void:
	if not _rolls:
		return
	_tick += 1
	if _is_near:
		_go_with()
	if _every > 0 and _tick % _every == 0:
		get_viewport().get_texture().get_image().save_jpg("res://build/captures/battles/%d_%04d.jpg" % [_kind, _tick], 0.9)


## From the front and the side, not far.
func _go_with() -> void:
	if _battles.bodies.is_empty() or not Battles._lives(_battles.bodies[0]):
		return
	var one: Enemy = _battles.bodies[0]
	var look: Vector3 = one.global_position + Vector3.UP * 1.5
	var place: Vector3 = one.global_position + Vector3(5.0, 0.0, -8.0)
	place.y = maxf(_world.ground_point(place.x, place.z).y + 1.5, one.global_position.y - 1.5)
	_eye.global_position = _eye.global_position.lerp(place, 0.06)
	_eye.look_at(look)


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame


func _put(at: Vector2) -> void:
	_main._put_hero(_world.ground_point(at.x, at.y) + Vector3.UP * 0.05, Vector3(PLACE.x - at.x, 0.0, PLACE.y - at.y).normalized(), true)


func _film() -> void:
	_put(PLACE + Vector2(0.0, -21.0))
	await _wait(30)
	_battles.start(PLACE, Battles.SIDES[_kind])
	# who flies needs a wider view
	var is_high: bool = Battles.SIDES[_kind][0].has(Arena.DRAGON)
	var from: Vector2 = PLACE + (Vector2(6.0, -14.5) if is_high else Vector2(5.0, -10.5))
	_eye.fov = 66.0 if is_high else 50.0
	_eye.look_at_from_position(_world.ground_point(from.x, from.y) + Vector3.UP * (1.8 if is_high else 2.3), _world.ground_point(PLACE.x, PLACE.y) + Vector3.UP * (4.2 if is_high else 0.9))
	_eye.make_current()
	_main.hud.visible = false
	await _wait(20)
	_rolls = true
	await _wait(_watched)
	if _only_watches:
		return
	_main.hud.visible = true
	_main.camera.make_current()
	for blow: int in 26:
		var prey: Enemy = _nearest()
		if prey == null:
			break
		_main.player.health.heal(100000)
		await _chase(prey)
		Input.action_press(&"attack")
		await _wait(6)
		Input.action_release(&"attack")
		await _wait(22)
	await _wait(60)
	if _battles.bodies.any(func(one: Variant) -> bool: return Battles._lives(one) and (one as Enemy).is_friend()):
		await _film_thanks()


## The mages won: what is left of the others falls, and the hero stays there to hear them.
func _film_thanks() -> void:
	for one: Variant in _battles.bodies:
		if Battles._lives(one) and not (one as Enemy).is_friend():
			(one as Enemy).perish()
	for i: int in 660:
		await get_tree().physics_frame
		for one: Variant in _battles.bodies:
			if Battles._lives(one):
				var way: Vector3 = (one as Enemy).global_position - _main.player.global_position
				_main.camera_rig._yaw += clampf(angle_difference(_main.camera_rig._yaw, ViewMath.facing_yaw((way * Vector3(1.0, 0.0, 1.0)).normalized())), -0.05, 0.05)
				break


func _nearest() -> Enemy:
	var best: Enemy = null
	for one: Variant in _battles.bodies:
		if Battles._lives(one) and not (one as Enemy).is_friend() and (best == null or _far(one) < _far(best)):
			best = one
	return best


func _far(one: Enemy) -> float:
	return one.global_position.distance_to(_main.player.global_position)


func _chase(prey: Enemy) -> void:
	for i: int in 60 * 6:
		if not Battles._lives(prey):
			break
		var way: Vector3 = prey.global_position - _main.player.global_position
		way.y = 0.0
		_main.camera_rig._yaw += clampf(angle_difference(_main.camera_rig._yaw, ViewMath.facing_yaw(way.normalized())), -0.06, 0.06)
		if way.length() < 2.3:
			break
		Input.action_press(&"move_forward")
		await get_tree().physics_frame
	Input.action_release(&"move_forward")


## The same view with nobody, with the biggest battle, and the moment when the bodies come.
func _measure() -> void:
	_put(PLACE + Vector2(0.0, -14.0))
	await get_tree().create_timer(6.0).timeout
	await _time("empty")
	if OS.get_cmdline_user_args().has("herds"):
		_call_herds()
		await get_tree().create_timer(1.0).timeout
		await _time("herds")
	_battles.start(PLACE, Battles.SIDES[_kind])
	await _time("battle")
	_battles.finish()
	_battles._wait = INF
	await get_tree().create_timer(1.0).timeout
	_battles.start(PLACE, Battles.SIDES[_kind])
	await _time("again")


## In sight of the hero, beyond the battle.
func _call_herds() -> void:
	var kinds: Array[PackedScene] = [Herds.WOLF, Herds.WOLF, Herds.WOLF, Herds.STAG, Herds.STAG, Herds.STAG, Herds.BOAR, Herds.BOAR]
	var meal: Carcass = Carcass.new()
	add_child(meal)
	meal.lay(_world, PLACE + Vector2(-16.0, 16.0), 0.0)
	for i: int in kinds.size():
		var at: Vector2 = PLACE + Vector2(-8.0 + 4.0 * (i - 3), 20.0)
		if i < 3:
			var seat: Vector3 = _world.to_local(meal.seat(i))
			at = Vector2(seat.x, seat.z)
		var one: Animal = _main.arena.spawn_enemy(_main.arena.to_local(_world.ground_point(at.x, at.y)) + Vector3.UP * 0.05, kinds[i]) as Animal
		if one != null and i < 3:
			one.dine(meal, i)


func _time(title: String) -> void:
	var spent: PackedFloat32Array = []
	var ticks: PackedFloat32Array = []
	var last: int = Time.get_ticks_usec()
	var from: int = last
	while Time.get_ticks_usec() - from < TIMED * 1000000.0:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		spent.append((now - last) / 1000.0)
		ticks.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		last = now
	spent.sort()
	ticks.sort()
	var many: int = spent.size()
	print("%s: middle %.2f ms, p95 %.2f, p99 %.2f, worst %.1f | tick p95 %.2f ms | %d draws, %.2f M triangles, %d enemies" % [title, spent[many / 2], spent[int(many * 0.95)], spent[int(many * 0.99)], spent[many - 1], ticks[int(many * 0.95)],
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000000.0, _main.arena.alive_enemies()])
