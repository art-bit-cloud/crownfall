extends Node
## Pictures and costs of the Fracture of the Crown, always from the same places, at 1920x1080 in a picture of its own.
## Usage: tools/film.sh -- fracture_look <tag> <photos|cost|event|open|panel> --mundo --film --tempo=limpo [shot=name ...]

const SIZE: Vector2i = Vector2i(1920, 1080)
## Where the hero stands, where he looks, the angle of the camera (under 0 the camera of the game; over it an eye of the tool, low behind the hero), the stage, the weather, night, and the quality.
const SHOTS: Dictionary[String, Array] = {
	"vale_estagio0": [Vector2(4, 497), Vector2(3, 540), 7.0, 0, 0, false, 2],
	"vale_estagio1": [Vector2(4, 497), Vector2(3, 540), 7.0, 1, 0, false, 2],
	"vale_estagio2": [Vector2(4, 497), Vector2(3, 540), 7.0, 2, 0, false, 2],
	"jogo_estagio2": [Vector2(4, 497), Vector2(3, 540), -9.0, 2, 0, false, 2],
	"vale_estagio3": [Vector2(4, 497), Vector2(3, 540), 7.0, 3, 0, false, 2],
	"jogo_estagio3": [Vector2(4, 497), Vector2(3, 540), -9.0, 3, 0, false, 2],
	"vale_estagio4": [Vector2(4, 497), Vector2(3, 540), 7.0, 4, 0, false, 2],
	"jogo_estagio4": [Vector2(4, 497), Vector2(3, 540), -9.0, 4, 0, false, 2],
	"vale_estagio5": [Vector2(4, 497), Vector2(3, 540), 7.0, 5, 0, false, 2],
	"jogo_estagio5": [Vector2(4, 497), Vector2(3, 540), -9.0, 5, 0, false, 2],
	"vale_estagio6": [Vector2(4, 497), Vector2(3, 540), 7.0, 6, 0, false, 2],
	"jogo_estagio6": [Vector2(4, 497), Vector2(3, 540), -9.0, 6, 0, false, 2],
	"vale_estagio7": [Vector2(4, 497), Vector2(3, 540), 7.0, 7, 0, false, 2],
	"jogo_estagio7": [Vector2(4, 497), Vector2(3, 540), -9.0, 7, 0, false, 2],
	"jogo_estagio0": [Vector2(4, 497), Vector2(3, 540), -9.0, 0, 0, false, 2],
	"norte_estagio5": [Vector2(4, 497), Vector2(4, 440), 14.0, 5, 0, false, 2],
	"norte_estagio7": [Vector2(4, 497), Vector2(4, 440), 14.0, 7, 0, false, 2],
	"alto_estagio7": [Vector2(4, 497), Vector2(3, 540), 40.0, 7, 0, false, 2],
	"noite_estagio5": [Vector2(4, 497), Vector2(3, 540), 7.0, 5, 0, true, 2],
	"noite_estagio7": [Vector2(4, 497), Vector2(3, 540), 7.0, 7, 0, true, 2],
	"tempestade_estagio5": [Vector2(4, 497), Vector2(3, 540), 7.0, 5, 3, false, 2],
	"tempestade_estagio7": [Vector2(4, 497), Vector2(3, 540), 7.0, 7, 3, false, 2],
	"baixo_estagio7": [Vector2(4, 497), Vector2(3, 540), 7.0, 7, 0, false, 0],
	"ultra_estagio7": [Vector2(4, 497), Vector2(3, 540), 7.0, 7, 0, false, 3],
	"fortaleza_estagio5": [Vector2(-88, 470), Vector2(-104, 537), 7.0, 5, 0, false, 2],
	"fortaleza_estagio7": [Vector2(-88, 470), Vector2(-104, 537), 7.0, 7, 0, false, 2],
	"floresta_estagio7": [Vector2(-26, 768), Vector2(-34, 800), 9.0, 7, 0, false, 2],
	"tempestade_desligada": [Vector2(4, 497), Vector2(3, 540), 7.0, 0, 3, false, -1],
	"vale_mouse": [Vector2(4, 497), Vector2(3, 540), -15.0, 1, 0, false, 2],
	"vale_jogo": [Vector2(4, 497), Vector2(3, 540), -9.0, 1, 0, false, 2],
	"vale_ceu": [Vector2(4, 497), Vector2(-6, 540), 8.0, 1, 0, false, 2],
	"vale_ultra": [Vector2(4, 497), Vector2(-6, 540), 8.0, 1, 0, false, 3],
	"vale_baixo": [Vector2(4, 497), Vector2(-6, 540), 8.0, 1, 0, false, 0],
	"vale_nevoa": [Vector2(4, 497), Vector2(3, 540), 7.0, 1, 1, false, 2],
	"vale_chuva": [Vector2(4, 497), Vector2(3, 540), 7.0, 1, 2, false, 2],
	"vale_tempestade": [Vector2(4, 497), Vector2(3, 540), 7.0, 1, 3, false, 2],
	"vale_noite": [Vector2(4, 497), Vector2(3, 540), 7.0, 1, 0, true, 2],
	"fortaleza": [Vector2(-88, 470), Vector2(-104, 537), 7.0, 1, 0, false, 2],
	"floresta": [Vector2(-26, 768), Vector2(-34, 800), 9.0, 1, 0, false, 2],
	"norte": [Vector2(4, 497), Vector2(4, 440), 8.0, 1, 0, false, 2],
}

