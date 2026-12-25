class_name Bench
extends Node
## Measures the frame time of the exported game with 12 enemies and 10 beams on screen.
## Usage: RPG.exe --disable-vsync -- --bench

const WARM_UP_FRAMES: int = 240
const FRAMES: int = 1800

var arena: Arena

var _times: PackedFloat32Array = []
var _frame: int = 0


static func is_wanted() -> bool:
	return OS.get_cmdline_user_args().has("--bench")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	arena.spawns_waves = false
	for i: int in 10:
		var where: Vector3 = Vector3(cos(i * 0.628), 0.0, sin(i * 0.628)) * 6.0
		arena.drop(Pickup.Kind.ITEM, where, 0, ItemInstance.new(Session.CATALOG.find(&"armor"), 1 + i % 3, 1))


func _process(delta: float) -> void:
	get_tree().paused = false
	arena.player.health.heal(1000)
	while arena.alive_enemies() < Arena.MAX_ACTIVE:
		arena.spawn_enemy(Vector3(randf_range(-6.0, 6.0), 0.05, randf_range(-6.0, 6.0)))
	if _frame % 240 == 0:
		Input.action_press(&"spin")
	elif _frame % 240 == 5:
		Input.action_release(&"spin")
	_frame += 1
	if _frame <= WARM_UP_FRAMES:
		return
	_times.append(delta * 1000.0)
	if _times.size() < FRAMES:
		return
	_times.sort()
	print("BENCH %s, %s: median %.2f ms, p95 %.2f ms, worst %.2f ms, %d draw calls, %d thousand triangles, %d MB of video memory" % [
			RenderingServer.get_video_adapter_name(), get_viewport().get_visible_rect().size, _times[FRAMES / 2], _times[FRAMES * 95 / 100], _times[-1],
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576])
	get_tree().quit()
