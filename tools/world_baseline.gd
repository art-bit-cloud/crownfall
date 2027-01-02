extends Node
## The same places, the same cameras and the same measures of the open world, to compare each step of the visual work with the one before.
## Everything is drawn at 1920x1080 in a picture of its own, so the window may stay small. Nothing of the game is changed.
## Usage: tools/world_baseline.sh <tag> <mode> [level=2] [view=wood ...]
##   photos   one picture of each place, in clear weather
##   foes     the bands of enemies among the plants, from where the hero would meet them
##   pieces   the trunk, the stump, the broken trunk and the boulder of art/meshy/world, and the small things of the ground, from near, two of each
##   wet      the same pictures after a long rain (view=...)
##   light    the same places with each way of lighting that this renderer has: picture and cost (view=...)
##   weather  the four weathers in three places: picture and cost
##   air      the sky and the mist of each moment of the weather: clear, mist, before the rain, rain and storm with a far bolt, after the rain (view=... now=...)
##   menu     the HUD and the pause over the rain
##   cost     milliseconds of the card and of the processor, draws and triangles of each place
##   levels   the same with each quality of graphics, in three places
##   parts    what each thing costs: the same picture with one of them turned off at a time
##   life     what answers to the hero: his path in the grass, a bush, prints, a puddle, the stream, crows, banners, smoke (only=...)
##   lifefilm frames of a walk in the tall grass, of crows that leave and of a rag in the storm (EXTRA="--fixed-fps 30"), and pictures of the smoke
##   lifecost the same places with what is alive on and off, turn by turn, so that other programs weigh on both
##   grades   the finish of the picture in each place and moment (shot=... weigh)
##   gradefilm frames of a storm that comes and of a walk to a grave, to see one finish go to the other (EXTRA="--fixed-fps 30")
##   walk     45 seconds along the road: how even the pictures come
##   memory   which folders hold the textures that are loaded, and the biggest ones

## Where the hero stands and where he looks. The camera is the one of the game.
const HERO: Dictionary[String, Array] = {
	"start": [Vector2(4, 497), Vector2(3, 540)],
	"entry": [Vector2(-3, 545), Vector2(-24, 590)],
	"camp": [Vector2(-30, 626), Vector2(-20, 645)],
	"ford": [Vector2(9, 700), Vector2(12, 730)],
	"wood": [Vector2(-26, 768), Vector2(-22, 800)],
	"ruin": [Vector2(20, 838), Vector2(40, 862)],
}
## Where a free eye is (height over the ground) and what it looks at.
const FREE: Dictionary[String, Array] = {
	"stream": [Vector3(34, 1.6, 722), Vector3(80, 0, 722)],
	"cliff": [Vector3(-70, 6, 640), Vector3(-150, 14, 660)],
	"slope": [Vector3(-96, 3, 612), Vector3(-160, 16, 640)],
	"above": [Vector3(-10, 70, 520), Vector3(10, 0, 720)],
	"far": [Vector3(30, 26, 930), Vector3(0, 0, 640)],
	"gate": [Vector3(8, 14, 470), Vector3(-6, 6, 640)],
	"south": [Vector3(0, 34, 700), Vector3(-20, 22, 960)],
	"west": [Vector3(60, 26, 660), Vector3(-170, 22, 700)],
	"east": [Vector3(-60, 30, 800), Vector3(170, 24, 740)],
	"gorge": [Vector3(100, 5, 712), Vector3(200, 8, 706)],
	"rockriver": [Vector3(-13.5, 1.7, 710.5), Vector3(-18.3, 0.7, 708.5)],
	"crag": [Vector3(-52, 3, 640), Vector3(-34, 8, 654)],
	"face": [Vector3(146, 3, 722), Vector3(172, 7, 748)],
	"ferns": [Vector3(-14, 1.7, 738), Vector3(-1, 0.4, 729)],
	"reeds": [Vector3(-60, 1.6, 733), Vector3(-76, 0.5, 727)],
	"log": [Vector3(57, 2.0, 611), Vector3(51, 0.2, 604)],
	"juniper": [Vector3(-160, 2.4, 868), Vector3(-151, 0.3, 860)],
	"deep": [Vector3(104, 1.7, 815), Vector3(92, 1.5, 796)],
	"road": [Vector3(-26, 1.7, 606), Vector3(-30.5, 0.0, 612)],
	"bend": [Vector3(-14, 2.2, 648), Vector3(0, 0.0, 670)],
	"track": [Vector3(5, 1.6, 746), Vector3(-6, 0.0, 758)],
	"fort": [Vector3(-80, 3.0, 556), Vector3(-104, 5.0, 537)],
	"bank": [Vector3(20, 1.7, 706), Vector3(28, 0.0, 716)],
	"firea": [Vector3(33, 2.2, 992), Vector3(24, 4, 960)],
	"fireb": [Vector3(112, 2.2, 796), Vector3(92, 6, 760)],
	"firec": [Vector3(-226, 2.2, 620), Vector3(-196, 6, 598)],
	"peaks": [Vector3(60, 20, 590), Vector3(110, 8, 640)],
	"roots": [Vector3(-97, 1.6, 779), Vector3(-106, 0.4, 771)],
}
const MOMENTS: Array[String] = ["limpo", "nevoa", "antes", "chuva", "tempestade", "depois"]
const ROAD: Array[Vector2] = [Vector2(3, 516), Vector2(-3, 542), Vector2(-20, 578), Vector2(-31, 614), Vector2(-12, 652), Vector2(9, 686), Vector2(14, 714), Vector2(4, 748), Vector2(-24, 782), Vector2(-20, 812), Vector2(8, 834)]
const SIZE: Vector2i = Vector2i(1920, 1080)
const SPEED: float = 7.5
const LEVELS: Array[String] = ["baixo", "medio", "alto", "ultra"]

