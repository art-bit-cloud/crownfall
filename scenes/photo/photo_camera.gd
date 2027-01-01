class_name PhotoCamera
extends Node3D
## The camera bought from the merchant. In the hand, the game is seen in first person through it, the only place where that happens. The
## other classes come for a photo of the group, everybody strikes a pose and looks at the lens. Turned around, the hero is in the photo too.
## The photos go to the folder of pictures of the computer.

signal changed

const EYE: float = 1.62
const MOUSE: float = 0.0022
const STICK: float = 2.2
const UP_MOST: float = deg_to_rad(70.0)
const DOWN_MOST: float = deg_to_rad(-60.0)
const WIDE_FOV: float = 62.0
const NEAR_FOV: float = 18.0
const SELFIE_FOV: float = 74.0
const FOV_STEP: float = 1.14
const FOV_RATE: float = 12.0
## The lens in the hand, from the head: to his left, a little higher, and ahead.
const SELFIE_AT: Vector3 = Vector3(-0.22, 0.1, -1.08)
const SELFIE_TILT: float = deg_to_rad(-6.0)
const HAND_AT: Vector3 = Vector3(0.5, -0.38, 0.0)
## The bone of the head of who stands, from the feet, and how low the lens follows it.
const FACE: Vector3 = Vector3(0.0, 1.62, 0.0)
const LOWEST: float = 0.7
## Nobody takes photos with an enemy nearer than this.
const DANGER: float = 16.0
## To the right of the middle and behind the front row, in metres. The front first.
const PLACES: Array[Vector2] = [Vector2(-0.85, 0.0), Vector2(0.85, 0.15), Vector2(-2.35, 0.35), Vector2(2.35, 0.45), Vector2(0.0, 1.45), Vector2(-1.65, 1.75), Vector2(1.65, 1.8),
		# for who found no ground in his own place
		Vector2(-3.5, 1.2), Vector2(3.5, 1.3), Vector2(-0.8, 2.9), Vector2(0.9, 3.0)]
const GROUP_AT: float = 4.3
## Ground that falls or rises more than this one step to the side is a table, a brazier or the edge of something.
const STEP: float = 0.9
const FALL: float = 0.75
## In the selfie they stand behind his shoulders, which cover the middle.
const SELFIE_PLACES: Array[Vector2] = [Vector2(1.15, 0.9), Vector2(-1.25, 1.0), Vector2(2.3, 1.7), Vector2(-2.4, 1.8), Vector2(0.45, 2.3), Vector2(-0.75, 2.6), Vector2(1.7, 2.9), Vector2(3.2, 2.6), Vector2(-3.3, 2.7), Vector2(0.1, 3.6)]
const FOLK_NEAR: float = 9.0
const EVERY: float = 0.14
const REST: float = 0.7

var player: Player
var effects: Effects
var is_on: bool = false
var is_selfie: bool = false
## Tests and tools put another one.
var folder: String = ""
## The last photo that went to the disk.
var last_file: String = ""

var _eye: Camera3D = Camera3D.new()
var _lamp: SpotLight3D = SpotLight3D.new()
var _layer: CanvasLayer = CanvasLayer.new()
var _finder: PhotoFinder = PhotoFinder.new()
var _back: Camera3D
var _yaw: float = 0.0
var _pitch: float = 0.0
var _fov: float = WIDE_FOV
var _face: Vector3 = FACE
var _friends: Array[PhotoFriend] = []
## Who is still on the way.
var _called: Array[Array] = []
## Bodies asked from the disk and not yet taken, and the ones in use. One that is never taken stays in the memory for ever.
var _asked: Array[String] = []
var _bodies: Dictionary[String, PackedScene] = {}
var _call_wait: float = 0.0
var _own_pose: int = 0
var _own_gaze: PhotoGaze
var _own_arm: SelfieArm
var _opened_at: int = 0
var _rest: float = 0.0
var _is_shooting: bool = false
var _saving: int = -1


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_eye.near = 0.05
	var glass: CameraAttributesPractical = CameraAttributesPractical.new()
	glass.dof_blur_far_enabled = true
	glass.dof_blur_far_distance = 11.0
	glass.dof_blur_far_transition = 14.0
	glass.dof_blur_amount = 0.05
	_eye.attributes = glass
	add_child(_eye)
	# soft light of the camera itself, so that a face in the dark is a face in the photo
	_lamp.light_color = Color(1.0, 0.93, 0.82)
	_lamp.light_energy = 1.6
	_lamp.light_specular = 0.3
	_lamp.light_volumetric_fog_energy = 0.0
	_lamp.spot_range = 11.0
	_lamp.spot_angle = 48.0
	_lamp.position = Vector3(0.25, 0.35, 0.0)
	_lamp.hide()
	_eye.add_child(_lamp)
	_layer.layer = 1
	_layer.hide()
	add_child(_layer)
	_layer.add_child(_finder)


