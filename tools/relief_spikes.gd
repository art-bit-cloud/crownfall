extends SceneTree
## Counts the needles of the open world: samples of the ground that stand over everything around them, as pyramids.
## Usage: godot --headless --path . -s res://tools/relief_spikes.gd

const WIDE: int = 513
const FIRST: int = 512
const STEP: float = 2.0


func _init() -> void:
	var heights: PackedFloat32Array = (load("res://assets/map/world/height.res") as Texture2D).get_image().get_data().to_float32_array()
	report("saved", heights)
	quit()


## How much a sample stands over the mean of the ring that is reach samples away.
static func over(heights: PackedFloat32Array, x: int, z: int, reach: int) -> float:
	var sum: float = 0.0
	for at: Vector2i in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]:
		sum += heights[(z + at.y * reach) * WIDE + x + at.x * reach]
	return heights[z * WIDE + x] - sum / 8.0


## It gives back how many stand more than 1.5 m over what is around them.
static func report(title: String, heights: PackedFloat32Array) -> int:
	var found: Array[Vector3] = []
	var many: PackedInt32Array = [0, 0, 0, 0]
	for z: int in range(FIRST + 6, FIRST + 251):
		for x: int in range(134, 379):
			var here: float = heights[z * WIDE + x]
			var is_top: bool = true
			for dz: int in range(-1, 2):
				for dx: int in range(-1, 2):
					is_top = is_top and here >= heights[(z + dz) * WIDE + x + dx]
			if not is_top:
				continue
			var sharp: float = over(heights, x, z, 1)
			for k: int in 4:
				many[k] += int(sharp > [0.8, 1.5, 2.5, 4.0][k])
			if sharp > 1.5:
				found.append(Vector3(-512 + x * STEP, -512 + z * STEP, sharp))
	found.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z > b.z)
	print("SPIKES %s: over 0.8 m %d, 1.5 m %d, 2.5 m %d, 4 m %d" % [title, many[0], many[1], many[2], many[3]])
	print("  sharpest (x, z, m): ", found.slice(0, 10))
	return found.size()