var _main: Main
var _world: OpenWorld
var _room: SubViewport = SubViewport.new()
var _lens: Camera3D = Camera3D.new()
var _free: Camera3D = Camera3D.new()
var _tag: String


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	get_tree().create_timer(170.0).timeout.connect(func() -> void:
		print("BASELINE too long")
		get_tree().quit(1))
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	var words: PackedStringArray = OS.get_cmdline_user_args()
	_tag = words[1]
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await get_tree().process_frame
	_world = _main.field
	# the game shows its effects behind the curtain first: they would be in the pictures and in the measures
	while _main._curtain.visible:
		await get_tree().process_frame
	_main.expedition.beaten.fill(words[2] != "foes")
	_main.is_playing = false
	_main._update_mouse()
	_world.weather.is_held = true
	_make_room()
	await _set_level(_number(words, "level=", 2))
	print("BASELINE %s %s, %s, driver %s, Godot %s" % [_tag, words[2], RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version(), Engine.get_version_info()["string"]])
	match words[2]:
		"photos":
			await _photos(words)
		"wet":
			_world.weather.be(Weather.Kind.RAIN)
			_world.weather._next_bolt = 1000.0
			await _photos(words)
		"foes":
			for kind: int in Weather.NAMES.size():
				if words.has("now=" + Weather.NAMES[kind]):
					_world.weather.be(kind as Weather.Kind)
					_world.weather._next_bolt = 1000.0
			for i: int in 5:
				var at: Vector2 = Expedition.PACKS[i * 2][0]
				var from: Vector2 = at + (ROAD[4] - at).normalized() * 11.0
				_free.far = Main.FIELD_SIGHT
				_world.prepare(from)
				_main._put_hero(_world.ground_point(from.x, from.y) + Vector3.UP * 0.05, Vector3(at.x - from.x, 0.0, at.y - from.y).normalized(), false)
				_main.camera.make_current()
				_world._deep = -1.0
				for k: int in 70:
					await get_tree().process_frame
				await _shoot("foes%d" % i)
		"lifefilm":
			await _life_film()
		"lifecost":
			await _life_cost()
		"life":
			await _lives(words)
		"pieces":
			await _pieces()
		"light":
			await _lights(words)
		"grades":
			await _grades(words)
		"gradefilm":
			await _grade_film(words.has("only=grave"))
		"weather":
			await _weathers()
		"air":
			await _airs(words)
		"menu":
			process_mode = Node.PROCESS_MODE_ALWAYS
			await _stand("camp")
			_world.weather.be(Weather.Kind.RAIN)
			_world.weather._next_bolt = 1000.0
			get_tree().root.disable_3d = false
			await get_tree().create_timer(1.0).timeout
			for name_of: String in ["hud", "pausa"]:
				if name_of == "pausa":
					_main.screens.open(_main.pause_menu)
					await get_tree().create_timer(0.8, true).timeout
				await RenderingServer.frame_post_draw
				get_tree().root.get_texture().get_image().save_jpg("res://build/captures/mundo_%s_%s.jpg" % [_tag, name_of], 0.93)
		"cost":
			for view: String in _views(words):
				await _stand(view)
				await _weigh(view, "tudo", 60)
			_memory()
		"levels":
			for level: int in 4:
				await _set_level(level)
				for view: String in ["start", "ford", "wood"]:
					await _stand(view)
					await _weigh(view, LEVELS[level], 50)
				_memory()
		"parts":
			for view: String in ["start", "wood"]:
				await _parts(view)
		"walk":
			await _walk()
		"memory":
			await _stand("camp")
			_memory()
			_who_holds()
	print("BASELINE done")
	get_tree().quit()


## The picture of 1920x1080 that is measured and saved. The window itself draws no 3D, so the card is not asked twice.
func _make_room() -> void:
	_room.size = SIZE
	_room.world_3d = get_viewport().find_world_3d()
	_room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_room)
	_room.add_child(_lens)
	_lens.make_current()
	_free.far = Main.FIELD_SIGHT
	_free.fov = 62.0
	add_child(_free)
	RenderingServer.viewport_set_measure_render_time(_room.get_viewport_rid(), true)


func _process(_delta: float) -> void:
	var eye: Camera3D = get_tree().root.get_camera_3d()
	if eye == null or not _room.is_inside_tree():
		return
	_lens.global_transform = eye.get_global_transform_interpolated()
	_lens.reset_physics_interpolation()
	_lens.fov = eye.fov
	_lens.near = eye.near
	_lens.far = eye.far
	_lens.cull_mask = eye.cull_mask
	_lens.attributes = eye.attributes


func _set_level(level: int) -> void:
	Settings.graphics_quality = level
	Settings.graphics_changed.emit()
	_main.arena.set_away(true)
	var view: Viewport = get_tree().root
	view.disable_3d = false
	_world.wake(_main.player)
	_room.msaa_3d = view.msaa_3d
	_room.screen_space_aa = view.screen_space_aa
	_room.use_debanding = view.use_debanding
	_room.positional_shadow_atlas_size = view.positional_shadow_atlas_size
	view.disable_3d = true
	for i: int in 10:
		await get_tree().process_frame


func _views(words: PackedStringArray) -> Array:
	var asked: Array = Array(words).filter(func(word: String) -> bool: return word.begins_with("view=")).map(func(word: String) -> String: return word.trim_prefix("view="))
	return asked if not asked.is_empty() else HERO.keys() + FREE.keys()


static func _number(words: PackedStringArray, start: String, other: int) -> int:
	for word: String in words:
		if word.begins_with(start):
			return int(word.trim_prefix(start))
	return other


func _stand(view: String) -> void:
	if HERO.has(view):
		var from: Vector2 = HERO[view][0]
		var to: Vector2 = HERO[view][1]
		_world.prepare(from)
		_main._put_hero(_world.ground_point(from.x, from.y) + Vector3.UP * 0.05, Vector3(to.x - from.x, 0.0, to.y - from.y).normalized(), false)
		_main.player.visual.show()
		_main.camera.make_current()
	else:
		var from: Vector3 = FREE[view][0]
		var to: Vector3 = FREE[view][1]
		_world.prepare(Vector2(from.x, from.z))
		_main._put_hero(_world.ground_point(from.x, from.z) + Vector3.UP * 0.05, Vector3(to.x - from.x, 0.0, to.z - from.z).normalized(), false)
		_main.player.visual.hide()
		_free.look_at_from_position(_world.ground_point(from.x, from.z) + Vector3.UP * from.y, _world.ground_point(to.x, to.z) + Vector3.UP * to.y)
		_free.make_current()
	_world.weather.be(_world.weather.kind)
	_world._deep = -1.0
	for i: int in 60:
		await get_tree().process_frame


