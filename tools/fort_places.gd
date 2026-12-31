extends Node
## Looks for the ground of a fort in the open world: a wide place with few trunks, not steep, away from what already lives there.
## Usage: godot --headless --path . -s res://tools/play.gd -- fort_places --mundo

const ROOM: float = 17.0
const STEP: float = 4.0
const APART: float = 34.0


func _ready() -> void:
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(main)
	await main.ready
	var world: OpenWorld = main.field
	main.player.process_mode = Node.PROCESS_MODE_DISABLED
	main.expedition.process_mode = Node.PROCESS_MODE_DISABLED
	var taken: Array[Vector2] = []
	taken.assign(Expedition.PACKS.map(func(pack: Array) -> Vector2: return pack[0]))
	taken.append_array(Array(Battles.PLACES))
	taken.append_array(Herds.PLACES.map(func(herd: Array) -> Vector2: return herd[0]))
	taken.append_array(Array(MageErrands.HERB_PLACES) + [MageErrands.COAL_PLACE, MageErrands.CIRCLE_PLACE, Expedition.CAMP, Expedition.CHEST, Expedition.GATE])
	var trunks: Array[Vector2] = []
	for key: Vector2i in OpenWorld._wanted(Vector2(0, 768), 2000.0):
		var piece: Node3D = (load(OpenWorld._file(key)) as PackedScene).instantiate()
		for node: Node in piece.find_children("*", "CollisionShape3D", true, false):
			var shape: CollisionShape3D = node
			if not shape.shape is HeightMapShape3D:
				trunks.append(Vector2(shape.position.x, shape.position.z))
		if key == Vector2i.ZERO:
			for child: Node in piece.get_children():
				print("PART %s %s" % [child.name, child.get_class()])
		piece.free()
	print("TRUNKS %d" % trunks.size())
	var life: Image = (load("res://assets/map/world/life.res") as Texture2D).get_image()
	if life.is_compressed():
		life.decompress()
	var road: PackedVector2Array = (load("res://assets/map/world/road.res") as Curve2D).get_baked_points()
	for z: int in range(535, 1000, int(STEP)):
		for x: int in range(-230, 231, int(STEP)):
			var at: Vector2 = Vector2(x, z)
			if taken.any(func(other: Vector2) -> bool: return other.distance_to(at) < APART):
				continue
			var inside: int = trunks.filter(func(trunk: Vector2) -> bool: return trunk.distance_to(at) < ROOM).size()
			if inside > 2:
				continue
			var low: float = INF
			var high: float = -INF
			var wet: bool = false
			for i: int in 25:
				var p: Vector2 = at + Vector2(ROOM * [1.0, 0.66, 0.33][i % 3] if i < 24 else 0.0, 0.0).rotated(TAU * i / 24.0)
				low = minf(low, world.height(p.x, p.y))
				high = maxf(high, world.height(p.x, p.y))
				wet = wet or life.get_pixelv(Vector2i(p - OpenWorld.STRIP.position).clampi(0, 511)).r > 0.05
			if high - low > 6.0:
				continue
			var away: float = INF
			for p: Vector2 in road:
				away = minf(away, p.distance_to(at))
			if away < ROOM + 3.0:
				continue
			print("FORT %d %d trunks %d rise %.1f road %d y %.1f life %s" % [x, z, inside, high - low, away, world.height(x, z), wet])
	get_tree().quit()
