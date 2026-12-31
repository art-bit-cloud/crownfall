extends Node
## Lays the fort of the open world with the mason of the castle, and the paths of the enemies around and inside its walls.
## Usage: godot --headless --path . -s res://tools/play.gd -- build_fort --mundo

const Mason = preload("res://tools/castle_mason.gd")

var main: Main


func _ready() -> void:
	main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(main)
	await main.ready
	DirAccess.make_dir_recursive_absolute(FortPlan.FILES)
	var stone: Material = load("res://assets/map/field/field_castle.tres")
	var hollow: StandardMaterial3D = StandardMaterial3D.new()
	hollow.albedo_color = Color(0.012, 0.013, 0.016)
	hollow.roughness = 1.0
	hollow.cull_mode = BaseMaterial3D.CULL_DISABLED
	for fine: bool in [true, false]:
		var work: Mason = Mason.new(fine)
		_lay(work)
		var mesh: ArrayMesh = work.finish(stone, hollow)
		var count: int = 0
		for s: int in mesh.get_surface_count():
			count += mesh.surface_get_array_len(s) / 3
		print("FORT fine %s: %d triangles, saved %d" % [fine, count, ResourceSaver.save(mesh, FortPlan.FILES + ("walls.res" if fine else "walls_far.res"), ResourceSaver.FLAG_COMPRESS)])
	_paths(main.field as OpenWorld)
	get_tree().quit()


func _lay(work: Mason) -> void:
	const FOOT: float = FortPlan.FOOT
	const WALL: float = FortPlan.WALL
	const DEEP: float = FortPlan.DEEP
	const FRONT: float = FortPlan.FRONT
	const WAY: Vector3 = FortPlan.PASSAGE
	var slit: Callable = func(x: float, foot: float) -> Array: return [Mason.slit(x, foot)]
	# the gate
	var gate: Dictionary = {"x": 2.2, "half": WAY.x, "foot": FOOT, "spring": WAY.y, "apex": WAY.z, "deep": 3.8, "back": false, "frame": 0.42}
	var front: Array[Dictionary] = [gate]
	work.wall(Vector3(-2.2, 0, FRONT), Vector3.RIGHT, 4.4, FOOT, 6.4, front)
	work.course(Vector3(-2.2, 0, FRONT), Vector3.RIGHT, 4.4, 5.5, Vector2(0.12, 0.2))
	work.battlements(Vector3(-2.0, 0, FRONT), Vector3.RIGHT, 4.0, 6.4, 0.42, 0.45)
	work.lid(Vector3(-2.2, 6.56, FRONT + 0.4), Vector3.RIGHT, 4.4, 4.2)
	var back: Array[Dictionary] = [gate.duplicate()]
	back[0].deep = 0.05
	work.wall(Vector3(2.2, 0, FRONT - 3.8), Vector3.LEFT, 4.4, FOOT, 6.4, back)
	for side: float in [-1.0, 1.0]:
		work.tower(Vector3(side * 4.1, 0, 9.6), 3.8, 4.8, FOOT, 8.0 if side < 0.0 else 7.4, 0.42, 0.2 if side < 0.0 else 0.6, [slit.call(1.9, 3.6), slit.call(2.4, 3.8) if side > 0.0 else [], [], slit.call(2.4, 3.8) if side < 0.0 else []])
	# the corners, one of them with its top gone
	var holes: Callable = func(high: float) -> Array: return [slit.call(1.9, high), slit.call(1.9, high), [], slit.call(1.9, high)]
	work.tower(Vector3(-11.0, 0, 9.5), 3.8, 3.8, FOOT, 7.0, 0.42, 0.25, holes.call(3.6))
	work.tower(Vector3(11.0, 0, 9.5), 3.8, 3.8, FOOT, 5.9, 0.36, 0.85, holes.call(3.2))
	work.tower(Vector3(11.0, 0, -9.5), 3.8, 3.8, FOOT, 6.5, 0.42, 0.3, holes.call(3.4))
	# the keep
	var light: Callable = func(at: float) -> Array: return [Mason.window(3.3, 0.5, at, 2.7)]
	work.tower(Vector3(-9.8, 0, -8.6), 6.6, 6.6, FOOT, 12.0, 0.55, 0.15, [light.call(7.2), light.call(7.2), light.call(7.2), light.call(7.2)], 1.9)
	# the walls between them
	work.curtain(Vector3(-9.1, 0, 10.4), Vector3(-6.0, 0, 10.4), FOOT, WALL, DEEP, 0.3, 1)
	work.curtain(Vector3(6.0, 0, 10.4), Vector3(9.1, 0, 10.4), FOOT, WALL, DEEP, 0.5, 1)
	work.curtain(Vector3(12.2, 0, 7.6), Vector3(12.2, 0, FortPlan.BREACH.x), FOOT, WALL, DEEP, 0.7, 1)
	work.curtain(Vector3(12.2, 0, FortPlan.BREACH.y), Vector3(12.2, 0, -7.6), FOOT, WALL, DEEP, 0.7, 1)
	work.curtain(Vector3(9.1, 0, -10.9), Vector3(-6.5, 0, -10.9), FOOT, WALL, DEEP, 0.35, 4)
	work.curtain(Vector3(-12.2, 0, -5.3), Vector3(-12.2, 0, 7.6), FOOT, WALL, DEEP, 0.25, 3)
	_breach(work)