var _main: Main
var _world: OpenWorld
var _panel: FracturePanel
var _room: SubViewport = SubViewport.new()
var _lens: Camera3D = Camera3D.new()
var _free: Camera3D = Camera3D.new()
var _tag: String


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	get_tree().create_timer(80.0).timeout.connect(func() -> void:
		print("FRACTURE too long")
		get_tree().quit(1))
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	var words: PackedStringArray = OS.get_cmdline_user_args()
	_tag = words[1]
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await get_tree().process_frame
	_world = _main.field
	while _main._curtain.visible:
		await get_tree().process_frame
	_main.expedition.beaten.fill(true)
	_main.is_playing = false
	_main._update_mouse()
	_panel = FracturePanel.new()
	_world.fracture.add_child(_panel)
	_free.fov = 60.0
	_free.far = Main.FIELD_SIGHT
	add_child(_free)
	_make_room()
	match words[2]:
		"photos":
			var asked: Array = Array(words).filter(func(word: String) -> bool: return word.begins_with("shot=")).map(func(word: String) -> String: return word.trim_prefix("shot="))
			for shot: String in SHOTS:
				if asked.is_empty() or shot in asked:
					await _stand(shot)
					await _shoot(shot)
		"cost":
			await _cost()
		"event":
			await _event_cost()
		"open":
			await _stand("vale_ceu")
			for next: int in [int(words[3].trim_prefix("to="))] if words[3].begins_with("to=") else [1, 4, 7]:
				_world.fracture.hold(next, true)
				for second: float in [1.9, 3.6, 5.0, 6.3, 8.2, 11.4]:
					while _world.fracture.is_breaking() and _world.fracture._event < second:
						await get_tree().process_frame
					await _shoot("abre%d_%04.1f" % [next, second])
	if words[2] == "panel":
		await _stand("vale_jogo")
		get_tree().root.disable_3d = false
		var key: InputEventKey = InputEventKey.new()
		key.keycode = KEY_F8
		key.pressed = true
		Input.parse_input_event(key)
		await get_tree().create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		get_tree().root.get_texture().get_image().save_jpg("res://build/captures/fratura_%s_painel.jpg" % _tag, 0.94)
	print("FRACTURE done")
	get_tree().quit()