func _shoot(title: String) -> void:
	await RenderingServer.frame_post_draw
	_room.get_texture().get_image().save_jpg("res://build/captures/mundo_%s_%s.jpg" % [_tag, title], 0.93)


func _photos(words: PackedStringArray) -> void:
	for view: String in _views(words):
		await _stand(view)
		for i: int in 60:
			await get_tree().process_frame
		await _shoot(view)


## Each one over the light of the game as it is, and back to it at the end of each place.
const WAYS: Dictionary[String, Dictionary] = {
	"hoje": {},
	"ssil": {"ssil_enabled": true, "ssil_radius": 6.0, "ssil_intensity": 1.0},
	"sdfgi": {"sdfgi_enabled": true, "sdfgi_use_occlusion": true, "sdfgi_energy": 1.0, "sdfgi_min_cell_size": 0.4, "sdfgi_cascades": 4, "ambient_light_energy": 0.35},
	"ssr": {"ssr_enabled": true, "ssr_max_steps": 32},
	"agx": {"tonemap_mode": Environment.TONE_MAPPER_AGX, "tonemap_exposure": 1.35},
	"aces": {"tonemap_mode": Environment.TONE_MAPPER_ACES, "tonemap_exposure": 0.95},
	"sombra": {"ambient_light_energy": 0.42, "ssao_radius": 1.6, "ssao_intensity": 2.6, "ssao_light_affect": 0.12},
	"antes": {"tonemap_mode": Environment.TONE_MAPPER_FILMIC, "tonemap_exposure": 1.05, "adjustment_contrast": 1.06, "adjustment_saturation": 0.96, "adjustment_color_correction": null, "ambient_light_source": Environment.AMBIENT_SOURCE_SKY, "ambient_light_energy": 0.62, "ssao_radius": 0.9, "ssao_intensity": 1.6, "ssao_light_affect": 0.0, "ssao_detail": 0.5, "ssil_enabled": false, "volumetric_fog_density": 0.0042, "glow_intensity": 0.35, "sun:light_energy": 2.7, "sun:light_color": Color(1.0, 0.78, 0.55), "field_shade": 0.0},
}


func _lights(words: PackedStringArray) -> void:
	var air: Environment = _world._air
	for view: String in _views(words):
		await _stand(view)
		var asked: Array = Array(words).filter(func(word: String) -> bool: return word.begins_with("way=")).map(func(word: String) -> String: return word.trim_prefix("way="))
		for way: String in (asked if not asked.is_empty() else WAYS.keys()):
			var before: Dictionary = {}
			for word: String in WAYS[way]:
				if word.begins_with("field_"):
					RenderingServer.global_shader_parameter_set(word, WAYS[way][word])
					continue
				var on: Object = _world.get_node(^"Sun") if word.begins_with("sun:") else air
				before[word] = on.get(word.trim_prefix("sun:"))
				on.set(word.trim_prefix("sun:"), WAYS[way][word])
			for i: int in (90 if way == "sdfgi" else 12):
				await get_tree().process_frame
			await _weigh(view, way, 40)
			await _shoot("%s_%s" % [view, way])
			RenderingServer.global_shader_parameter_set(&"field_shade", Weather.CLOUD_SHADE)
			for word: String in before:
				(_world.get_node(^"Sun") if word.begins_with("sun:") else air).set(word.trim_prefix("sun:"), before[word])


## Name of the picture, where, the weather, whether it is night and the stage of the Fracture. "tomb": some steps before a grave of the secrets.
const GRADES: Dictionary[String, Array] = {
	"dia_vale": ["start", 0, false, 0], "dia_campo": ["camp", 0, false, 0], "dia_bosque": ["wood", 0, false, 0],
	"noite_vale": ["start", 0, true, 0], "noite_campo": ["camp", 0, true, 0],
	"tempestade_campo": ["camp", 3, false, 0], "tempestade_vau": ["ford", 3, false, 0],
	"maldita_tumulo": ["tomb", 0, false, 0], "maldita_fratura": ["start", 0, false, 7],
}


## The finish of the picture in each place and moment.
func _grades(words: PackedStringArray) -> void:
	var edge: CanvasLayer = CanvasLayer.new()
	var dark: ColorRect = Grade._edge.duplicate()
	dark.material = Grade._edge.material
	edge.add_child(dark)
	_room.add_child(edge)
	var panel: FracturePanel = FracturePanel.new()
	_world.fracture.add_child(panel)
	for title: String in GRADES:
		if not Array(words).filter(func(word: String) -> bool: return word.begins_with("shot=")).is_empty() and not words.has("shot=" + title):
			continue
		var shot: Array = GRADES[title]
		_world.weather.be(shot[1] as Weather.Kind)
		_world.weather._next_bolt = 1000.0
		_world.weather._next_glimmer = 1000.0
		_world.fracture.hold(shot[3])
		panel.be_night(shot[2])
		if shot[0] == "tomb":
			var site: SecretSite = get_tree().get_nodes_in_group(&"cursed").filter(func(one: Node) -> bool: return one is TombSite)[0]
			var from: Vector2 = site.at + Vector2(1.5, -5.0)
			_world.prepare(from)
			_main._put_hero(_world.ground_point(from.x, from.y) + Vector3.UP * 0.05, Vector3(-1.5, 0.0, 6.5).normalized(), false)
			_main.player.visual.show()
			_main.camera.make_current()
			_world._deep = -1.0
			for i: int in 90:
				await get_tree().process_frame
		else:
			await _stand(shot[0])
		Grade.snap()
		dark.show()
		for i: int in 14:
			await get_tree().process_frame
		if words.has("weigh"):
			await _weigh(title, "cor", 60)
		await _shoot(title)


