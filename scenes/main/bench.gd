class_name Bench
extends Node
## Measures the frame time of the exported game with 12 enemies and 10 beams on screen.
## Usage: Crownfall.exe --disable-vsync -- --bench [--class=ninja] [--quality=0..3] [--no-effects]. Nothing is saved.

const WARM_UP_FRAMES: int = 240
const FRAMES: int = 1800
## The open court is the place that shows the most.
const PLACE: Vector3 = Vector3(-4.0, 3.05, -44.0)

var arena: Arena

var _times: PackedFloat32Array = []
var _frame: int = 0


static func is_wanted() -> bool:
	return OS.get_cmdline_user_args().has("--bench")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Session.is_saving = false
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("--class="):
			Session.choose(Session.find_class(word.get_slice("=", 1)))
			arena.player.become(Session.hero)
		elif word.begins_with("--quality="):
			Settings.effects_quality = clampi(int(word.get_slice("=", 1)), 0, 3)
		elif word == "--no-effects":
			Settings.shows_effects = false
	arena.spawns_waves = false
	arena.player.global_position = PLACE
	arena.player.reset_physics_interpolation()
	for i: int in 10:
		var where: Vector3 = Vector3(cos(i * 0.628), 0.0, sin(i * 0.628)) * 6.0 + PLACE
		arena.drop(Pickup.Kind.ITEM, where, 0, ItemInstance.new(Session.CATALOG.find(&"armor"), 1 + i % 3, 1))


func _process(delta: float) -> void:
	get_tree().paused = false
	arena.player.health.heal(1000)
	while arena.alive_enemies() < Arena.MAX_ACTIVE:
		arena.spawn_enemy(PLACE + Vector3(randf_range(-6.0, 6.0), 0.0, randf_range(-6.0, 6.0)))
	if _frame % 240 == 30:
		Input.action_press(&"attack")
	elif _frame % 240 == 200:
		Input.action_release(&"attack")
	if _frame % 240 == 0:
		Input.action_press(&"spin")
	elif _frame % 240 == 5:
		Input.action_release(&"spin")
	_frame += 1
	if _frame <= WARM_UP_FRAMES:
		return
	_times.append(delta * 1000.0)
	if delta > 0.022:
		print("BENCH slow frame %d: %.1f ms, %d limp bodies, %d enemies, %d pipelines" % [_frame, delta * 1000.0, Ragdoll.count(), arena.alive_enemies(),
				Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)])
	if _times.size() < FRAMES:
		return
	_times.sort()
	print("BENCH %s, quality %d, effects %s, %s, %s: median %.2f ms, p95 %.2f ms, worst %.2f ms, %d draw calls, %d thousand triangles, %d MB of video memory" % [
			Session.hero.id, Settings.effects_quality, Settings.shows_effects, RenderingServer.get_video_adapter_name(), get_viewport().get_visible_rect().size, _times[FRAMES / 2], _times[FRAMES * 95 / 100], _times[-1],
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576])
	get_tree().quit()
