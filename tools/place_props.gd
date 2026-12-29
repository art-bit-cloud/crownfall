extends SceneTree
## Spreads the props of scenes/props over the court of the lobby and over the kingdom, without building the maps again.
## In the kingdom a prop looks by itself for the nearest place against a border, outside of the ground where enemies walk: the ways stay as they were.
## Usage: godot --headless --path . -s res://tools/place_props.gd
## Writes scenes/areas/props_court.tscn and scenes/areas/props_kingdom.tscn

const PROPS: String = "res://scenes/props/"
## Half of the width that each one takes on the ground.
const HALF: Dictionary[String, float] = {"broken_knight": 0.68, "column_tall": 0.8, "column_broken": 0.8, "column_fallen": 1.1, "gothic_chest": 0.5, "banner_stand": 0.35,
	"old_barrel": 0.36, "old_crates": 0.52, "broken_crate": 0.62, "candelabrum": 0.25, "lantern_post": 0.3}
## A torch looks for its wall no farther than this.
const ARM: float = 7.0

## Name, place, turn, size.
const COURT: Array[Array] = [
	["banner_stand", Vector3(-2.5, 3.0, 33.4), 180.0, 1.15], ["banner_stand", Vector3(8.5, 3.0, 33.4), 180.0, 1.15],
	["old_crates", Vector3(14.7, 3.0, 31.6), -100.0, 1.1], ["old_barrel", Vector3(14.9, 3.0, 30.2), 40.0, 1.1], ["broken_crate", Vector3(-8.6, 3.0, 30.2), 75.0, 1.0],
	["broken_knight", Vector3(-8.3, 3.0, 26.6), 90.0, 1.05],
	["banner_stand", Vector3(2.6, 8.0, -31.6), 0.0, 1.3], ["banner_stand", Vector3(14.4, 8.0, -31.6), 0.0, 1.3],
	["candelabrum", Vector3(2.6, 4.0, -15.5), 0.0, 1.1], ["candelabrum", Vector3(14.4, 4.0, -15.5), 180.0, 1.1],
	["broken_knight", Vector3(-21.2, 0.0, 7.3), 90.0, 1.15], ["lantern_post", Vector3(16.5, 0.0, 7.3), -90.0, 1.15], ["lantern_post", Vector3(16.5, 0.0, -1.3), -90.0, 1.15],
	["candelabrum", Vector3(-26.4, 0.42, 0.9), 0.0, 1.0], ["candelabrum", Vector3(20.6, 0.42, 9.0), 40.0, 1.0],
	["old_crates", Vector3(24.4, 0.42, 13.2), -70.0, 1.0], ["old_barrel", Vector3(-3.6, 0.0, -9.3), 0.0, 1.1], ["old_crates", Vector3(-4.8, 0.0, -9.2), 10.0, 1.1], ["broken_crate", Vector3(-6.4, 0.0, -9.0), -25.0, 1.0],
	["gothic_chest", Vector3(-6.9, 8.0, -36.2), 20.0, 1.2], ["column_fallen", Vector3(-14.6, 0.0, 14.0), 200.0, 1.0],
]
## Where to look from and which way: the torch hangs on the first stone it meets.
const COURT_TORCHES: Array[Array] = [
	[Vector3(-6.0, 5.6, 24.4), Vector3.LEFT], [Vector3(12.0, 5.6, 27.5), Vector3.RIGHT], [Vector3(-0.8, 5.6, 31.0), Vector3.BACK], [Vector3(6.8, 5.6, 31.0), Vector3.BACK],
	[Vector3(-4.2, 2.4, -7.0), Vector3.FORWARD], [Vector3(-13.0, 2.4, -7.0), Vector3.FORWARD], [Vector3(-26.0, 2.6, 9.0), Vector3.LEFT],
]
const KINGDOM: Array[Array] = [
	# the trail
	["lantern_post", Vector3(-3.2, 0, 31.0), 1.1], ["broken_crate", Vector3(-4.6, 0, 18.4), 1.0], ["old_barrel", Vector3(4.2, 0, 17.6), 1.05],
	# the camp
	["banner_stand", Vector3(-5.2, 0, -10.0), 1.15], ["banner_stand", Vector3(5.2, 0, -10.0), 1.15], ["banner_stand", Vector3(-10.4, 0, 5.2), 1.15], ["old_crates", Vector3(10.6, 0, 2.6), 1.05],
	["gothic_chest", Vector3(10.4, 0, -8.6), 1.0], ["old_barrel", Vector3(3.4, 0, 11.4), 1.05], ["lantern_post", Vector3(-4.2, 0, 11.2), 1.1],
	# the forest
	["lantern_post", Vector3(24.0, 0, -4.0), 1.1], ["broken_crate", Vector3(38.0, 0, 10.8), 1.0], ["broken_knight", Vector3(50.0, 0, 3.0), 1.05], ["column_fallen", Vector3(30.0, 0, -11.0), 1.0], ["old_barrel", Vector3(52.0, 0, 7.0), 1.0],
	# the climb and the cemetery
	["lantern_post", Vector3(41.5, 0, -17.0), 1.1], ["broken_knight", Vector3(35.0, 3, -57.0), 1.0], ["candelabrum", Vector3(34.6, 3, -54.0), 1.05], ["candelabrum", Vector3(41.4, 3, -54.0), 1.05], ["old_crates", Vector3(52.0, 3, -44.0), 1.0],
	["banner_stand", Vector3(24.0, 3, -36.0), 1.15],
	# the court of the statue
	["broken_knight", Vector3(-19.0, 3, -36.8), 1.1], ["broken_knight", Vector3(-19.0, 3, -51.4), 1.1], ["banner_stand", Vector3(-3.4, 3, -56.4), 1.2], ["banner_stand", Vector3(-9.0, 3, -56.4), 1.2],
	["column_broken", Vector3(5.6, 3, -56.0), 1.0], ["old_crates", Vector3(-12.0, 3, -31.8), 1.05], ["broken_crate", Vector3(-14.0, 3, -31.8), 1.0], ["old_barrel", Vector3(2.0, 3, -31.8), 1.05],
	# the hall of the king
	["candelabrum", Vector3(-55.0, 0, -8.0), 1.2], ["candelabrum", Vector3(-55.0, 0, 8.0), 1.2], ["banner_stand", Vector3(-56.4, 0, -4.4), 1.35], ["banner_stand", Vector3(-56.4, 0, 4.4), 1.35],
	["gothic_chest", Vector3(-56.0, 0, -10.2), 1.2], ["gothic_chest", Vector3(-56.0, 0, 10.2), 1.2], ["broken_knight", Vector3(-31.8, 0, 16.4), 1.15], ["broken_knight", Vector3(-46.0, 0, -16.4), 1.15],
	["old_barrel", Vector3(-23.4, 0, -11.0), 1.1], ["broken_crate", Vector3(-23.8, 0, 10.4), 1.0], ["banner_stand", Vector3(-23.4, 0, -6.6), 1.25], ["banner_stand", Vector3(-23.4, 0, 6.6), 1.25],
]
const KINGDOM_TORCHES: Array[Array] = [
	[Vector3(-17.5, 2.3, 0), Vector3.BACK], [Vector3(-17.5, 2.3, 0), Vector3.FORWARD], [Vector3(-40, 2.6, 12), Vector3.BACK], [Vector3(-33, 2.6, -12), Vector3.FORWARD], [Vector3(-47.5, 2.6, -12), Vector3.FORWARD],
	[Vector3(-14, 5.2, -36.5), Vector3.LEFT], [Vector3(-12, 5.2, -34), Vector3.BACK], [Vector3(-15, 5.2, -52), Vector3.FORWARD],
]

