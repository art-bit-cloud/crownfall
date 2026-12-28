class_name VharogStream
extends MeshInstance3D
## The jet of the king: two sheets that open and fall from the mouth to the floor. Only a picture; the cone of the blow hurts.

const RINGS: int = 26
const ACROSS: int = 14
const REACH: float = 4.7

var is_open: bool = false

var _paint: ShaderMaterial = ShaderMaterial.new()
var _head: float = 0.0
var _tail: float = 1.0


func _ready() -> void:
	_paint.shader = preload("res://scenes/enemies/vharog/vharog_stream.gdshader")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()


## Made again for the height of the mouth at each blow.
func shape(height: float) -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer: int in 2:
		for i: int in RINGS + 1:
			var t: float = float(i) / RINGS
			var wide: float = lerpf(0.10, tan(deg_to_rad(24.0)) * REACH, pow(t, 1.15)) * (1.0 if layer == 0 else 0.62)
			var drop: float = (t * 0.25 + t * t * 0.75) * (height - 0.05)
			for k: int in ACROSS + 1:
				var s: float = float(k) / ACROSS
				var round_: float = sin(s * PI) * (0.10 + 0.22 * t * (1.0 - t)) * (1.0 if layer == 0 else -0.6)
				tool.set_uv(Vector2(s + layer * 0.37 if layer == 0 else s, t))
				tool.add_vertex(Vector3((s - 0.5) * 2.0 * wide, -drop + round_, -REACH * t))
	var row: int = ACROSS + 1
	for layer: int in 2:
		var first: int = layer * (RINGS + 1) * row
		for i: int in RINGS:
			for k: int in ACROSS:
				var a: int = first + i * row + k
				for index: int in [a, a + row, a + 1, a + 1, a + row, a + row + 1]:
					tool.add_index(index)
	tool.generate_normals()
	tool.set_material(_paint)
	mesh = tool.commit()


func open(height: float) -> void:
	shape(height)
	is_open = true
	_head = 0.0
	_tail = 0.0
	show()


func close() -> void:
	is_open = false


func _process(delta: float) -> void:
	if not visible or HitStop.is_active():
		return
	_head = minf(_head + delta * 3.4, 1.0)
	if not is_open:
		_tail += delta * 3.0
		if _tail >= 1.0:
			hide()
	_paint.set_shader_parameter(&"head", _head)
	_paint.set_shader_parameter(&"tail", _tail)
