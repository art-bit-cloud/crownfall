extends "res://tools/new_bodies.gd"
## What the body of shadow costs to the graphics card: the Algoz as he is and the skin, taking turns, from near and from far,
## with the picture of 1920x1080 inside of a small window. Usage: tools/film.sh -- shade_cost algoz_wraith

const TURNS: int = 3
const SAMPLES: int = 90


func _play_as(skin: GearSkin, home: Vector3) -> void:
	var player: Player = _main.player
	var hero: HeroClass = Session.find_class(String(skin.hero))
	var screen: RID = get_viewport().get_viewport_rid()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	get_viewport().scaling_3d_scale = 1920.0 / get_viewport().get_visible_rect().size.x if get_viewport().get_visible_rect().size.x < 1900.0 else 1.0
	RenderingServer.viewport_set_measure_render_time(screen, true)
	Session.choose(hero)
	player.become(hero)
	player.global_position = home
	_camera.make_current()
	print("3D ", get_viewport().get_visible_rect().size * get_viewport().scaling_3d_scale, " window ", DisplayServer.window_get_size())
	for far: float in [1.6, 4.5]:
		var gpu: Dictionary[bool, Array] = {false: [], true: []}
		var cpu: Dictionary[bool, Array] = {false: [], true: []}
		for turn: int in TURNS * 2:
			var on: bool = turn % 2 == 1
			Session.wear_skin(ItemData.Slot.ARMOR, skin if on else null)
			player.show_sheet(Session.sheet())
			_camera.global_position = player.global_position - player.visual.global_basis.z.normalized() * far + Vector3.UP * 1.2
			_camera.look_at(player.global_position + Vector3.UP)
			await _wait(130)
			for i: int in SAMPLES:
				await RenderingServer.frame_post_draw
				gpu[on].append(RenderingServer.viewport_get_measured_render_time_gpu(screen))
				cpu[on].append(RenderingServer.viewport_get_measured_render_time_cpu(screen))
		for on: bool in [false, true]:
			gpu[on].sort()
			cpu[on].sort()
			print("%.1f m  %s  gpu %.2f ms (95%%: %.2f)  cpu %.2f ms" % [far, "shadow" if on else "plain ", gpu[on][gpu[on].size() / 2], gpu[on][int(gpu[on].size() * 0.95)], cpu[on][cpu[on].size() / 2]])


func _sheet(_skin: GearSkin) -> void:
	pass
