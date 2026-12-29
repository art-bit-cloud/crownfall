extends Node
## A slow turn around the place of a great boss.
## Usage: godot --path . --fixed-fps 60 --resolution 1280x720 --write-movie out.avi -s res://tools/play.gd -- boss_tour <boss>

const TURN: int = 780


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var lab: BossLab = (load("res://scenes/lab/boss_lab.tscn") as PackedScene).instantiate()
	lab.which = StringName(OS.get_cmdline_user_args()[1])
	get_tree().root.add_child(lab)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	(lab.get_node(^"Gui") as CanvasLayer).visible = false
	lab.player.has_controls = false
	lab.boss.is_awake = false
	var eye: Camera3D = Camera3D.new()
	eye.far = 4000.0
	eye.fov = 58.0
	get_tree().root.add_child(eye)
	eye.make_current()
	for i: int in TURN:
		var way: Vector3 = Vector3.BACK.rotated(Vector3.UP, 0.35 + TAU * smoothstep(-0.12, 1.12, float(i) / TURN))
		eye.look_at_from_position(way * 13.2 + Vector3.UP * 2.7, way * -6.0 + Vector3.UP * 4.0)
		await get_tree().process_frame
	get_tree().quit()
