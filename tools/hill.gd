class_name Hill
extends StaticBody3D
## A ramp of so many degrees that goes up to -Z, high over the arena, or low ledges of 9 by 50 centimetres when below zero (he does not climb higher ones: the stairs of the game have a ramp under them). To measure and to film.

const TOP: Vector3 = Vector3(0.0, 80.0, 0.0)
const RISE: float = 0.09
const RUN: float = 0.50


func _init(degrees: float) -> void:
	position = TOP
	if degrees >= 0.0:
		var turn: Basis = Basis(Vector3.RIGHT, deg_to_rad(degrees))
		_box(Vector3(60.0, 1.0, 90.0), Transform3D(turn, turn * Vector3.DOWN * 0.5))
		return
	for i: int in range(-60, 60):
		_box(Vector3(20.0, 1.0, RUN), Transform3D(Basis.IDENTITY, Vector3(0.0, i * RISE - 0.5, -i * RUN)))


func _box(size: Vector3, place: Transform3D) -> void:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	shape.transform = place
	add_child(shape)
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	if size.z > 10.0:
		var squares: Image = Image.create(2, 2, false, Image.FORMAT_RGB8)
		for i: int in 4:
			squares.set_pixel(i % 2, i / 2, Color(0.20, 0.20, 0.22) if (i % 2 + i / 2) % 2 == 0 else Color(0.29, 0.29, 0.31))
		paint.albedo_texture = ImageTexture.create_from_image(squares)
		paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		paint.uv1_triplanar = true
		paint.uv1_scale = Vector3.ONE * 0.5
	else:
		paint.albedo_color = Color(0.24, 0.24, 0.27) if roundi(place.origin.y / RISE) % 2 == 0 else Color(0.30, 0.30, 0.33)
	paint.roughness = 0.9
	mesh.material = paint
	var look: MeshInstance3D = MeshInstance3D.new()
	look.mesh = mesh
	look.transform = place
	add_child(look)
