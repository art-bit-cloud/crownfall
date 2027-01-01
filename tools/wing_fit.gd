extends Node
## Pictures and numbers of a pair of wings on the back of a hero. The body plays the clips while it moves at the speed of the game.
## Usage: godot --path . [--headless] --fixed-fps 60 -s res://tools/play.gd -- wing_fit <tag> <class> <sex> <hair|helm> <rarity> <wings|none> clip[+]:tick ...
## A + leaves the weapon at rest. Pictures: build/captures/wing_<tag>_<clip>_<side|back|game>.png. The triangles: wing_<tag>.json and .bin, for art/wing_fit.py.

const SPEEDS: Dictionary[String, float] = {"run": 6.0, "run_relax": 6.0, "dodge": 9.0, "walk": 2.4, "walk_relax": 2.4}

var _visual: CharacterVisual
var _bytes: PackedByteArray = PackedByteArray()
var _index: Array = []
## The bones as they are drawn: what the plume and the coat add is there only while the skeleton updates.
var _drawn: Array[Transform3D] = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var tree: SceneTree = get_tree()
	var root: Window = tree.root
	tree.create_timer(300.0).timeout.connect(tree.quit)
	tree.physics_interpolation = false
	var words: PackedStringArray = OS.get_cmdline_user_args().slice(1)
	var room: Node3D = Node3D.new()
	root.add_child(room)
	var sky: WorldEnvironment = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.36, 0.38, 0.42)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	sky.environment.ambient_light_energy = 0.9
	room.add_child(sky)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_energy = 1.7
	room.add_child(sun)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = float(OS.get_environment("WIDE")) if OS.has_environment("WIDE") else 3.0
	room.add_child(camera)
	var session: Node = root.get_node("Session")
	var hero: Resource = session.get("CLASSES").filter(func(one: Resource) -> bool: return String(one.get("id")) == words[1])[0]
	session.call("_become", hero)
	var player: Node3D = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	root.add_child(player)
	await get_tree().physics_frame
	player.call("become", hero)
	player.set_physics_process(false)
	player.set_process(false)
	_visual = player.get("visual")
	_visual.take_look(BodyLook.make(StringName(words[2]), &"short" if words[3] == "helm" else StringName(words[3]), words[3] == "helm"))
	_visual.wear(mini(int(words[4]), Rarity.EPIC), int(words[4]))
	if session.call("weapon_look", hero) != null:
		_visual.hold_gear(session.call("weapon_look", hero), hero.get("id"), 0, false)
	for pair: Resource in session.get("GEAR").get("gear"):
		if String(pair.get("id")) == words[5]:
			_visual.wear_wings(pair, hero.get("id"), false)
	await _wait(3)
	_visual.skeleton().skeleton_updated.connect(func() -> void:
		_drawn.clear()
		for bone: int in _visual.skeleton().get_bone_count():
			_drawn.append(_visual.skeleton().get_bone_global_pose(bone)))
	await _wait(2)
	var is_headless: bool = DisplayServer.get_name() == "headless"
	for word: String in words.slice(6):
		var clip: String = word.get_slice(":", 0).trim_suffix("+")
		if not _visual.has_clip(clip):
			continue
		_visual.sheathe("+" in word)
		var ticks: PackedStringArray = word.get_slice(":", 1).split(",")
		# The spring of the wings settles in the pace that comes before the clip.
		var first: String = clip if clip in _visual.LOOPS else ("relax" if "+" in word else "idle")
		_visual.play(first, 0, 0.0)
		await _advance(50, SPEEDS.get(first, 0.0))
		if first != clip:
			_visual.play(clip, 0, 0.0)
		var now: int = 0
		for tick: String in ticks:
			await _advance(int(tick) - now, SPEEDS.get(clip, 0.0))
			now = int(tick)
			(_visual.get("_animation") as AnimationPlayer).seek(now / 60.0, true)
			_dump("%s:%s" % [word.get_slice(":", 0), tick])
			if is_headless:
				continue
			tree.paused = true
			for view: String in ["side", "back", "game"]:
				var from: Vector3 = Vector3(1.0, 0.05, 0.0) if view == "side" else Vector3(0.0, 0.05, 1.0)
				var middle: Vector3 = _visual.global_position + Vector3(0.0, 1.35, 0.25 if view == "side" else 0.0)
				camera.projection = Camera3D.PROJECTION_ORTHOGONAL
				camera.look_at_from_position(middle + from * 6.0, middle)
				if view == "game":
					var tilt: Basis = Basis(Vector3.RIGHT, deg_to_rad(-35.0))
					camera.projection = Camera3D.PROJECTION_PERSPECTIVE
					camera.fov = 60.0
					camera.transform = Transform3D(tilt, _visual.global_position + Vector3.UP * 1.3 + tilt.z * 5.0)
				sun.look_at_from_position(from.rotated(Vector3.UP, 0.6) + Vector3.UP * 0.7, Vector3.ZERO)
				for i: int in 3:
					await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://build/captures/wing_%s_%s_%s_%s.png" % [words[0], clip, tick, view])
			tree.paused = false
	var file: FileAccess = FileAccess.open("res://build/captures/wing_%s.bin" % words[0], FileAccess.WRITE)
	file.store_buffer(_bytes)
	file.close()
	file = FileAccess.open("res://build/captures/wing_%s.json" % words[0], FileAccess.WRITE)
	file.store_string(JSON.stringify(_index))
	file.close()
	tree.quit()


