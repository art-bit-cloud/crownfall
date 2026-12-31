class_name LongFloor
extends StaticBody3D
## 200 metres of flat floor high over the arena, with squares of one metre: to measure and to film steps with no wall in the way.

const TOP: Vector3 = Vector3(0.0, 60.0, 0.0)


func _init() -> void:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(200.0, 1.0, 200.0)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	add_child(shape)
	var squares: Image = Image.create(2, 2, false, Image.FORMAT_RGB8)
	for i: int in 4:
		squares.set_pixel(i % 2, i / 2, Color(0.20, 0.20, 0.22) if (i % 2 + i / 2) % 2 == 0 else Color(0.29, 0.29, 0.31))
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_texture = ImageTexture.create_from_image(squares)
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	paint.uv1_triplanar = true
	paint.uv1_world_triplanar = true
	paint.uv1_scale = Vector3.ONE * 0.5
	paint.roughness = 0.9
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = box.size
	mesh.material = paint
	var look: MeshInstance3D = MeshInstance3D.new()
	look.mesh = mesh
	add_child(look)
	position = TOP + Vector3.DOWN * 0.5
