class_name WingPlumes
extends RefCounted
## The mesh of the light behind wings that awoke: a fan of long feathers for one side, made once for each shape.

const FEATHERS: int = 10
const STEPS: int = 12
## Over the horizon, for the first feather and the last.
const HIGH: float = 1.32
const LOW: float = -0.75

static var _made: Dictionary[Vector2, ArrayMesh] = {}


## shape: metres of the width of a feather, and how much it bends down. For the right side, from its joint, on the plane of the wing.
static func mesh(shape: Vector2) -> ArrayMesh:
	if _made.has(shape):
		return _made[shape]
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var first: int = 0
	for feather: int in FEATHERS:
		var share: float = feather / float(FEATHERS - 1)
		var long: float = lerpf(1.5, 0.85, pow(share, 0.8))
		var angle: float = lerpf(HIGH, LOW, share)
		var spot: Vector2 = Vector2(0.02, 0.12 - 0.22 * share)
		for step: int in STEPS + 1:
			var along: float = step / float(STEPS)
			var way: Vector2 = Vector2.from_angle(angle - shape.y * along)
			if step > 0:
				spot += way * long / STEPS
			var wide: Vector2 = way.orthogonal() * shape.x * (0.35 + 0.65 * sin(PI * pow(along, 0.8)))
			for side: int in 2:
				tool.set_uv(Vector2(side, along))
				tool.set_uv2(Vector2(share * FEATHERS, 0.0))
				var point: Vector2 = spot + wide * (side - 0.5)
				# each one a little behind the one before, and bent back
				tool.add_vertex(Vector3(point.x, point.y, 0.05 + 0.012 * feather + 0.22 * along * along))
			if step > 0:
				var at: int = first + step * 2
				for corner: int in [at - 2, at - 1, at, at - 1, at + 1, at]:
					tool.add_index(corner)
		first += (STEPS + 1) * 2
	# painted by who uses it, but whoever looks for the name of a material finds one (RarityGlow)
	tool.set_material(StandardMaterial3D.new())
	_made[shape] = tool.commit()
	return _made[shape]