func _advance(ticks: int, speed: float) -> void:
	for i: int in ticks:
		(_visual.get_parent() as Node3D).position += Vector3.FORWARD * speed / 60.0
		await _wait(1)


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame
		await get_tree().process_frame


## Every triangle that is seen, as the skeleton bends it, in the space of the body.
func _dump(moment: String) -> void:
	var home: Transform3D = _visual.global_transform.affine_inverse()
	for node: Node in _visual.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var what: String = String(mesh.name)
		var up: Node = mesh
		while up != _visual:
			if up is Wings:
				what = "wing"
			for held: Variant in _visual.get("_held"):
				if held.node == up:
					what = "weapon"
			up = up.get_parent()
		var body: Skeleton3D = mesh.get_node_or_null(mesh.skeleton) as Skeleton3D
		var moves: Array[Transform3D] = []
		if body != null and mesh.skin != null:
			for i: int in mesh.skin.get_bind_count():
				var bone: int = body.find_bone(mesh.skin.get_bind_name(i)) if mesh.skin.get_bind_name(i) != &"" else mesh.skin.get_bind_bone(i)
				moves.append(home * body.global_transform * (_drawn[bone] if body == _visual.skeleton() and bone < _drawn.size() else body.get_bone_global_pose(bone)) * mesh.skin.get_bind_pose(i))
		var points: PackedVector3Array = PackedVector3Array()
		for surface: int in mesh.mesh.get_surface_count():
			var parts: Array = mesh.mesh.surface_get_arrays(surface)
			var at: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
			var moved: PackedVector3Array = PackedVector3Array()
			moved.resize(at.size())
			if moves.is_empty():
				var to: Transform3D = home * mesh.global_transform
				for i: int in at.size():
					moved[i] = to * at[i]
			else:
				var bones: PackedInt32Array = parts[Mesh.ARRAY_BONES]
				var weights: PackedFloat32Array = parts[Mesh.ARRAY_WEIGHTS]
				var wide: int = bones.size() / at.size()
				for i: int in at.size():
					var sum: Vector3 = Vector3.ZERO
					for k: int in wide:
						if weights[i * wide + k] > 0.0:
							sum += moves[bones[i * wide + k]] * at[i] * weights[i * wide + k]
					moved[i] = sum
			var order: PackedInt32Array = parts[Mesh.ARRAY_INDEX] if parts[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(at.size()))
			for i: int in order:
				points.append(moved[i])
		_index.append([moment, what, _bytes.size(), points.size()])
		_bytes.append_array(points.to_byte_array())
