class_name HitchLog
extends Node
## Writes down each picture that took too long: when, where, and what the engine was doing in it. Opens with "-- --medir", in any part of the
## game, and leaves user://travadas.txt. It exists to find what stops the game on somebody else's computer.

const SLOW_MS: float = 33.0
const FILE: String = "user://travadas.txt"
const COMPILED: Dictionary[String, Performance.Monitor] = {
	"mesh": Performance.PIPELINE_COMPILATIONS_MESH, "surface": Performance.PIPELINE_COMPILATIONS_SURFACE,
	"draw": Performance.PIPELINE_COMPILATIONS_DRAW, "special": Performance.PIPELINE_COMPILATIONS_SPECIALIZATION,
	"canvas": Performance.PIPELINE_COMPILATIONS_CANVAS}

var main: Main
var _times: PackedFloat32Array = []
var _last: int = 0
var _before: Dictionary[String, int] = {}
var _nodes: int = 0
var _slow: Array[String] = []
var _lost: float = 0.0


static func is_wanted() -> bool:
	return OS.get_cmdline_user_args().has("--medir")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1000
	print("HITCH_LOG %s, %s, %d threads" % [OS.get_processor_name(), RenderingServer.get_video_adapter_name(), OS.get_processor_count()])


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	var made: Dictionary[String, int] = {}
	for kind: String in COMPILED:
		made[kind] = int(Performance.get_monitor(COMPILED[kind]))
	var nodes: int = get_tree().get_node_count()
	if _last > 0:
		var time: float = (now - _last) / 1000.0
		_times.append(time)
		if time > SLOW_MS:
			_lost += time
			var text: String = "SLOW %.0f ms at %.1f s %s nodes %+d" % [time, now / 1000000.0, _where(), nodes - _nodes]
			for kind: String in made:
				if made[kind] != _before[kind]:
					text += ", %s %+d" % [kind, made[kind] - _before[kind]]
			_slow.append(text)
			print(text)
	_nodes = nodes
	_before = made
	_last = now


func _where() -> String:
	if main == null or main.player == null:
		return ""
	var at: Vector3 = main.player.global_position
	return "(%d, %d)%s" % [at.x, at.z, "" if main.is_playing else " menu"]


func _exit_tree() -> void:
	if _times.is_empty():
		return
	var many: int = _times.size()
	var sum: float = 0.0
	for time: float in _times:
		sum += time
	_times.sort()
	var end: String = "HITCHES %d over %.0f ms, %.1f s lost, of %d pictures: mean %.1f, 95%% %.1f, 99%% %.1f, worst %.0f ms; pipelines %s" % [_slow.size(), SLOW_MS, _lost / 1000.0, many, sum / many, _times[int(many * 0.95)], _times[int(many * 0.99)], _times[-1], _before]
	print(end)
	var file: FileAccess = FileAccess.open(FILE, FileAccess.WRITE)
	if file != null:
		file.store_string("%s, %s\n%s\n%s\n" % [OS.get_processor_name(), RenderingServer.get_video_adapter_name(), "\n".join(_slow), end])