func _exit_tree() -> void:
	_called.clear()
	_take_bodies(true)
	finish_saving()


func finish_saving() -> void:
	if _saving >= 0:
		WorkerThreadPool.wait_for_task_completion(_saving)
		_saving = -1


func view_yaw() -> float:
	return _yaw


## Why not now, as a key of text. Empty: he can.
func refusal() -> StringName:
	if not Session.has_camera:
		return &"PHOTO_NONE"
	if player.state != Player.State.MOVE or not player.has_controls or player.is_dead():
		return &"PHOTO_BUSY"
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy != null and enemy.is_visible_in_tree() and enemy.is_alive() and enemy.global_position.distance_to(player.global_position) < DANGER:
			return &"PHOTO_DANGER"
	return &""


func open(back: Camera3D) -> void:
	if is_on or refusal() != &"":
		return
	is_on = true
	is_selfie = false
	_back = back
	_opened_at = Engine.get_process_frames()
	_yaw = ViewMath.facing_yaw(-back.global_basis.z)
	_pitch = 0.0
	_fov = WIDE_FOV
	_eye.fov = _fov
	_eye.far = back.far
	_eye.cull_mask = back.cull_mask
	player.input.is_framing = true
	player.visual.hide()
	player.was_hit.connect(_on_hit)
	_lamp.show()
	_layer.show()
	_place(0.0)
	_eye.make_current()
	_greet(true)
	_show_keys()
	effects.play(&"equip")
	changed.emit()


func close() -> void:
	if not is_on:
		return
	is_on = false
	_send_away()
	_end_selfie()
	_greet(false)
	player.was_hit.disconnect(_on_hit)
	player.visual.show()
	player.input.is_framing = false
	player.input.is_still = false
	player.hush()
	player.visual.rotation.y = _yaw
	_lamp.hide()
	_layer.hide()
	if is_instance_valid(_back):
		_back.make_current()
	changed.emit()


func _on_hit(_heavy: bool) -> void:
	close()


func _input(event: InputEvent) -> void:
	if is_on and event is InputEventMouseMotion:
		_look((event as InputEventMouseMotion).screen_relative * MOUSE * _eye.fov / WIDE_FOV)


func _process(delta: float) -> void:
	_take_bodies()
	if not is_on:
		return
	if not player.has_controls or player.is_dead() or player.state != Player.State.MOVE:
		close()
		return
	_rest = maxf(_rest - delta, 0.0)
	_look(Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down") * STICK * delta * _eye.fov / WIDE_FOV)
	_come(delta)
	_place(delta)
	for friend: PhotoFriend in _friends:
		friend.look_at_lens(_eye.global_position)
	# the key that opened it is still down in this frame
	if Engine.get_process_frames() > _opened_at:
		_obey()


func _obey() -> void:
	if _is_shooting:
		return
	if Input.is_action_just_pressed(&"photo") or Input.is_action_just_pressed(&"pause"):
		close()
	elif Input.is_action_just_pressed(&"attack"):
		shoot()
	elif Input.is_action_just_pressed(&"interact"):
		if has_group():
			_send_away()
			_show_keys()
		else:
			call_group()
	elif Input.is_action_just_pressed(&"dodge"):
		next_pose()
	elif Input.is_action_just_pressed(&"equip"):
		turn_around()
	elif Input.is_action_just_pressed(&"zoom_in") or Input.is_action_just_pressed(&"next_weapon"):
		zoom(1.0 / FOV_STEP)
	elif Input.is_action_just_pressed(&"zoom_out") or Input.is_action_just_pressed(&"next_amulet"):
		zoom(FOV_STEP)


func zoom(times: float) -> void:
	_fov = clampf(_fov * times, NEAR_FOV, SELFIE_FOV if is_selfie else WIDE_FOV)


func _look(amount: Vector2) -> void:
	_yaw = wrapf(_yaw - amount.x, -PI, PI)
	_pitch = clampf(_pitch - amount.y, DOWN_MOST, UP_MOST)


## _yaw is where the lens looks. In the selfie the hero looks back at it.
func _place(delta: float) -> void:
	_eye.fov = lerpf(_eye.fov, _fov, 1.0 - exp(-FOV_RATE * delta))
	_finder.show_lens(tan(deg_to_rad(WIDE_FOV) * 0.5) / tan(deg_to_rad(_eye.fov) * 0.5))
	var foot: Vector3 = player.get_global_transform_interpolated().origin
	if not is_selfie:
		_eye.global_transform = Transform3D(Basis.from_euler(Vector3(_pitch, _yaw, 0.0)), foot + Vector3.UP * EYE)
		return
	player.visual.rotation.y = wrapf(_yaw + PI, -PI, PI)
	var facing: Basis = Basis(Vector3.UP, _yaw + PI)
	# a pose on one knee brings the lens down and away with the face
	var skeleton: Skeleton3D = player.visual.skeleton()
	var head: Vector3 = facing.inverse() * ((skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(&"head"))).origin - foot)
	_face = _face.lerp(Vector3(head.x, clampf(head.y, LOWEST, FACE.y), head.z), 1.0 - exp(-FOV_RATE * 0.5 * delta))
	var from: Vector3 = foot + facing * _face
	var lens: Vector3 = foot + facing * (_face + SELFIE_AT)
	var wall: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, lens, 1))
	if not wall.is_empty():
		lens = from.lerp(wall["position"], 0.85)
	_eye.global_transform = Transform3D(Basis.from_euler(Vector3(_pitch, _yaw, 0.0)), lens)
	_own_gaze.lens = _eye.global_position
	# the hand leaves the picture by the corner, instead of covering the chest
	_own_arm.lens = _eye.global_transform * HAND_AT