## One finish going to the other, as who plays sees it: a storm that comes, three times faster, and the hero who walks to a grave and back.
func _grade_film(only_grave: bool) -> void:
	DirAccess.make_dir_recursive_absolute("res://build/captures/cor")
	var edge: CanvasLayer = CanvasLayer.new()
	var dark: ColorRect = Grade._edge.duplicate()
	dark.material = Grade._edge.material
	edge.add_child(dark)
	_room.add_child(edge)
	dark.show()
	_world.weather.be(Weather.Kind.CLEAR)
	await _stand("camp")
	Grade.snap()
	_world.weather._next_bolt = 1000.0
	var frame: int = 420 if only_grave else 0
	for i: int in (0 if only_grave else 30):
		frame = await _keep(frame)
	_world.weather.turn_to(Weather.Kind.STORM)
	for i: int in (0 if only_grave else int(Weather.CHANGE_SECONDS * 10.0) + 30):
		for skip: int in 2:
			_still_foes()
			await get_tree().process_frame
		frame = await _keep(frame)
	_world.weather.be(Weather.Kind.CLEAR)
	var site: SecretSite = get_tree().get_nodes_in_group(&"cursed").filter(func(one: Node) -> bool: return one is TombSite)[0]
	_world.prepare(site.at)
	for i: int in 30:
		await get_tree().process_frame
	# the way with nothing in front of the eye
	var ahead: Vector2 = Vector2.UP
	var best: int = 1000
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = 2.4
	var asked: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	asked.shape = ball
	for turn: int in 32:
		var way: Vector2 = Vector2.from_angle(TAU * turn / 32.0)
		var touched: int = 0
		for far: int in range(8, 42, 3):
			var spot: Vector2 = site.at - way * far
			asked.transform.origin = _world.ground_point(spot.x, spot.y) + Vector3.UP * 3.6
			touched += _world.get_world_3d().direct_space_state.intersect_shape(asked, 8).size()
		if touched < best:
			best = touched
			ahead = way
	print("COR caminho ", ahead, " toques ", best)
	var at: Vector2 = site.at - ahead * 34.0
	_world.prepare(at)
	_main._put_hero(_world.ground_point(at.x, at.y) + Vector3.UP * 0.05, Vector3(ahead.x, 0.0, ahead.y), false)
	_main.player.visual.show()
	_free.fov = 58.0
	_free.make_current()
	_world._deep = -1.0
	for i: int in 60:
		_still_foes()
		await get_tree().process_frame
	Grade.snap()
	_main.player.process_mode = Node.PROCESS_MODE_DISABLED
	var steps: AnimationPlayer = _main.player.visual._animation
	steps.process_mode = Node.PROCESS_MODE_ALWAYS
	steps.play(&"run")
	while at.distance_to(site.at) > 7.0:
		at += ahead * 4.6 / 30.0
		var here: Vector3 = _world.ground_point(at.x, at.y)
		_main.player.global_position = here + Vector3.UP * 0.02
		_main.player.reset_physics_interpolation()
		_free.look_at_from_position(here + Vector3(-ahead.x * 5.0, 2.6, -ahead.y * 5.0), here + Vector3(ahead.x * 3.0, 1.0, ahead.y * 3.0))
		_still_foes()
		frame = await _keep(frame)
	steps.play(&"idle", 0.2)
	for i: int in 110:
		_still_foes()
		frame = await _keep(frame)


func _keep(frame: int) -> int:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image: Image = _room.get_texture().get_image()
	image.resize(960, 540, Image.INTERPOLATE_BILINEAR)
	image.save_jpg("res://build/captures/cor/%04d.jpg" % frame, 0.9)
	if frame % 15 == 0:
		print("COR %d tempestade %.2f maldita %.2f" % [frame, Grade.leaning[&"storm"], Grade.leaning[&"cursed"]])
	return frame + 1


func _weathers() -> void:
	for view: String in ["camp", "ford", "ruin"]:
		for kind: int in Weather.NAMES.size():
			_world.weather.be(kind)
			_world.weather._next_bolt = 1000.0
			await _stand(view)
			await _weigh(view, Weather.NAMES[kind], 50)
			await _shoot("%s_%s" % [view, Weather.NAMES[kind]])


func _airs(words: PackedStringArray) -> void:
	var asked: Array = Array(words).filter(func(word: String) -> bool: return word.begins_with("now=")).map(func(word: String) -> String: return word.trim_prefix("now="))
	var weather: Weather = _world.weather
	for view: String in _views(words):
		await _stand(view)
		for moment: String in (asked if not asked.is_empty() else MOMENTS):
			weather.be({"nevoa": Weather.Kind.MIST, "chuva": Weather.Kind.RAIN, "tempestade": Weather.Kind.STORM}.get(moment, Weather.Kind.CLEAR))
			weather._next_bolt = 1000.0
			weather._next_glimmer = 1000.0
			if moment == "antes":
				weather.now = Weather._between(Weather.LOOKS[Weather.Kind.CLEAR], Weather.LOOKS[Weather.Kind.RAIN], 0.42)
			elif moment == "depois":
				weather.wet = 0.6
				weather.pool = 0.9
			weather._told.x = -1.0
			for i: int in 40:
				await get_tree().process_frame
			if moment == "chuva" or moment == "tempestade":
				var ahead: Vector3 = -_lens.global_basis.z
				weather._clouds.set_shader_parameter(&"far_at", Vector3(ahead.x, 0.0, ahead.z).normalized().rotated(Vector3.UP, 0.25))
				weather._glow(0.9)
				await get_tree().process_frame
				await get_tree().process_frame
			await _shoot("%s_%s" % [view, moment])
			weather._glow(0.0)


## The middle of the times of the card, of the processor that draws, and of the whole picture.
func _weigh(view: String, title: String, pictures: int) -> float:
	var rid: RID = _room.get_viewport_rid()
	var card: PackedFloat32Array = []
	var draw: PackedFloat32Array = []
	var whole: PackedFloat32Array = []
	for i: int in 8:
		await get_tree().process_frame
	var last: int = Time.get_ticks_usec()
	for i: int in pictures:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		whole.append((now - last) / 1000.0)
		last = now
		card.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		draw.append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu())
	for times: PackedFloat32Array in [card, draw, whole]:
		times.sort()
	print("PESO %-6s %-22s placa %6.2f ms  desenho %5.2f ms  quadro %6.2f ms  %5.2f M tri  %5d desenhos" % [view, title, card[card.size() / 2], draw[draw.size() / 2], whole[whole.size() / 2],
			_room.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000000.0 + _room.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000000.0,
			_room.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME) + _room.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)])
	return card[card.size() / 2]