var _pieces: Array[MeshInstance3D] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _court()
	await _kingdom()
	print("PLACED")
	quit()


func _court() -> void:
	var court: Node3D = (load("res://scenes/areas/lobby_court.tscn") as PackedScene).instantiate()
	court.set_script(null)
	_forget(court)
	# the ones of the last time
	if court.has_node("Props"):
		court.get_node("Props").free()
	root.add_child(court)
	await process_frame
	_gather(court)
	var out: Node3D = Node3D.new()
	out.name = "Props"
	for data: Array in COURT:
		var at: Vector3 = data[1]
		if _is_taken(at, HALF[data[0]] * float(data[3]) * 0.75):
			print("COURT %s %s touches something" % [data[0], at])
		_put(out, data[0], at, data[2], data[3])
	_hang(out, COURT_TORCHES)
	_save(out, "props_court")
	court.free()


func _kingdom() -> void:
	var world: Node3D = (load("res://assets/map/kingdom_world.scn") as PackedScene).instantiate()
	root.add_child(world)
	for i: int in 4:
		await physics_frame
	_gather(world)
	var region: NavigationRegion3D = world.get_node("Navigation")
	var map: RID = region.get_navigation_map()
	NavigationServer3D.map_set_use_async_iterations(map, false)
	for i: int in 60:
		await physics_frame
		if NavigationServer3D.map_get_iteration_id(map) > 0 and NavigationServer3D.map_get_closest_point_owner(map, Vector3.ZERO) == region.get_rid():
			break
	var out: Node3D = Node3D.new()
	out.name = "Props"
	var mine: Array[Vector3] = []
	for data: Array in KINGDOM:
		var half: float = HALF[data[0]] * float(data[2])
		var wish: Vector3 = data[1]
		var best: Vector3 = Vector3.INF
		var best_way: Vector3 = Vector3.BACK
		for ring: int in 25:
			for step: int in 24:
				var at: Vector3 = wish + Vector3.RIGHT.rotated(Vector3.UP, TAU * step / 24.0) * ring * 0.25
				at.y = _floor_at(world, at)
				if is_nan(at.y) or best.is_finite():
					continue
				var near: Vector3 = NavigationServer3D.map_get_closest_point(map, at)
				var way: Vector3 = Vector3(near.x - at.x, 0.0, near.z - at.z)
				if way.length() < half or way.length() > half + 0.9 or absf(near.y - at.y) > 0.8 or _is_taken(at, half * 0.85):
					continue
				if mine.any(func(other: Vector3) -> bool: return other.distance_to(at) < 1.3):
					continue
				best = at
				best_way = way.normalized()
			if best.is_finite():
				break
		if not best.is_finite():
			print("KINGDOM %s at %s has no place" % [data[0], wish])
			continue
		mine.append(best)
		print("KINGDOM %s %s, %.1f m from the wish" % [data[0], best.snappedf(0.1), Vector2(best.x - wish.x, best.z - wish.z).length()])
		_put(out, data[0], best, rad_to_deg(atan2(best_way.x, best_way.z)), data[2])
	_hang(out, KINGDOM_TORCHES)
	_save(out, "props_kingdom")
	world.free()


