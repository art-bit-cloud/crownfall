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
## What entered the game in this picture and in the one before.
var _new: PackedStringArray = []
var _new_before: PackedStringArray = []
## Picture and number of each shape that entered a little while ago.
var _shapes: Array[Array] = []


static func is_wanted() -> bool:
	return OS.get_cmdline_user_args().has("--medir")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1000
	get_tree().node_added.connect(_on_node_added)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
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
			var view: RID = get_viewport().get_viewport_rid()
			text += ", drawing %.0f + card %.0f ms" % [RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu(), RenderingServer.viewport_get_measured_render_time_gpu(view)]
			if main != null and main.is_playing or not _new.is_empty() or not _new_before.is_empty():
				text += ", new: " + " ".join((_new_before + _new).slice(0, 12))
			if made["draw"] != _before["draw"] or made["surface"] != _before["surface"]:
				text += ", paints: " + _paints()
			_slow.append(text)
			print(text)
	_shapes = _shapes.filter(func(shape: Array) -> bool: return Engine.get_process_frames() - int(shape[0]) < 4)
	_new_before = _new
	_new = []
	_nodes = nodes
	_before = made
	_last = now


func _on_node_added(node: Node) -> void:
	_new.append(node.name if node.get_script() == null else (node.get_script() as Script).resource_path.get_file())
	if node is GeometryInstance3D:
		_shapes.append([Engine.get_process_frames(), node.get_instance_id()])


## What the shapes that came in the last pictures are painted with: one of them was not ready.
func _paints() -> String:
	var found: Dictionary[String, int] = {}
	for shape: Array in _shapes:
		var node: GeometryInstance3D = instance_from_id(shape[1]) as GeometryInstance3D
		if node == null or not node.is_inside_tree():
			continue
		for paint: Material in _paints_of(node):
			var word: String = node.get_class().left(6) + ":"
			if paint is ShaderMaterial and (paint as ShaderMaterial).shader != null:
				word += (paint as ShaderMaterial).shader.resource_path.get_file() if (paint as ShaderMaterial).shader.resource_path != "" else "own shader"
			elif paint != null:
				word += paint.resource_path.get_file() if paint.resource_path != "" else paint.get_class()
			word += " in " + str(node.get_parent().name).left(20)
			found[word] = found.get(word, 0) + 1
	return " | ".join(found.keys().slice(0, 24))


static func _paints_of(node: GeometryInstance3D) -> Array[Material]:
	var paints: Array[Material] = []
	if node.material_override != null:
		paints.append(node.material_override)
		return paints
	var mesh: Mesh = null
	if node is MeshInstance3D:
		for i: int in (node as MeshInstance3D).get_surface_override_material_count():
			paints.append((node as MeshInstance3D).get_active_material(i))
		return paints
	if node is CPUParticles3D:
		mesh = (node as CPUParticles3D).mesh
	elif node is GPUParticles3D:
		mesh = (node as GPUParticles3D).draw_pass_1
	elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh != null:
		mesh = (node as MultiMeshInstance3D).multimesh.mesh
	for i: int in mesh.get_surface_count() if mesh != null else 0:
		paints.append(mesh.surface_get_material(i))
	return paints


func _where() -> String:
	if main == null or main.player == null:
		return ""
	var at: Vector3 = main.player.global_position
	return "(%d, %d) %s, %d enemies%s" % [at.x, at.z, Player.State.find_key(main.player.state), get_tree().get_nodes_in_group(&"enemies").size(), ", curtain" if main._curtain.visible else ""]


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