## The lens looks at the hero, or ahead of him again. Who came goes to the new places.
func turn_around() -> void:
	var had_group: bool = has_group()
	_send_away()
	is_selfie = not is_selfie
	_yaw = wrapf(_yaw + PI, -PI, PI)
	if is_selfie:
		_pitch = SELFIE_TILT
		_fov = SELFIE_FOV
		_face = FACE
		player.input.is_still = true
		player.visual.show()
		_own_gaze = PhotoGaze.new()
		_own_arm = SelfieArm.new()
		player.visual.skeleton().add_child(_own_gaze)
		player.visual.skeleton().add_child(_own_arm)
		PhotoPoses.strike(player.visual, player.hero.id, _own_pose)
	else:
		_end_selfie()
		_pitch = 0.0
		_fov = WIDE_FOV
		player.visual.hide()
	_eye.fov = _fov
	_place(0.0)
	effects.play(&"ui_move")
	if had_group:
		call_group()
	_show_keys()


func _end_selfie() -> void:
	if _own_gaze == null:
		return
	is_selfie = false
	player.input.is_still = false
	player.visual.end_pose()
	for part: Node in [_own_gaze, _own_arm]:
		if is_instance_valid(part):
			part.queue_free()
	_own_gaze = null
	_own_arm = null


func next_pose() -> void:
	_own_pose += 1
	if is_selfie:
		PhotoPoses.strike(player.visual, player.hero.id, _own_pose)
	for friend: PhotoFriend in _friends:
		friend.next_pose()
	for one: Array in _called:
		one[2] += 1
	effects.play(&"ui_move")


func has_group() -> bool:
	return not _friends.is_empty() or not _called.is_empty()


func friends() -> Array[PhotoFriend]:
	return _friends


## The other classes, one by one, each in a place where there is ground and nothing between him and the lens.
func call_group() -> void:
	_send_away()
	var others: Array[HeroClass] = Session.CLASSES.filter(func(one: HeroClass) -> bool: return one != player.hero and one.is_ready)
	var lens_way: Vector3 = Basis(Vector3.UP, _yaw) * Vector3.FORWARD
	var side: Vector3 = Basis(Vector3.UP, _yaw) * Vector3.RIGHT
	var foot: Vector3 = player.global_position
	for i: int in (SELFIE_PLACES if is_selfie else PLACES).size():
		if others.is_empty():
			break
		var place: Vector2 = SELFIE_PLACES[i] if is_selfie else PLACES[i]
		var spot: Vector3 = _stand_near(foot, lens_way * ((0.0 if is_selfie else GROUP_AT) + place.y), side * place.x)
		if spot == Vector3.INF:
			continue
		var who: HeroClass = others.pop_front()
		var files: Array[String] = Session.sheet(who).body_files()
		for path: String in files:
			if path not in _asked and not _bodies.has(path):
				ResourceLoader.load_threaded_request(path)
				_asked.append(path)
		_called.append([who, spot, _own_pose + i, files])
	_call_wait = 0.0
	if _called.is_empty():
		_finder.say(tr(&"PHOTO_NO_ROOM"))
		effects.play(&"ui_denied")
	_show_keys()