func _memory() -> void:
	print("MEMORIA video %d MB, texturas %d MB, malhas %d MB, nos %d" % [Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])


## The size of each texture that is loaded now, from its measures and its format.
func _who_holds() -> void:
	var folders: Dictionary[String, float] = {}
	var each: Array[Array] = []
	var todo: Array[String] = ["res://"]
	while not todo.is_empty():
		var folder: String = todo.pop_back()
		for name: String in DirAccess.get_directories_at(folder):
			if not name.begins_with(".") and name != "build":
				todo.append(folder.path_join(name))
		for name: String in DirAccess.get_files_at(folder):
			var path: String = folder.path_join(name).trim_suffix(".import")
			if not (name.ends_with(".import") or name.ends_with(".res") or name.ends_with(".tres")) or not ResourceLoader.has_cached(path):
				continue
			var held: Texture2D = ResourceLoader.load(path) as Texture2D
			if held == null:
				continue
			var format: Image.Format = RenderingServer.texture_get_format(held.get_rid())
			var size: float = held.get_width() * held.get_height() * _bytes(format) * (1.333 if held.has_mipmaps() else 1.0) / 1048576.0
			folders[folder] = folders.get(folder, 0.0) + size
			each.append([size, path, held.get_width(), held.get_height(), format])
	var names: Array = folders.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return folders[a] > folders[b])
	var plain: float = 0.0
	for one: Array in each:
		if one[4] < Image.FORMAT_DXT1:
			plain += one[0]
	var whole: float = 0.0
	for name: String in names:
		whole += folders[name]
	print("TEXTURAS %d carregadas, %d MB, sendo %d MB sem compressao" % [each.size(), whole, plain])
	for name: String in names.slice(0, 40):
		print("PASTA %7.1f MB  %s" % [folders[name], name])
	each.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for one: Array in each.slice(0, 25):
		print("TEXTURA %6.1f MB  %s  %dx%d formato %d" % one)


func _bytes(format: Image.Format) -> float:
	match format:
		Image.FORMAT_DXT1, Image.FORMAT_RGTC_R, Image.FORMAT_ETC2_RGB8:
			return 0.5
		Image.FORMAT_DXT3, Image.FORMAT_DXT5, Image.FORMAT_RGTC_RG, Image.FORMAT_BPTC_RGBA, Image.FORMAT_BPTC_RGBF, Image.FORMAT_BPTC_RGBFU, Image.FORMAT_DXT5_RA_AS_RG, Image.FORMAT_L8, Image.FORMAT_R8:
			return 1.0
		Image.FORMAT_LA8, Image.FORMAT_RG8, Image.FORMAT_RH:
			return 2.0
		Image.FORMAT_RGBAH, Image.FORMAT_RGF:
			return 8.0
		Image.FORMAT_RGBAF:
			return 16.0
	return 4.0


func _parts(view: String) -> void:
	await _stand(view)
	var whole: float = await _weigh(view, "tudo", 60)
	var kinds: Dictionary[String, Array] = {}
	for node: Node in _world.find_children("*", "GeometryInstance3D", true, false):
		if (node as Node3D).visible:
			var kind: String = _kind(node)
			if not kinds.has(kind):
				kinds[kind] = []
			kinds[kind].append(node)
	for kind: String in kinds:
		for node: Node3D in kinds[kind]:
			node.layers = 0
		_cost(view, kind, whole, await _weigh(view, "sem " + kind, 24))
		for node: Node3D in kinds[kind]:
			node.layers = 1
	var air: Environment = _world.air()
	var sun: DirectionalLight3D = _world.get_node(^"Sun")
	for what: StringName in [&"ssao_enabled", &"volumetric_fog_enabled", &"fog_enabled", &"glow_enabled"]:
		air.set(what, false)
		_cost(view, what, whole, await _weigh(view, "sem " + what, 24))
		air.set(what, true)
	sun.shadow_enabled = false
	_cost(view, "sombra do sol", whole, await _weigh(view, "sem sombra", 24))
	sun.shadow_enabled = true
	var smooth: Viewport.MSAA = _room.msaa_3d
	_room.msaa_3d = Viewport.MSAA_DISABLED
	_cost(view, "MSAA", whole, await _weigh(view, "sem MSAA", 24))
	_room.msaa_3d = smooth
	# what the usual tools for a more real light would add, only to know their price before any choice
	for what: StringName in [&"ssil_enabled", &"ssr_enabled", &"sdfgi_enabled"]:
		air.set(what, true)
		for i: int in 30:
			await get_tree().process_frame
		_cost(view, "ligar " + what, await _weigh(view, "com " + what, 24), whole)
		air.set(what, false)


func _cost(view: String, title: String, whole: float, without: float) -> void:
	print("CUSTO %-6s %-28s %6.2f ms" % [view, title, whole - without])


func _kind(node: Node) -> String:
	var path: String = String(_world.get_path_to(node))
	for word: String in ["Grass", "Pines_", "Under_", "Rock_", "Ruin", "Castle", "Weather", "Mist"]:
		if word in path:
			return word
	return path.get_slice("/", 0).rstrip("0123456789_") + ("/Trees" if "Trees_" in path else "") + ("/Ground" if "Ground" in path and path.begins_with("Piece") else "")


