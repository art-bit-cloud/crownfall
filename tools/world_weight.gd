extends Node
## What weighs in the open world: the same picture with one kind of thing hidden at a time.
## Usage: godot --path . --windowed --position 6000,200 --resolution 1920x1080 --disable-vsync -s res://tools/play.gd -- world_weight --mundo --film [graphics=2] [short]
## short: only the whole picture of each place, and no list of parts.

const SPOTS: Dictionary[String, Array] = {"start": [Vector2(4, 497), Vector2(3, 540)], "ford": [Vector2(9, 700), Vector2(12, 730)], "wood": [Vector2(-26, 768), Vector2(-22, 800)], "ruin": [Vector2(20, 838), Vector2(40, 862)]}
const PICTURES: int = 60

var _main: Main


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	get_tree().create_timer(110.0).timeout.connect(get_tree().quit)
	var words: PackedStringArray = OS.get_cmdline_user_args()
	for word: String in words:
		if word.begins_with("graphics="):
			Settings.graphics_quality = int(word.get_slice("=", 1))
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await get_tree().process_frame
	_main.is_playing = false
	_main._update_mouse()
	_main.expedition.beaten.fill(true)
	var world: OpenWorld = _main.field
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	for spot: String in SPOTS:
		var from: Vector2 = SPOTS[spot][0]
		var to: Vector2 = SPOTS[spot][1]
		world.prepare(from)
		_main._put_hero(world.ground_point(from.x, from.y) + Vector3.UP * 0.05, Vector3(to.x - from.x, 0.0, to.y - from.y).normalized(), false)
		for i: int in 60:
			await get_tree().process_frame
		await _weigh(spot, "all")
		if words.has("short"):
			continue
		var parts: Dictionary[String, Array] = {}
		for node: Node in world.find_children("*", "GeometryInstance3D", true, false):
			var kind: String = _kind(node, world)
			if not parts.has(kind):
				parts[kind] = []
			if (node as Node3D).visible:
				parts[kind].append(node)
		for kind: String in parts:
			for node: Node3D in parts[kind]:
				node.layers = 0
			await _weigh(spot, "without " + kind)
			for node: Node3D in parts[kind]:
				node.layers = 1
		(world.get_node(^"Sun") as DirectionalLight3D).shadow_enabled = false
		await _weigh(spot, "without shadow")
		(world.get_node(^"Sun") as DirectionalLight3D).shadow_enabled = true
	get_tree().quit()


static func _kind(node: Node, world: Node) -> String:
	var path: String = String(world.get_path_to(node))
	for word: String in ["Grass", "Pines_", "Under_", "Rock_", "Ruin", "Castle", "FarHills"]:
		if word in path:
			return word
	return path.get_slice("/", 0) + ("/Trees" if "Trees_" in path else "") + ("/Ground" if "Ground" in path and path.begins_with("Piece") else "")


func _weigh(spot: String, title: String) -> void:
	for i: int in 8:
		await get_tree().process_frame
	var card: PackedFloat32Array = []
	for i: int in PICTURES if title == "all" else 14:
		await get_tree().process_frame
		card.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
	card.sort()
	print("WEIGHT %-6s %-24s %7.2f M triangles %5d draws  card %.2f ms" % [spot, title, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), card[card.size() / 2]])
