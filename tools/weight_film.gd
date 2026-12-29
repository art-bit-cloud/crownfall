extends "res://tools/skill_film.gd"
## Films the weight of a class: walking and running with turns to the side and back, and each blow that goes into an ability.
## godot_console --path . --windowed --resolution 1280x720 --write-movie out.avi --fixed-fps 60 -s res://tools/weight_film.gd -- "Guerreiro" show [class=0] [numbers] [blows] [light]
## numbers: writes the turn, the speed and the largest step of a joint in each tick. blows: without the walk. light: as it was, without weight.

const KEYS: Array[StringName] = [&"move_forward", &"move_back", &"move_left", &"move_right", &"walk"]

var _joints: Array[Vector3] = []
## The final pose only exists while the skeleton is drawn.
var _drawn: Dictionary[String, Vector3] = {}


## The side does not turn with the hero.
func _aim() -> void:
	if _hero == null:
		return
	var eye: Camera3D = _main.get("camera") as Camera3D
	_game.global_transform = eye.global_transform
	_game.fov = eye.fov * 0.85
	var at: Vector3 = _hero.get_global_transform_interpolated().origin
	_front.fov = 46.0
	_front.look_at_from_position(at + Vector3(0.6, 1.9, 5.6 * _side), at + Vector3(0.6, 1.1, 0.0))


func _hold(keys: Array, ticks: int) -> void:
	for key: StringName in KEYS:
		if keys.has(key):
			Input.action_press(key)
		else:
			Input.action_release(key)
	for i: int in ticks:
		paused = false
		(_main.get("camera_rig") as Node).set("_yaw", deg_to_rad(-90.0))
		await physics_frame
		_write()


func _write() -> void:
	if not OS.get_cmdline_user_args().has("numbers"):
		return
	var visual: Node3D = _hero.get("visual")
	var bones: Skeleton3D = visual.call("skeleton")
	var far: float = 0.0
	var worst: String = ""
	var now: Array[Vector3] = []
	for title: String in ["hand_r", "hand_l", "head", "foot_r", "foot_l", "hips"]:
		now.append((_hero.global_transform.affine_inverse() * bones.global_transform) * (_drawn.get(title, Vector3.ZERO) as Vector3))
		if _joints.size() == 6 and now[-1].distance_to(_joints[now.size() - 1]) > far:
			far = now[-1].distance_to(_joints[now.size() - 1])
			worst = title
	_joints = now
	var ground: Vector3 = _hero.get("velocity")
	print("W %s yaw %.0f speed %.1f %s step %.2f %s" % [_label.text, rad_to_deg(visual.rotation.y), Vector2(ground.x, ground.z).length(), visual.call("current_clip"), far, worst])


func _look(bones: Skeleton3D) -> void:
	for title: String in ["hand_r", "hand_l", "head", "foot_r", "foot_l", "hips"]:
		_drawn[title] = bones.get_bone_global_pose(bones.find_bone(title)).origin


func _show() -> void:
	var title: String = _label.text
	var drawn: Skeleton3D = (_hero.get("visual") as Node).call("skeleton")
	drawn.skeleton_updated.connect(_look.bind(drawn))
	if OS.get_cmdline_user_args().has("light"):
		(_hero.get("hero") as Resource).set("is_heavy", false)
		(_hero.get("visual") as Node).call("bridge_poses", false)
	if not OS.get_cmdline_user_args().has("blows"):
		for walks: bool in [true, false]:
			_label.text = title + ("  andando" if walks else "  correndo")
			var more: Array = [&"walk"] if walks else []
			_hero.global_position = START - Vector3(4.0, 0.0, 0.0)
			_hero.reset_physics_interpolation()
			await _hold([], 40)
			await _hold([&"move_forward"] + more, 80 if walks else 50)
			await _hold([&"move_back"] + more, 90 if walks else 55)
			await _hold([&"move_forward"] + more, 80 if walks else 40)
			await _hold([&"move_right"] + more, 45 if walks else 25)
			await _hold([&"move_left"] + more, 60 if walks else 40)
			await _hold([&"move_forward"] + more, 40 if walks else 25)
			await _hold([], 60)
	for skill: int in (_hero.get("hero").call("skills") as Array).size():
		_side = 1.0 if skill % 2 == 0 else -1.0
		_label.text = "%s  golpes + %s" % [title, tr(_hero.get("hero").call("key_of", skill))]
		await _dummies(2.3)
		(_hero.get("skill_ticks") as Array).fill(0)
		for blow: int in 1 + skill % 3:
			await _tap(&"attack")
			await _hold([], 17)
		await _tap([&"spin", &"skill_2", &"skill_3", &"skill_4"][skill])
		await _hold([], 20)
		var wait: int = (_hero.get("hero").call("skills") as Array)[skill].startup_ticks + 40
		await _hold([], wait - 20 + (30 if skill == 2 else 0))
		await _tap(&"attack")
		await _hold([], 30)
		await _tap(&"attack")
		await _hold([], 25)
		await _hold([&"move_back"], 40)
		await _hold([], 40)