## The hero is carried along the road at the speed of his run: the pieces of the land come in as they do in the game.
func _walk() -> void:
	_world.prepare(ROAD[0])
	_main.camera.make_current()
	_main._put_hero(_world.ground_point(ROAD[0].x, ROAD[0].y), Vector3(ROAD[1].x - ROAD[0].x, 0.0, ROAD[1].y - ROAD[0].y).normalized(), false)
	for i: int in 60:
		await get_tree().process_frame
	var times: PackedFloat32Array = []
	var card: PackedFloat32Array = []
	var slow: Array[String] = []
	var at: Vector2 = ROAD[0]
	var leg: int = 1
	var last: int = Time.get_ticks_usec()
	var before: int = _world.pieces.size()
	while leg < ROAD.size():
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		var took: float = (now - last) / 1000.0
		last = now
		times.append(took)
		card.append(RenderingServer.viewport_get_measured_render_time_gpu(_room.get_viewport_rid()))
		if took > 25.0:
			slow.append("%.0f ms em (%.0f, %.0f), %d pedacos antes, %d depois" % [took, at.x, at.y, before, _world.pieces.size()])
		before = _world.pieces.size()
		at = at.move_toward(ROAD[leg], SPEED * minf(took / 1000.0, 0.1))
		if at.is_equal_approx(ROAD[leg]):
			leg += 1
			if leg == ROAD.size():
				break
		_main.player.global_position = _world.ground_point(at.x, at.y) + Vector3.UP * 0.05
		_main.player.reset_physics_interpolation()
		_main.camera_rig.look_to_open(Vector3(ROAD[leg].x - at.x, 0.0, ROAD[leg].y - at.y).normalized(), Main.FIELD_PITCH)
	times.sort()
	card.sort()
	print("ANDAR %d quadros: meio %.2f ms, 95%% ate %.2f, 99%% ate %.2f, pior %.2f; placa meio %.2f, 95%% ate %.2f" % [times.size(), times[times.size() / 2], times[int(times.size() * 0.95)], times[int(times.size() * 0.99)], times[-1], card[card.size() / 2], card[int(card.size() * 0.95)]])
	for line: String in slow:
		print("LENTO ", line)


func _pieces() -> void:
	for kind: Array in [["prop_log", 5.5, 0.4], ["prop_stump", 3.6, 0.5], ["prop_snag", 9.0, 3.0], ["prop_rock", 7.0, 1.0], ["litter_pebbles", 2.4, 0.0], ["litter_stones", 2.6, 0.1], ["litter_leaves", 2.4, 0.0], ["litter_twigs", 2.4, 0.0]]:
		_world.prepare(Vector2(0, 720))
		var found: Array[Vector3] = []
		for node: Node in _world.find_children("*", "GeometryInstance3D", true, false):
			var single: MeshInstance3D = node as MeshInstance3D
			var many: MultiMeshInstance3D = node as MultiMeshInstance3D
			if single and single.mesh and single.mesh.resource_path.ends_with(kind[0] + ".res") and single.scale.x > 1.0:
				found.append(_world.to_local(single.global_position))
			elif many and many.multimesh.mesh.resource_path.ends_with(kind[0] + ".res"):
				for i: int in many.multimesh.instance_count:
					found.append(_world.to_local(many.global_transform * many.multimesh.get_instance_transform(i).origin))
		found.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(Vector3(0, 0, 700)) < b.distance_to(Vector3(0, 0, 700)))
		for k: int in mini(2, found.size()):
			var to: Vector3 = found[(k * 2 + (7 if kind[0] == "prop_rock" else 0)) % found.size()]
			# from the side of the road, where a hero would come from
			var way: Vector2 = (Vector2(0, 700) - Vector2(to.x, to.z)).normalized()
			var at: Vector2 = Vector2(to.x, to.z) + way * float(kind[1])
			_free.far = Main.FIELD_SIGHT
			_main._put_hero(_world.ground_point(at.x + way.y * 1.4, at.y - way.x * 1.4) + Vector3.UP * 0.05, Vector3(-way.x, 0.0, -way.y), false)
			_free.look_at_from_position(_world.ground_point(at.x, at.y) + Vector3.UP * 1.8, _world.to_global(to) + Vector3.UP * float(kind[2]))
			_free.make_current()
			_world._deep = -1.0
			for i: int in 70:
				await get_tree().process_frame
			await _shoot("%s%d" % [kind[0], k])