## The window draws no 3D, so the card is not asked twice.
func _make_room() -> void:
	var view: Viewport = get_tree().root
	_room.size = SIZE
	_room.world_3d = view.find_world_3d()
	_room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_room.msaa_3d = view.msaa_3d
	_room.screen_space_aa = view.screen_space_aa
	_room.use_debanding = view.use_debanding
	_room.positional_shadow_atlas_size = view.positional_shadow_atlas_size
	add_child(_room)
	_room.add_child(_lens)
	_lens.make_current()
	view.disable_3d = true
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


func _stand(shot: String) -> void:
	var plan: Array = SHOTS[shot]
	var from: Vector2 = plan[0]
	var ahead: Vector2 = (plan[1] - from).normalized()
	_world.prepare(from)
	_main._put_hero(_world.ground_point(from.x, from.y) + Vector3.UP * 0.05, Vector3(ahead.x, 0.0, ahead.y), false)
	_main.camera.make_current()
	_main.camera_rig.look_to_open(Vector3(ahead.x, 0.0, ahead.y), minf(plan[2], -9.0))
	if plan[2] > 0.0:
		_free.position = _main.player.global_position + Vector3(-ahead.x, 0.0, -ahead.y) * 5.0 + Vector3.UP * 1.5
		_free.basis = Basis.looking_at(Vector3(ahead.x, tan(deg_to_rad(plan[2])), ahead.y))
		_free.make_current()
	_world.weather.is_held = true
	_world.weather.be(plan[4])
	_world.weather._next_bolt = 1000.0
	_world._deep = -1.0
	_world.fracture.is_on = plan[6] >= 0
	_world.fracture.level = plan[6]
	_world.fracture.hold(plan[3])
	_panel.be_night(plan[5])
	_world.fracture._time = 6.5
	for i: int in 45:
		await get_tree().process_frame


func _shoot(title: String) -> void:
	await RenderingServer.frame_post_draw
	_room.get_texture().get_image().save_jpg("res://build/captures/fratura_%s_%s.jpg" % [_tag, title], 0.94)


## How long each picture takes while the sky breaks, against the same place at rest.
func _event_cost() -> void:
	await _stand("jogo_estagio6")
	for title: String in ["parado", "ruptura 7", "parado", "ruptura 3"]:
		if title != "parado":
			_world.fracture.hold(int(title.right(1)), true)
		var list: PackedFloat32Array = PackedFloat32Array()
		var last: int = Time.get_ticks_usec()
		while list.size() < 660:
			await get_tree().process_frame
			var now: int = Time.get_ticks_usec()
			list.append((now - last) / 1000.0)
			last = now
		list.sort()
		print("COST event %-10s ms: middle %.2f, 99%% %.2f, worst %.2f" % [title, list[330], list[653], list[-1]])


## Off and on by turns in the same place, so that what else the computer does weighs the same on both.
func _cost() -> void:
	print("CARD %s" % RenderingServer.get_video_adapter_name())
	for shot: String in ["vale_ceu", "vale_estagio7", "jogo_estagio7", "tempestade_estagio7"]:
		await _stand(shot)
		var times: Dictionary[int, PackedFloat32Array] = {}
		for turn: int in 6:
			for level: int in [-1, 0, 1, 2, 3]:
				_world.fracture.is_on = level >= 0
				_world.fracture.level = level
				_world.fracture.paint()
				for i: int in 6:
					await get_tree().process_frame
				var list: PackedFloat32Array = times.get(level, PackedFloat32Array())
				for i: int in 15:
					await get_tree().process_frame
					list.append(RenderingServer.viewport_get_measured_render_time_gpu(_room.get_viewport_rid()))
				times[level] = list
		var middle: Array[String] = []
		for level: int in times:
			var list: PackedFloat32Array = times[level]
			list.sort()
			middle.append("%s %.3f" % ["desligada" if level < 0 else FracturePanel.QUALITIES[level], list[list.size() / 2]])
		print("COST %-16s ms: %s" % [shot, "  ".join(middle)])
		_world.fracture.is_on = true
	print("MEMORY texture of the crack %.1f MB" % ((load(CrownFracture.MASKS % 7) as Texture2D).get_image().get_data_size() / 1048576.0))