## The place asked for, or nearer when a wall is in the way. INF: nowhere.
func _stand_near(foot: Vector3, ahead: Vector3, aside: Vector3) -> Vector3:
	for share: float in [1.0, 0.75, 0.55] as Array[float]:
		if is_selfie and share < 1.0:
			break
		var spot: Vector3 = foot + ahead * share + aside
		var ground: Vector3 = _ground(spot)
		if ground == Vector3.INF or not _is_open(ground):
			continue
		if get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(foot + Vector3.UP * EYE, ground + Vector3.UP * 1.2, 1)).is_empty():
			return ground
	return Vector3.INF


func _ground(spot: Vector3) -> Vector3:
	var down: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 2.2, spot + Vector3.DOWN * 2.2, 1))
	return down["position"] if not down.is_empty() and (down["normal"] as Vector3).y >= 0.6 else Vector3.INF


func _is_open(ground: Vector3) -> bool:
	for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK] as Array[Vector3]:
		var beside: Vector3 = _ground(ground + way * STEP)
		if beside == Vector3.INF or absf(beside.y - ground.y) > FALL:
			return false
	return true


func _come(delta: float) -> void:
	_call_wait -= delta
	if _called.is_empty() or _call_wait > 0.0:
		return
	var who: HeroClass = _called[0][0]
	if (_called[0][3] as Array[String]).any(func(path: String) -> bool: return path in _asked):
		return
	var one: Array = _called.pop_front()
	var friend: PhotoFriend = PhotoFriend.make(who, one[2])
	add_child(friend)
	friend.global_position = one[1]
	friend.rotation.y = ViewMath.facing_yaw(_eye.global_position - friend.global_position)
	friend.look_at_lens(_eye.global_position)
	_friends.append(friend)
	effects.shadow_puff(friend.global_position + Vector3.UP * 0.6, 8)
	_call_wait = EVERY


func _send_away() -> void:
	_called.clear()
	for friend: PhotoFriend in _friends:
		effects.shadow_puff(friend.global_position + Vector3.UP * 0.6, 6)
		friend.queue_free()
	_friends.clear()
	_bodies.clear()


## all: waits for the ones that are still coming.
func _take_bodies(all: bool = false) -> void:
	for path: String in _asked.duplicate():
		if not all and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		var body: PackedScene = ResourceLoader.load_threaded_get(path) as PackedScene
		_asked.erase(path)
		if body != null and _called.any(func(one: Array) -> bool: return path in one[3]):
			_bodies[path] = body


## The smith and the merchant stop their work and look, when they are near.
func _greet(on: bool) -> void:
	for node: Node in get_tree().get_nodes_in_group(LobbyFolk.GROUP):
		var one: LobbyFolk = node as LobbyFolk
		one.attend(on and one.is_visible_in_tree() and one.global_position.distance_to(player.global_position) < FOLK_NEAR)


func _show_keys() -> void:
	_finder.show_keys(is_selfie, has_group())


## One frame without anything over the picture, and that frame is the photo.
func shoot() -> void:
	if _is_shooting or _rest > 0.0:
		return
	_is_shooting = true
	_layer.hide()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var photo: Image = get_viewport().get_texture().get_image()
	_is_shooting = false
	_rest = REST
	if is_on:
		_layer.show()
	effects.play(&"lock_on")
	_finder.flash()
	if photo == null or photo.is_empty():
		return
	photo.convert(Image.FORMAT_RGB8)
	_finder.show_print(ImageTexture.create_from_image(photo))
	_keep(photo)


func _keep(photo: Image) -> void:
	finish_saving()
	var place: String = folder if folder != "" else photo_folder()
	var stamp: String = Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var file: String = place.path_join("Crownfall_%s.jpg" % stamp)
	var number: int = 2
	while FileAccess.file_exists(file):
		file = place.path_join("Crownfall_%s_%d.jpg" % [stamp, number])
		number += 1
	last_file = file
	_saving = WorkerThreadPool.add_task(func() -> void:
		var is_kept: bool = DirAccess.make_dir_recursive_absolute(place) == OK and photo.save_jpg(file, 0.95) == OK
		_tell.call_deferred(is_kept))


func _tell(is_kept: bool) -> void:
	_finder.say(tr(&"PHOTO_KEPT") if is_kept else tr(&"PHOTO_LOST"))


## In the pictures of who plays, where any program finds them.
static func photo_folder() -> String:
	var pictures: String = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	return (pictures if pictures != "" else OS.get_user_data_dir()).path_join("Crownfall")