## The hero is carried along a line, as in the walk, and the picture is taken while things still move.
func _lives(words: PackedStringArray) -> void:
	var life: WorldLife = _world.life
	var only: Array = Array(words).filter(func(word: String) -> bool: return word.begins_with("only=")).map(func(word: String) -> String: return word.trim_prefix("only="))
	var soft: Vector2 = _find(Vector2(-15, 566), func(at: Vector2) -> bool: return life._read(life._life, at).g < 0.15 and life._read(life._life, at + Vector2(0, 3)).g < 0.15 and life.soft_at(at) > 0.5 and life.soft_at(at + Vector2(0, 3)) > 0.5 and life.puddle_at(at) < -0.05 and life.puddle_at(at + Vector2(0, 2)) < -0.05)
	var pool: Vector2 = _find(Vector2(9, 686), func(at: Vector2) -> bool: return life.puddle_at(at) > 0.12)
	# the bush nearest to the camp
	var bush: Vector2 = Vector2.INF
	_world.prepare(Vector2(0, 600))
	for piece: Node3D in _world.pieces.values():
		for part: Node in piece.get_children():
			if part is MultiMeshInstance3D and "bush" in (part as MultiMeshInstance3D).multimesh.mesh.resource_path:
				var many: MultiMesh = (part as MultiMeshInstance3D).multimesh
				for i: int in many.instance_count:
					var there: Vector3 = _world.to_local((part as Node3D).global_transform * many.get_instance_transform(i).origin)
					if Vector2(there.x, there.z).distance_to(Vector2(0, 600)) < bush.distance_to(Vector2(0, 600)) and life._read(life._life, Vector2(there.x, there.z)).g < 0.1:
						bush = Vector2(there.x, there.z)
	var shots: Array[Array] = [
		["grama", Weather.Kind.CLEAR, bush + Vector2(-2, -9), bush + Vector2(-2, -3.5), Vector3(-1.0, 3.8, -5.0)],
		["arbusto", Weather.Kind.CLEAR, bush - Vector2(3, 0), bush + Vector2(0.9, 0), Vector3(-1.6, 2.0, -2.2)],
		["pegadas", Weather.Kind.RAIN, soft - Vector2(0, 2), soft + Vector2(0, 3), Vector3(0.9, 1.5, -2.4)],
		["poca", Weather.Kind.RAIN, pool - Vector2(0, 2), pool, Vector3(1.3, 1.0, 1.9)],
		["riacho", Weather.Kind.CLEAR, Vector2(12, 706), Vector2(13.5, 713), Vector3(2.4, 1.3, 2.4)],
		["corvos", Weather.Kind.CLEAR, WorldLife.CROWS[1] + Vector2(6, -34), WorldLife.CROWS[1] + Vector2(1, -7), Vector3(1.0, 2.0, -3.6)],
		["pano", Weather.Kind.CLEAR, WorldLife.BANNERS[1] + Vector2(2, -5), WorldLife.BANNERS[1] + Vector2(2, -2), Vector3(1.6, 1.5, -4.0)],
		["pano_tempestade", Weather.Kind.STORM, WorldLife.BANNERS[1] + Vector2(2, -5), WorldLife.BANNERS[1] + Vector2(2, -2), Vector3(1.6, 1.5, -4.0)]]
	for shot: Array in shots:
		if not only.is_empty() and shot[0] not in only:
			continue
		_world.weather.be(shot[1])
		_world.weather._next_bolt = 1000.0
		_world.weather._next_glimmer = 1000.0
		_world.prepare(shot[2])
		_world._deep = -1.0
		var from: Vector2 = shot[2]
		var to: Vector2 = shot[3]
		var ahead: Vector3 = Vector3(to.x - from.x, 0.0, to.y - from.y).normalized()
		_main._put_hero(_world.ground_point(from.x, from.y) + Vector3.UP * 0.05, ahead, false)
		_main.player.visual.show()
		_free.fov = 55.0
		_free.look_at_from_position(_world.ground_point(to.x, to.y) + shot[4], _world.ground_point(to.x, to.y) + Vector3.UP * 0.55)
		_free.make_current()
		for i: int in 50:
			await get_tree().process_frame
		var at: Vector2 = from
		var step: float = 0.0
		while not at.is_equal_approx(to):
			await get_tree().process_frame
			var gone: float = 4.5 * minf(get_process_delta_time(), 0.05)
			at = at.move_toward(to, gone)
			step += gone
			_main.player.global_position = _world.ground_point(at.x, at.y) + Vector3.UP * 0.02
			_main.player.reset_physics_interpolation()
			if step > 0.85:
				step = 0.0
				_main.player.visual.stepped.emit(true)
		if shot[0] in ["poca", "riacho"]:
			_main.player.visual.stepped.emit(true)
		for i: int in (30 if shot[0] == "corvos" else 8):
			await get_tree().process_frame
		if shot[0] == "corvos":
			_free.look_at(_world.ground_point(WorldLife.CROWS[1].x, WorldLife.CROWS[1].y) + Vector3.UP * 1.5)
			await get_tree().create_timer(0.7).timeout
		await _shoot("vida_" + shot[0])
		if shot[0] in ["grama", "arbusto"]:
			life.set_process(false)
			life._press(true)
			for i: int in 3:
				await get_tree().process_frame
			await _shoot("vida_" + shot[0] + "_sem")
			life.set_process(true)
		if shot[0] == "pegadas":
			for i: int in 3:
				var mark: Transform3D = life._prints.multimesh.get_instance_transform(life._next_print - 1 - i)
				var there: Vector3 = _world.to_local(mark.origin)
				print("MARCA %s, chao desenhado %.3f, dados %s" % [there, _world.height(there.x, there.z), life._prints.multimesh.get_instance_custom_data(life._next_print - 1 - i)])
			var middle: Vector3 = _world.ground_point(to.x, to.y - 1.3)
			_main.player.visual.hide()
			_free.look_at_from_position(middle + Vector3(0.5, 1.7, -1.5), middle)
			for i: int in 6:
				await get_tree().process_frame
			await _shoot("vida_pegadas_perto")
			var paint: ShaderMaterial = life._prints.multimesh.mesh.surface_get_material(0)
			var plain: Shader = paint.shader
			if "red" in words:
				var red: Shader = Shader.new()
				red.code = plain.code.replace("ALPHA = (", "ALBEDO = vec3(1.0, 0.0, 0.0); ALPHA = 1.0 + 0.0 * (")
				paint.shader = red
				for i: int in 6:
					await get_tree().process_frame
				await _shoot("vida_pegadas_vermelho")
				paint.shader = plain
		print("TRILHA ", range(8).map(func(i: int) -> String: return "%.2f" % WorldLife.lies(life._clock - life._path[i].z)))
		print("VIDA %s: pegadas %d, aneis %d, em %s, molhado %.2f" % [shot[0], life._next_print, life._next_ripple, to, _world.weather.pool])
	print("LUGARES barro %s poca %s" % [soft, pool])


## The nearest place of the stretch to another one that is as asked, after a long rain.
func _find(from: Vector2, asked: Callable) -> Vector2:
	_world.weather.be(Weather.Kind.RAIN)
	for far: int in range(0, 90):
		for turn: int in 24:
			var at: Vector2 = from + Vector2(far * 0.7, 0.0).rotated(TAU * turn / 24.0)
			if at.y > 545.0 and asked.call(at):
				return at
	return from


func _life_cost() -> void:
	var life: WorldLife = _world.life
	for view: String in ["camp", "ford", "ruin"]:
		await _stand(view)
		for kind: Weather.Kind in [Weather.Kind.CLEAR, Weather.Kind.STORM]:
			_world.weather.be(kind)
			_world.weather._next_bolt = 1000.0
			var whole: Array[PackedFloat32Array] = [[], []]
			var card: Array[PackedFloat32Array] = [[], []]
			for turn: int in 10:
				var on: int = turn % 2
				life.visible = on == 1
				life.process_mode = Node.PROCESS_MODE_INHERIT if on == 1 else Node.PROCESS_MODE_DISABLED
				if on == 0:
					life._press(true)
				else:
					for i: int in WorldLife.PATH:
						life._path[i] = Vector3(_main.player.global_position.x + i * 0.6, _main.player.global_position.z, life._clock + 100.0)
				for i: int in 12:
					await get_tree().process_frame
				var last: int = Time.get_ticks_usec()
				for i: int in 60:
					await get_tree().process_frame
					var now: int = Time.get_ticks_usec()
					whole[on].append((now - last) / 1000.0)
					last = now
					card[on].append(RenderingServer.viewport_get_measured_render_time_gpu(_room.get_viewport_rid()))
			for on: int in 2:
				whole[on].sort()
				card[on].sort()
			print("VIVO %s %s: quadro %.2f -> %.2f ms, placa %.2f -> %.2f ms" % [view, Weather.NAMES[kind], whole[0][150], whole[1][150], card[0][150], card[1][150]])


