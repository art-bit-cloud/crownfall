extends Node
## The feet of the Guerreiro on a slope of the open world, filmed near the ground: first without the search for the floor, then with it.
## Usage: tools/film.sh --write-movie build/slope.avi -- slope_film --mundo --film
## Each pass has the same way and the same length (PASS ticks), so the two can be put side by side.

const STANDS: int = 75
const WALKS: int = 105
const RUNS: int = 60
const PASS: int = STANDS + WALKS + RUNS

var _main: Main
var _eye: Camera3D
var _side: Vector3 = Vector3.RIGHT


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	get_tree().create_timer(150.0).timeout.connect(get_tree().quit)
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await get_tree().process_frame
	while _main.field == null or _main._curtain.visible:
		await get_tree().process_frame
	# the folder of the films may keep the class of another one
	Session.choose(Session.CLASSES[0])
	await get_tree().process_frame
	_main.expedition.beaten.fill(true)
	_main.hud.hide()
	_eye = Camera3D.new()
	_eye.fov = 34.0
	_eye.far = 900.0
	add_child(_eye)
	var world: OpenWorld = _main.field
	var spot: Array = _slope(world)
	var way: Vector3 = spot[1]
	print("SLOPE at %s, %.0f degrees, %s" % [spot[0], spot[2], _main.player.hero.id])
	world.prepare(Vector2(spot[0].x, spot[0].z))
	_eye.make_current()
	for on: bool in [false, true]:
		_main.player.visual.plant_feet(on)
		_main._put_hero(spot[0] + Vector3.UP * 0.05, way, false)
		_side = way.cross(Vector3.UP)
		await _ticks(40)
		print("PASS %s from frame %d" % [on, Engine.get_frames_drawn()])
		await _ticks(STANDS)
		_push(way, 0.35)
		await _ticks(WALKS)
		_push(way, 1.0)
		await _ticks(RUNS)
		_push(way, 0.0)
	print("SLOPE done")
	get_tree().quit()


## Along the slope: one foot is above the other.
func _slope(world: OpenWorld) -> Array:
	var best: Array = [world.ground_point(0.0, 640.0), Vector3.FORWARD, 0.0]
	for x: int in range(-70, 71, 4):
		for z: int in range(560, 800, 4):
			var worst: float = 90.0
			var most: float = 0.0
			var fall: Vector3 = Vector3(world.height(x - 1.0, z) - world.height(x + 1.0, z), 0.0, world.height(x, z - 1.0) - world.height(x, z + 1.0))
			if fall.length() < 0.2:
				continue
			var way: Vector3 = Vector3.UP.cross(fall).normalized()
			for step: int in 13:
				var at: Vector3 = Vector3(x, 0.0, z) + way * step
				var lean: float = rad_to_deg(atan(Vector2(world.height(at.x - 0.5, at.z) - world.height(at.x + 0.5, at.z), world.height(at.x, at.z - 0.5) - world.height(at.x, at.z + 0.5)).length()))
				worst = minf(worst, lean)
				most = maxf(most, lean)
			if most < 31.0 and worst > best[2]:
				best = [world.ground_point(x, z), way, worst]
	return best


func _push(way: Vector3, much: float) -> void:
	_main.camera_rig.set("_yaw", ViewMath.facing_yaw(way))
	if much > 0.0:
		Input.action_press(&"move_forward", much)
	else:
		Input.action_release(&"move_forward")


func _ticks(count: int) -> void:
	for i: int in count:
		var at: Vector3 = _main.player.get_global_transform_interpolated().origin
		var way: Vector3 = _side.cross(Vector3.DOWN)
		_eye.look_at_from_position(at + way * 3.2 + _side * 1.1 + Vector3.UP * 1.0, at + Vector3.UP * 0.75)
		await get_tree().physics_frame
