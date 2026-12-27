extends SceneTree
## Sample of another guard, only to look at: nothing in the game reads it and no clip changes. The clips play as they are and, on top of them,
## both hands go ahead and up with the sword, with the left elbow opened. On in the guard, at the end of the spin and in the return to the guard.
## Usage: godot --path . --windowed --resolution 700x700 -s res://tools/guard_sample.gd -- <tag> <before|after> <male|female> <hair> <rarity> clip:frame:angle[:size:height] ...

## In the space of the model: the hero faces -Z.
const SHIFT: Vector3 = Vector3(0.0, 0.08, -0.08)
const LEFT_ELBOW: float = 60.0
## Clip: first tick and last tick of the way into the new place.
const FADES: Dictionary[StringName, Vector2] = {&"idle": Vector2(-1, 0), &"spin": Vector2(16, 28), &"stop": Vector2(8, 16)}

var _skeleton: Skeleton3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(120.0).timeout.connect(quit)
	var words: PackedStringArray = OS.get_cmdline_user_args()
	var room: Node3D = Node3D.new()
	root.add_child(room)
	var sky: WorldEnvironment = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.32, 0.34, 0.38)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	sky.environment.ambient_light_energy = 0.7
	room.add_child(sky)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_energy = 1.6
	room.add_child(sun)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	room.add_child(camera)
	var visual: Node3D = load("res://scenes/components/character_visual.gd").new()
	var model: Node = (load("res://assets/models/hero.glb") as PackedScene).instantiate()
	model.name = "Model"
	visual.add_child(model)
	room.add_child(visual)
	visual.call("take_look", BodyLook.make(StringName(words[2]), StringName(words[3]), false))
	visual.call("wear", int(words[4]))
	var session: Node = root.get_node("Session")
	var warrior: Resource = session.get("CLASSES")[0]
	var look: Resource = session.call("weapon_look", warrior)
	if look != null:
		visual.call("hold_gear", look, warrior.get("id"), 0, false, Color.WHITE)
	visual.set_physics_process(false)
	var player: AnimationPlayer = visual.find_children("*", "AnimationPlayer", true, false)[0]
	_skeleton = visual.find_children("*", "Skeleton3D", true, false)[0]
	var index: int = 0
	for word: String in words.slice(5):
		var part: PackedStringArray = word.split(":")
		player.play(part[0])
		player.seek(float(part[1]) / 60.0, true)
		player.pause()
		if words[1] == "after":
			var fade: Vector2 = FADES[StringName(part[0])]
			_move_guard(smoothstep(fade.x, fade.y, float(part[1])))
		var turn: float = deg_to_rad(float(part[2]))
		var height: float = float(part[4]) if part.size() > 4 else 1.0
		camera.size = float(part[3]) if part.size() > 3 else 2.3
		var from: Vector3 = Vector3(sin(turn), 0.12, -cos(turn)).normalized()
		camera.look_at_from_position(Vector3(0.0, height, 0.0) + from * 6.0, Vector3(0.0, height, 0.0))
		sun.look_at_from_position(from.rotated(Vector3.UP, 0.5) + Vector3.UP * 0.7, Vector3.ZERO)
		for i: int in 4:
			await process_frame
		root.get_texture().get_image().save_png("res://build/captures/guard_%s_%02d.png" % [words[0], index])
		index += 1
	quit()


func _move_guard(share: float) -> void:
	if share <= 0.0:
		return
	var hands: Dictionary[String, Transform3D] = {}
	for side: String in ["r", "l"]:
		hands[side] = _skeleton.get_bone_global_pose(_skeleton.find_bone("hand_" + side))
	for side: String in ["r", "l"]:
		_reach(side, hands[side], share)


## Two bones to the new place of the hand. The hand keeps its turn, so the sword only slides.
func _reach(side: String, hand: Transform3D, share: float) -> void:
	var upper: int = _skeleton.find_bone("arm_" + side)
	var fore: int = _skeleton.find_bone("fore_" + side)
	var end: int = _skeleton.find_bone("hand_" + side)
	var arm: Transform3D = _skeleton.get_bone_global_pose(upper)
	var elbow: Transform3D = _skeleton.get_bone_global_pose(fore)
	var a: float = arm.origin.distance_to(elbow.origin)
	var b: float = elbow.origin.distance_to(hand.origin)
	var goal: Vector3 = hand.origin + SHIFT * share
	var far: float = arm.origin.distance_to(goal)
	if far > (a + b) * 0.998:
		print("GUARD out of reach ", side, " ", far / (a + b))
		goal = arm.origin + (goal - arm.origin) * ((a + b) * 0.998 / far)
		far = (a + b) * 0.998
	var axis: Vector3 = (goal - arm.origin) / far
	var pole: Vector3 = (elbow.origin - arm.origin).slide(axis).normalized()
	if side == "l":
		pole = pole.rotated(axis, deg_to_rad(LEFT_ELBOW) * share)
	var along: float = (a * a - b * b + far * far) / (2.0 * far)
	var bent: Vector3 = arm.origin + axis * along + pole * sqrt(maxf(a * a - along * along, 0.0))
	var turned: Basis = Basis(Quaternion((elbow.origin - arm.origin).normalized(), (bent - arm.origin).normalized())) * arm.basis
	_skeleton.set_bone_global_pose(upper, Transform3D(turned, arm.origin))
	turned = Basis(Quaternion((hand.origin - elbow.origin).normalized(), (goal - bent).normalized())) * elbow.basis
	_skeleton.set_bone_global_pose(fore, Transform3D(turned, bent))
	_skeleton.set_bone_global_pose(end, Transform3D(hand.basis, goal))