func _life_film() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/captures/vida")
	var crow: Vector2 = WorldLife.CROWS[1]
	var rag: Vector2 = WorldLife.BANNERS[1]
	var soft: Vector2 = Vector2(-15, 566)
	# kind of weather, from, to, where the eye is from the hero, seconds that it stays after
	var takes: Array[Array] = [
		[Weather.Kind.CLEAR, Vector2(17, 594), Vector2(17, 609), Vector3(-1.2, 3.2, -4.6), 2.5],
		[Weather.Kind.CLEAR, crow + Vector2(6, -22), crow + Vector2(1, -4), Vector3(1.0, 2.1, -4.2), 2.0],
		[Weather.Kind.RAIN, soft - Vector2(0, 3), soft + Vector2(0, 9), Vector3(1.8, 1.7, -3.2), 1.0],
		[Weather.Kind.STORM, rag + Vector2(3, -4), rag + Vector2(3, -2), Vector3(1.4, 1.6, -4.2), 3.0]]
	var frame: int = 0
	var steps: AnimationPlayer = _main.player.visual._animation
	for take: Array in takes:
		_world.weather.be(take[0])
		_world.weather._next_bolt = 1000.0
		_world.prepare(take[1])
		_world._deep = -1.0
		var at: Vector2 = take[1]
		var ahead: Vector2 = (take[2] - take[1]).normalized()
		_main._put_hero(_world.ground_point(at.x, at.y) + Vector3.UP * 0.05, Vector3(ahead.x, 0.0, ahead.y), false)
		_main.player.visual.show()
		_free.fov = 58.0
		_free.make_current()
		var left: float = take[4]
		var gone: float = 0.0
		for i: int in 40:
			_still_foes()
			await get_tree().process_frame
		print("VIDA DO HEROI ", _main.player.health)
		_main.player.process_mode = Node.PROCESS_MODE_DISABLED
		steps.process_mode = Node.PROCESS_MODE_ALWAYS
		steps.play(&"run" if steps.has_animation(&"run") else steps.current_animation)
		while left > 0.0:
			_still_foes()
			await get_tree().process_frame
			if at.is_equal_approx(take[2]):
				left -= 1.0 / 30.0
				if steps.current_animation != &"idle" and steps.has_animation(&"idle"):
					steps.play(&"idle", 0.2)
			else:
				at = at.move_toward(take[2], 4.6 / 30.0)
				gone += 4.6 / 30.0
				if gone > 1.45:
					gone = 0.0
					_main.player.visual.stepped.emit(true)
			var here: Vector3 = _world.ground_point(at.x, at.y)
			_main.player.global_position = here + Vector3.UP * 0.02
			_main.player.reset_physics_interpolation()
			_main.player.velocity = Vector3(ahead.x, 0.0, ahead.y) * 4.6
			_free.look_at_from_position(here + (take[3] as Vector3), here + Vector3(ahead.x, 1.0, ahead.y))
			await RenderingServer.frame_post_draw
			var image: Image = _room.get_texture().get_image()
			image.resize(960, 540, Image.INTERPOLATE_BILINEAR)
			image.save_jpg("res://build/captures/vida/%04d.jpg" % frame, 0.9)
			frame += 1
		_main.player.process_mode = Node.PROCESS_MODE_INHERIT
	_main.player.visual.hide()
	print("ANIMACOES ", steps.get_animation_list())
	_world.weather.be(Weather.Kind.CLEAR)
	for i: int in WorldLife.SMOKES.size():
		var smoke: Vector3 = WorldLife.SMOKES[i]
		var from: Vector2 = [Vector2(-15, 566), Vector2(-24, 632), Vector2(-26, 588)][i]
		_world.prepare(from)
		_main._put_hero(_world.ground_point(from.x, from.y) + Vector3.UP * 0.05, Vector3.BACK, false)
		_main.player.visual.hide()
		var foot: Vector3 = _world.ground_point(from.x, from.y) + Vector3.UP * 2.4
		_free.look_at_from_position(foot, Vector3(_world.global_position.x + smoke.x, foot.y + 45.0, _world.global_position.z + smoke.y))
		_free.make_current()
		for f: int in 50:
			await get_tree().process_frame
		print("FUMACA %d pe %.1f, olho %.1f, longe %.0f, forca %s" % [i, _world.height(smoke.x, smoke.y), _world.height(from.x, from.y), from.distance_to(Vector2(smoke.x, smoke.y)), life_strength(i)])
		await _shoot("vida_fumaca_%d" % i)
	var stand: Vector2 = WorldLife.CROWS[3]
	_world.prepare(stand)
	_main._put_hero(_world.ground_point(stand.x, stand.y - 40.0) + Vector3.UP * 0.05, Vector3.BACK, false)
	_main.player.global_position = _world.ground_point(stand.x, stand.y - 36.0)
	for f: int in 40:
		await get_tree().process_frame
	_free.fov = 30.0
	_free.look_at_from_position(_world.ground_point(stand.x + 3.0, stand.y - 7.0) + Vector3.UP * 1.3, _world.ground_point(stand.x, stand.y) + Vector3.UP * 0.2)
	for f: int in 20:
		await get_tree().process_frame
	await _shoot("vida_corvos_chao")
	print("QUADROS ", frame)


func life_strength(index: int) -> Variant:
	return _world.life._smokes[index].get_shader_parameter(&"strength")


func _still_foes() -> void:
	for foe: Node in get_tree().get_nodes_in_group(&"enemies"):
		foe.process_mode = Node.PROCESS_MODE_DISABLED
		(foe as Node3D).hide()
