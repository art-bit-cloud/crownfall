extends Node
## Pictures of a common enemy in the day of the open world, near and without the screen: the body of before beside the new one, all
## around, walking and in its blows. Nothing is saved.
## Usage: tools/small.sh -s res://tools/play.gd -- foe_look zombie [model of before, as zombie.glb]

const AT: Vector2 = Vector2(4.0, 520.0)
## When the blow lands, in seconds, for the ones that are not near 0.75.
const MOMENTS: Dictionary[String, float] = {"attack_slam_0": 0.72, "attack_bite_0": 0.9, "attack_vomit_0": 1.1, "attack_spit_0": 1.1, "attack_root_0": 0.95, "attack_hand_0": 0.62, "attack_rake_0": 0.68, "attack_fall_0": 0.85, "attack_bash_0": 0.5}

const PATHS: Array[String] = ["res://scenes/enemies/%s.tscn", "res://scenes/enemies/%s/%s.tscn"]

var _main: Main
var _eye: Camera3D = Camera3D.new()
var _kind: String


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	get_tree().create_timer(85.0).timeout.connect(get_tree().quit)
	Session.store.folder = "user://look_foe"
	var said: PackedStringArray = OS.get_cmdline_user_args().slice(1)
	_kind = said[0]
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.starts_in_menu = false
	get_tree().root.add_child(_main)
	await _wait(0.5)
	_main.start_world()
	while _main._curtain.visible or _main.expedition == null:
		await get_tree().process_frame
	_main.player.has_controls = false
	_main.player.health.setup(10000000)
	_main.expedition.set_physics_process(false)
	_main.hud.hide()
	_main.field.prepare(AT)
	_main.player.respawn(_main.field.ground_point(AT.x, AT.y - 14.0))
	add_child(_eye)
	_eye.fov = 32.0
	_eye.make_current()
	await _wait(1.5)
	var foe: Enemy = _stand(0.0)
	if said.size() > 1:
		var before: Enemy = _stand(-1.7, load("res://assets/models/%s" % said[1]))
		_play(before, "idle_1")
		_play(foe, "idle_1")
		_look(Vector3(-0.85, 1.05, 5.2), Vector3(-0.85, 1.0, 0.0))
		await _wait(0.8)
		await _shot("before_after")
		before.queue_free()
	_play(foe, "idle_1")
	for side: Array in [["front", 0.15], ["side", PI * 0.5], ["back", PI], ["other", -PI * 0.5]]:
		_look(Vector3(0.0, 1.15, 3.6).rotated(Vector3.UP, side[1]) * (foe.data.height / 1.95), Vector3(0.0, 1.02, 0.0) * (foe.data.height / 1.95))
		await _wait(0.3)
		await _shot(side[0])
	_look(Vector3(0.35, foe.data.height * 0.9, 1.7), Vector3(0.0, foe.data.height * 0.83, 0.0))
	await _wait(0.2)
	await _shot("face")
	_look(Vector3(2.4, 1.3, 3.2) * (foe.data.height / 1.85), Vector3(0.0, 0.95, 0.3) * (foe.data.height / 1.95))
	var steps: Array[Array] = [["walk_0", 0.2], ["walk_1", 0.5]]
	for clip: String in foe.visual._animation.get_animation_list():
		if clip.begins_with("attack_") and clip.ends_with("_0"):
			steps.append([clip, MOMENTS.get(clip, 0.75)])
	steps.append_array([["hurt_0_0", 0.15], ["fall_front", 0.9]])
	for step: Array in steps:
		if _play(foe, step[0]):
			await _wait(step[1])
			await _shot(step[0])
	get_tree().quit()


## Looking to the camera, without mind of its own.
func _stand(x: float, body: PackedScene = null) -> Enemy:
	var foe: Enemy = (load(PATHS[0 if ResourceLoader.exists(PATHS[0] % _kind) else 1].replace("%s", _kind)) as PackedScene).instantiate()
	if body != null:
		var old: Node = foe.get_node(^"Visual/Model")
		old.name = "Gone"
		foe.get_node(^"Visual").remove_child(old)
		old.free()
		var model: Node = body.instantiate()
		model.name = "Model"
		foe.get_node(^"Visual").add_child(model)
	foe.is_announced = false
	foe.setup(_main.player, _main.arena.director, _main.arena.effects, 1.0, 1.0)
	_main.arena.take_in(foe, _main.field.ground_point(AT.x + x, AT.y))
	foe.visual.position = Vector3.ZERO
	foe.visual.show()
	foe.process_mode = Node.PROCESS_MODE_INHERIT
	foe.set_physics_process.call_deferred(false)
	foe.visual.rotation.y = PI
	return foe


func _play(foe: Enemy, clip: String) -> bool:
	var player: AnimationPlayer = foe.visual._animation
	if not player.has_animation(clip):
		print("no clip %s: %s" % [clip, player.get_animation_list()])
		return false
	player.speed_scale = 1.0
	player.play(clip, 0.0)
	return true


func _look(from: Vector3, to: Vector3) -> void:
	var middle: Vector3 = _main.field.ground_point(AT.x, AT.y)
	_eye.look_at_from_position(middle + from, middle + to)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/foe_%s_%s.jpg" % [_kind, title], 0.92)
