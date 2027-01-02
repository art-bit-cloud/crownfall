extends Node
## Looks for a wide and even clearing for a building of the story, away from everything that is already in the valley.
## Usage: godot --headless --path . -s res://tools/play.gd -- story_places --mundo

const ROOM: float = 14.0
const STEP: float = 5.0
## The packs, battles, herds and mages, and the packs and fires of the branches ouro-e-missoes and niveis.
const TAKEN: PackedVector2Array = [Vector2(94, 560), Vector2(-110, 686), Vector2(52, 644), Vector2(-68, 620), Vector2(52, 764), Vector2(-80, 842), Vector2(-26, 902), Vector2(130, 878), Vector2(-222, 614), Vector2(238, 634), Vector2(108, 790), Vector2(-94, 798), Vector2(206, 892), Vector2(-232, 954), Vector2(28, 982), Vector2(-50, 530), Vector2(62, 530), Vector2(-2, 562), Vector2(62, 626), Vector2(-70, 622), Vector2(-34, 694), Vector2(86, 826), Vector2(74, 898), Vector2(-20, 790), Vector2(38, 862), Vector2(27, 529), Vector2(-104, 537), Vector2(92, 559), Vector2(0, 614), Vector2(-110, 684), Vector2(115, 516), Vector2(127, 879), Vector2(-25, 901), Vector2(-100, 838), Vector2(-22, 640), Vector2(4, 489), Vector2(-20, 524), Vector2(52, 559), Vector2(87, 589), Vector2(-138, 624), Vector2(-90, 747), Vector2(-50, 775), Vector2(17, 795), Vector2(67, 795), Vector2(-120, 815), Vector2(102, 860), Vector2(-30, 870), Vector2(-105, 870), Vector2(37, 908), Vector2(102, 908)]


func _ready() -> void:
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(main)
	await main.ready
	var world: OpenWorld = main.field
	main.player.process_mode = Node.PROCESS_MODE_DISABLED
	main.expedition.set_physics_process(false)
	var life: Image = (load("res://assets/map/world/life.res") as Texture2D).get_image()
	if life.is_compressed():
		life.decompress()
	var road: PackedVector2Array = (load("res://assets/map/world/road.res") as Curve2D).get_baked_points()
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = ROOM
	var ask: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	ask.shape = ball
	ask.collision_mask = 1
	for key: Vector2i in OpenWorld._wanted(Vector2(0, 768), 2000.0):
		var middle: Vector2 = OpenWorld.rect_of(key).get_center()
		world.prepare(middle)
		for i: int in 3:
			await get_tree().physics_frame
		var area: Rect2 = OpenWorld.rect_of(key)
		var z: float = area.position.y + STEP * 0.5
		while z < area.end.y:
			var x: float = area.position.x + STEP * 0.5
			while x < area.end.x:
				_try(main, world, Vector2(x, z), life, road, ask)
				x += STEP
			z += STEP
	get_tree().quit()


func _try(main: Main, world: OpenWorld, at: Vector2, life: Image, road: PackedVector2Array, ask: PhysicsShapeQueryParameters3D) -> void:
	var low: float = INF
	var high: float = -INF
	for i: int in 13:
		var p: Vector2 = at + (Vector2(ROOM if i % 2 == 0 else ROOM * 0.5, 0.0).rotated(TAU * i / 12.0) if i < 12 else Vector2.ZERO)
		low = minf(low, world.height(p.x, p.y))
		high = maxf(high, world.height(p.x, p.y))
	if high - low > 2.6 or absf(at.x) > 236.0:
		return
	var dot: Vector2i = Vector2i(at - OpenWorld.STRIP.position).clampi(0, 511)
	if life.get_pixelv(dot).r > 0.05:
		return
	for other: Vector2 in TAKEN:
		if at.distance_to(other) < 27.0:
			return
	ask.transform.origin = world.ground_point(at.x, at.y) + Vector3.UP * 1.0
	for hit: Dictionary in main.get_world_3d().direct_space_state.intersect_shape(ask, 32):
		var body: CollisionObject3D = hit["collider"]
		if not body.shape_owner_get_shape(body.shape_find_owner(hit["shape"]), 0) is HeightMapShape3D:
			return
	var away: float = INF
	for p: Vector2 in road:
		away = minf(away, p.distance_to(at))
	print("PLACE %d %d road %d rise %.1f y %.1f" % [at.x, at.y, away, high - low, world.height(at.x, at.y)])
