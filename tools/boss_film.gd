extends Node
## Pictures of the bosses of the sketches in the game, to look at them blow by blow.
## Usage: godot --path . --fixed-fps 60 --resolution 960x540 -s res://tools/play.gd -- boss_film <boss> <blow,blow|-> <every> <ticks> <out folder> [second] [side] [fight]

var _lab: BossLab
var _shot: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var words: PackedStringArray = OS.get_cmdline_user_args()
	seed(5)
	_lab = (load("res://scenes/lab/boss_lab.tscn") as PackedScene).instantiate()
	_lab.which = StringName(words[1])
	get_tree().root.add_child(_lab)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	(_lab.get_node(^"Gui") as CanvasLayer).visible = words.has("gui")
	DirAccess.make_dir_recursive_absolute(words[5])
	var hero: Player = _lab.player
	hero.has_controls = false
	hero.health.setup(1000000)
	var eye: Camera3D = Camera3D.new()
	eye.fov = 50.0
	get_tree().root.add_child(eye)
	var side: float = 1.15 if words.has("side") else 0.45
	for i: int in 30:
		await get_tree().physics_frame
	var boss: GrandBoss = _lab.boss
	boss.is_awake = true
	boss.rests = 1000000
	if words.has("second"):
		_lab.bring_to(0.5)
		for i: int in 420:
			await get_tree().physics_frame
			if boss.is_second and boss.state == Enemy.State.CHASE:
				break
		boss.rests = 1000000
	eye.make_current()
	for blow: String in words[2].split(","):
		if is_instance_valid(boss):
			boss.global_position = Vector3(0.0, 0.05, 0.0) if not (boss is WaxBishop and boss.is_second) else boss.global_position
		var away: float = 3.0
		for word: String in words:
			if word.begins_with("far="):
				away = float(word.trim_prefix("far="))
		hero.global_position = boss.global_position + Vector3(0.0, 0.0, away)
		hero.velocity = Vector3.ZERO
		boss.visual.rotation.y = PI
		if blow == "fall":
			_lab.bring_to(0.5)
		elif blow == "death":
			boss.health.damage(boss.health.health)
		elif blow == "copies":
			(boss as MirrorDuelist)._part_ways()
		elif blow != "idle":
			var found: Array = boss.data.attacks.filter(func(one: AttackData) -> bool: return one.resource_path.get_file().get_basename().ends_with(blow))
			boss.strike_with(found[0])
			boss.rests = 1000000
		var middle: Vector3 = boss.global_position + Vector3(0.0, 1.3, away * 0.4)
		if blow == "copies":
			middle = hero.global_position + Vector3.UP
		for word: String in words:
			if word.begins_with("up="):
				middle.y = float(word.trim_prefix("up="))
		var far: float = 6.5 + away * 0.5
		for word: String in words:
			if word.begins_with("eye="):
				far = float(word.trim_prefix("eye="))
			if word.begins_with("az="):
				side = float(word.trim_prefix("az="))
		eye.global_position = middle + Vector3(sin(side), 0.42 if not words.has("high") else 1.1, cos(side)) * far
		eye.look_at(middle)
		for tick: int in int(words[4]):
			await get_tree().physics_frame
			if tick % int(words[3]) == 0:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s_%03d.png" % [words[5], blow, tick])
	get_tree().quit()
