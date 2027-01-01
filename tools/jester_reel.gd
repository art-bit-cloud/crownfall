extends Node
## The king of the circus in a fight of the game, from near, one picture at each step, in one sheet. The state and the clip go to the log.
## Usage: tools/film.sh -- jester_reel <tag> [step in ticks] [seconds] [second]    Picture: build/captures/reel_<tag>.jpg

const CELL: Vector2i = Vector2i(240, 240)
const WIDE: int = 12


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_window().unfocusable = true
	get_tree().create_timer(85.0).timeout.connect(get_tree().quit)
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var step: int = int(args[2]) if args.size() > 2 else 20
	var count: int = int(float(args[3]) * 60.0 / step) if args.size() > 3 else 96
	seed(7)
	Session.reset()
	Session.campaign = Campaign.from_before()
	Session.campaign.fell(Campaign.BISHOP)
	Session.campaign.light(Campaign.BISHOP)
	Session.quest.step = QuestLine.STEPS.size()
	Session.level = 14
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.starts_in_menu = false
	get_tree().root.add_child(main)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for i: int in 5:
		await get_tree().physics_frame
	main.enter_circus()
	await main._pass_in_circus(main.circus._go_in)
	main.circus.tent.skip_show()
	main.player.respawn(main.circus.tent.to_global(CircusTrip.FIGHTER))
	main.player.health.setup(100000000)
	main.circus._call_king()
	main.hud.hide()
	var king: JesterKing = main.circus.king
	# the second part, with the false ones
	if args.has("second"):
		king._hello = 1
		king.health.damage(roundi(king.health.max_health * 0.55))
	var eye: Camera3D = Camera3D.new()
	eye.fov = 40.0
	add_child(eye)
	eye.make_current()
	var sheet: Image = Image.create(CELL.x * WIDE, CELL.y * ceili(float(count) / WIDE), false, Image.FORMAT_RGB8)
	for i: int in count:
		for k: int in step:
			await get_tree().physics_frame
			if not is_instance_valid(king):
				break
			# the hero fights back
			if (i * step + k) % 45 == 0 and i * step > 240 and king.state != Enemy.State.DEAD:
				king.hurtbox.take(Hit.new(roundi(king.health.max_health * 0.012), -king._toward(), 5.0, false, k % 2 == 0, i % 3 == 0))
		if not is_instance_valid(king):
			break
		var side: Vector3 = king.get_facing().rotated(Vector3.UP, 0.5)
		eye.global_position = king.global_position + side * 5.5 + Vector3.UP * 1.7
		eye.look_at(king.global_position + Vector3.UP * 1.3)
		eye.reset_physics_interpolation()
		await RenderingServer.frame_post_draw
		var shot: Image = get_viewport().get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		var high: int = shot.get_height()
		shot = shot.get_region(Rect2i((shot.get_width() - high) / 2, 0, high, high))
		shot.resize(CELL.x, CELL.y)
		sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, CELL), Vector2i(i % WIDE, i / WIDE) * CELL)
		print("REEL %d,%d %s %s %d" % [i / WIDE, i % WIDE, Enemy.State.keys()[king.state], king.visual.current_clip(), king._state_ticks])
	sheet.save_jpg("res://build/captures/reel_%s.jpg" % args[1], 0.88)
	get_tree().quit()
