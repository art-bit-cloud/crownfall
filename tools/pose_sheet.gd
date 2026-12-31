extends Node
## Every clip of each class at some of its moments, seen from the front, to choose the poses of the photos (PhotoPoses).
## With "poses", only the ones already chosen.
## Usage: tools/small.sh -s res://tools/play.gd -- pose_sheet [poses | class]     Pictures: build/captures/poses_<class>.jpg, or poses.jpg

const SIDE: int = 190
const BIG: int = 250
const SHARES: Array[float] = [0.1, 0.22, 0.34, 0.46, 0.58, 0.7, 0.82, 0.94]
const DULL: Array[String] = ["walk", "run", "left_", "right_", "idle_", "hurt", "death", "stop", "relax", "RESET", "caught", "draw", "sheathe"]


func _ready() -> void:
	get_window().unfocusable = true
	Session.store.folder = "user://look_saves"
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(SIDE, SIDE)
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_2X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var air: WorldEnvironment = WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color(0.16, 0.17, 0.2)
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color(0.7, 0.75, 0.85)
	air.environment.ambient_light_energy = 0.9
	view.add_child(air)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35.0, 155.0, 0.0)
	sun.light_energy = 2.0
	view.add_child(sun)
	var eye: Camera3D = Camera3D.new()
	eye.fov = 34.0
	view.add_child(eye)
	eye.look_at_from_position(Vector3(0.0, 1.25, -5.2), Vector3(0.0, 1.05, 0.0))
	eye.make_current()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("poses"):
		view.size = Vector2i(BIG, BIG)
		await _chosen(view)
		get_tree().quit()
		return
	for hero: HeroClass in Session.CLASSES:
		if args.size() > 1 and args[-1] != String(hero.id):
			continue
		var visual: CharacterVisual = CharacterVisual.new()
		var model: Node = hero.model.instantiate()
		model.name = "Model"
		visual.add_child(model)
		view.add_child(visual)
		visual.show_sheet(Session.sheet(hero), hero)
		var clips: Array[StringName] = []
		for clip: StringName in visual._animation.get_animation_list():
			if not DULL.any(func(word: String) -> bool: return String(clip).begins_with(word)):
				clips.append(clip)
		print(hero.id, " ", clips)
		var sheet: Image = Image.create(SIDE * SHARES.size(), SIDE * clips.size(), false, Image.FORMAT_RGB8)
		for row: int in clips.size():
			for column: int in SHARES.size():
				visual._animation.play(clips[row], 0.0)
				visual._animation.seek(SHARES[column] * visual._animation.current_animation_length, true)
				visual._animation.speed_scale = 0.0
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var shot: Image = view.get_texture().get_image()
				shot.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(shot, Rect2i(0, 0, SIDE, SIDE), Vector2i(column, row) * SIDE)
		sheet.save_jpg("res://build/captures/poses_%s.jpg" % hero.id, 0.85)
		visual.queue_free()
	get_tree().quit()


## One row for each class, in the order in which the button goes through them.
func _chosen(view: SubViewport) -> void:
	var sheet: Image = Image.create(BIG * 4, BIG * Session.CLASSES.size(), false, Image.FORMAT_RGB8)
	for row: int in Session.CLASSES.size():
		var hero: HeroClass = Session.CLASSES[row]
		var visual: CharacterVisual = CharacterVisual.new()
		var model: Node = hero.model.instantiate()
		model.name = "Model"
		visual.add_child(model)
		view.add_child(visual)
		visual.show_sheet(Session.sheet(hero), hero)
		for pose: Array in PhotoPoses.OF[hero.id]:
			if not visual.has_clip(pose[0]):
				print("MISSING ", hero.id, " ", pose[0])
		for column: int in 4:
			PhotoPoses.strike(visual, hero.id, column)
			for i: int in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var shot: Image = view.get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(shot, Rect2i(0, 0, BIG, BIG), Vector2i(column, row) * BIG)
		visual.queue_free()
	sheet.save_jpg("res://build/captures/poses.jpg", 0.88)