func _forget(node: Node) -> void:
	for child: Node in node.get_children():
		_forget(child)
		if child.get_script() != null and not child is MeshInstance3D:
			child.set_script(null)


func _gather(from: Node) -> void:
	_pieces.clear()
	for node: Node in from.find_children("*", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).mesh != null:
			_pieces.append(node as MeshInstance3D)


## True where a piece already stands. Ground, grass and walls are too big or too low to count: the border keeps those away.
func _is_taken(at: Vector3, half: float) -> bool:
	var room: AABB = AABB(at + Vector3(-half, 0.35, -half), Vector3(half * 2.0, 1.4, half * 2.0))
	for piece: MeshInstance3D in _pieces:
		var box: AABB = piece.global_transform * piece.mesh.get_aabb()
		if box.size.x > 5.0 or box.size.z > 5.0 or box.size.y < 0.45:
			continue
		var inner: Vector3 = Vector3(box.size.x, 0.0, box.size.z) * 0.12
		box = AABB(box.position + inner, box.size - inner * 2.0)
		if box.intersects(room):
			return true
	return false


func _floor_at(world: Node3D, at: Vector3) -> float:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.6, at + Vector3.DOWN * 3.0, 1)
	var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(ray)
	return (hit["position"] as Vector3).y if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.85 else NAN


func _hang(out: Node3D, torches: Array[Array]) -> void:
	for data: Array in torches:
		var from: Vector3 = data[0]
		var way: Vector3 = data[1]
		var reach: float = ARM
		var face: Vector3 = Vector3.ZERO
		for piece: MeshInstance3D in _pieces:
			var box: AABB = piece.global_transform * piece.mesh.get_aabb()
			if box.size.y < 2.0 or not box.intersects_segment(from, from + way * reach):
				continue
			var back: Transform3D = piece.global_transform.affine_inverse()
			var solid: TriangleMesh = piece.mesh.generate_triangle_mesh()
			if solid == null:
				continue
			var hit: Dictionary = solid.intersect_segment(back * from, back * (from + way * reach))
			if hit.is_empty():
				continue
			var at: Vector3 = piece.global_transform * (hit["position"] as Vector3)
			if at.distance_to(from) < reach:
				reach = at.distance_to(from)
				face = -way
		if face == Vector3.ZERO:
			print("TORCH from %s meets nothing" % from)
			continue
		var place: Vector3 = from + way * (reach + 0.02) + Vector3.DOWN * 0.6
		print("TORCH %s, %.1f m from the start" % [place.snappedf(0.1), reach])
		_put(out, "wall_torch", place, rad_to_deg(atan2(face.x, face.z)), 1.15)


func _put(out: Node3D, title: String, at: Vector3, turn: float, size: float) -> void:
	var prop: Node3D = (load(PROPS + title + ".tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	prop.name = title.to_pascal_case()
	out.add_child(prop, true)
	prop.owner = out
	prop.position = at
	prop.rotation.y = deg_to_rad(turn)
	prop.scale = Vector3.ONE * size
	# only what is big pushes the camera
	if not title in ["broken_knight", "column_broken", "column_fallen", "wall_torch"]:
		(prop as StaticBody3D).collision_layer = 1


func _save(out: Node3D, title: String) -> void:
	var scene: PackedScene = PackedScene.new()
	scene.pack(out)
	print("SAVE %s: %d props, %s" % [title, out.get_child_count(), error_string(ResourceSaver.save(scene, "res://scenes/areas/%s.tscn" % title))])
	out.free()