## Where the wall fell: torn ends, and its stones on the ground.
func _breach(work: Mason) -> void:
	var luck: RandomNumberGenerator = RandomNumberGenerator.new()
	luck.seed = 5
	for end: Array in [[FortPlan.BREACH.x, -1.0], [FortPlan.BREACH.y, 1.0]]:
		var y: float = FortPlan.FOOT
		while y < FortPlan.WALL + 0.8:
			var tall: float = luck.randf_range(0.34, 0.50)
			var share: float = clampf(y / FortPlan.WALL, 0.0, 1.0)
			var x: float = 12.24
			while x > 10.75:
				var wide: float = minf(luck.randf_range(0.5, 0.8), x - 10.70)
				var out: float = luck.randf_range(0.15, 0.75) * (1.35 - share)
				work.stone(Vector3(x - wide * 0.5, y + tall * 0.5, end[0] + end[1] * (out - 0.5) * 0.5), Vector3.RIGHT, Vector3.UP, Vector3(wide - 0.012, tall - 0.012, out + 0.5), share)
				x -= wide
			y += tall
	var world: OpenWorld = main.field
	for i: int in (46 if work.fine else 14):
		var spot: Vector2 = Vector2(luck.randf_range(9.0, 16.4), lerpf(FortPlan.BREACH.y - 1.4, FortPlan.BREACH.x + 1.4, luck.randf()))
		var size: Vector3 = Vector3(luck.randf_range(0.35, 0.8), luck.randf_range(0.22, 0.38), luck.randf_range(0.3, 0.5))
		var ground: Vector2 = FortPlan.spot(spot)
		var y: float = world.height(ground.x, ground.y) - world.height(FortPlan.AT.x, FortPlan.AT.y)
		var lean: Basis = Basis.from_euler(Vector3(luck.randf_range(-0.35, 0.35), luck.randf() * TAU, luck.randf_range(-0.35, 0.35)))
		work.stone(Vector3(spot.x, y + size.y * 0.22, spot.y), lean.x, lean.y, size, 0.4)


## The same as in tools/build_world.gd, with the walls of the fort among what stops who walks.
func _paths(world: OpenWorld) -> void:
	var area: Rect2 = OpenWorld.rect_of(FortPlan.PIECE)
	var grown: Rect2 = area.grow(4.0)
	var source: NavigationMeshSourceGeometryData3D = NavigationMeshSourceGeometryData3D.new()
	var faces: PackedVector3Array = []
	for z: int in int(grown.size.y / 2.0):
		for x: int in int(grown.size.x / 2.0):
			var p: Vector2 = grown.position + Vector2(x, z) * 2.0
			var corners: Array[Vector3] = []
			for off: Vector2 in [Vector2.ZERO, Vector2(2, 0), Vector2(2, 2), Vector2(0, 2)]:
				corners.append(Vector3(p.x + off.x, world.height(p.x + off.x, p.y + off.y), p.y + off.y))
			for c: int in [0, 2, 1, 0, 3, 2] if (corners[1] - corners[0]).cross(corners[2] - corners[0]).y > 0.0 else [0, 1, 2, 0, 2, 3]:
				faces.append(corners[c])
	source.add_faces(faces, Transform3D())
	for key: Vector2i in OpenWorld._wanted(area.get_center(), area.size.x):
		var piece: Node3D = (load(OpenWorld._file(key)) as PackedScene).instantiate()
		for node: Node in piece.find_children("*", "CollisionShape3D", true, false):
			var shape: CollisionShape3D = node
			if shape.shape is HeightMapShape3D or not grown.has_point(Vector2(shape.position.x, shape.position.z)):
				continue
			var outline: PackedVector2Array = []
			if shape.shape is CylinderShape3D:
				for k: int in 6:
					outline.append(Vector2.from_angle(k * TAU / 6.0) * (shape.shape as CylinderShape3D).radius + Vector2(shape.position.x, shape.position.z))
			else:
				var flat: PackedVector2Array = []
				for point: Vector3 in shape.shape.get_debug_mesh().get_faces():
					var spot: Vector3 = shape.transform * point
					flat.append(Vector2(spot.x, spot.z))
				outline = Geometry2D.convex_hull(flat)
			_stop(source, outline, shape.position.y - 4.0)
		if key == FortPlan.PIECE:
			print("PATHS before: %d" % (piece.get_node(^"Paths") as NavigationRegion3D).navigation_mesh.get_polygon_count())
		piece.free()
	var middle: float = world.height(FortPlan.AT.x, FortPlan.AT.y)
	for wall: Array in FortPlan.SOLID:
		var half: Vector2 = wall[1] * 0.5
		var outline: PackedVector2Array = []
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			outline.append(FortPlan.spot(wall[0] + corner * half))
		_stop(source, outline, middle - 5.0)
	var paths: NavigationMesh = NavigationMesh.new()
	paths.cell_size = 0.25
	paths.cell_height = 0.25
	paths.agent_height = 1.75
	paths.agent_radius = 0.75
	paths.agent_max_climb = 0.5
	paths.agent_max_slope = 38.0
	paths.region_min_size = 24.0
	paths.border_size = 2.0
	paths.filter_baking_aabb = AABB(Vector3(area.position.x - 2.0, -80.0, area.position.y - 2.0), Vector3(area.size.x + 4.0, 200.0, area.size.y + 4.0))
	NavigationServer3D.bake_from_source_geometry_data(paths, source)
	print("PATHS after: %d, saved %d" % [paths.get_polygon_count(), ResourceSaver.save(paths, FortPlan.FILES + "paths.res", ResourceSaver.FLAG_COMPRESS)])


func _stop(source: NavigationMeshSourceGeometryData3D, outline: PackedVector2Array, low: float) -> void:
	var ring: PackedVector3Array = []
	for point: Vector2 in outline:
		ring.append(Vector3(point.x, 0.0, point.y))
	source.add_projected_obstruction(ring, low, 11.0, false)
