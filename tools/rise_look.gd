extends Node
## Pictures of the hero who falls and gets up, side by side, to judge the movement. Each class is a line. Needs a small override.cfg.
## Usage: godot --path . -s res://tools/play.gd -- rise_look <class 0-6> ...     Pictures: build/net/rise_<class>.png

const MOMENTS: Array[int] = [0, 8, 16, 26, 36, 46, 56, 64, 74]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/net")
	for arg: String in OS.get_cmdline_user_args().slice(1):
		Session.reset()
		Session.choose(Session.CLASSES[arg.to_int()])
		var arena: Arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
		arena.spawns_waves = false
		get_tree().root.add_child(arena)
		var camera: Camera3D = Camera3D.new()
		camera.fov = 32.0
		arena.add_child(camera)
		var light: OmniLight3D = OmniLight3D.new()
		light.omni_range = 9.0
		light.light_energy = 3.0
		arena.add_child(light)
		await _ticks(30)
		var hero: Player = arena.player
		var here: Vector3 = hero.global_position
		var side: Vector3 = hero.visual.global_basis.x
		camera.global_position = here + side * 5.2 + Vector3.UP * 1.5
		camera.look_at(here + Vector3.UP * 0.8)
		light.global_position = here + side * 3.0 + Vector3.UP * 3.0
		camera.make_current()
		hero.health.damage(100000)
		await _ticks(90)
		arena.is_waited_for = true
		var sheet: Image = null
		for i: int in MOMENTS.size():
			if i == 1:
				hero.rise_again(0.5)
			if i > 0:
				await _ticks(MOMENTS[i] - MOMENTS[i - 1])
			await RenderingServer.frame_post_draw
			var shot: Image = get_viewport().get_texture().get_image()
			var size: int = shot.get_height()
			shot = shot.get_region(Rect2i((shot.get_width() - size) / 2, 0, size, size))
			shot.convert(Image.FORMAT_RGB8)
			if sheet == null:
				sheet = Image.create(size * MOMENTS.size(), size, false, Image.FORMAT_RGB8)
			sheet.blit_rect(shot, Rect2i(0, 0, size, size), Vector2i(size * i, 0))
		sheet.save_png("res://build/net/rise_%s.png" % arg)
		print("rise ", arg, " moved ", here.distance_to(hero.global_position))
		arena.queue_free()
		await _ticks(2)
	get_tree().quit()


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame
