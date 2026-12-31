class_name Ink
extends RefCounted
## The own paint of heroes, enemies and bosses: each material gets a twin, only on them; the same sword on the ground stays as it is.
## The black line around them is off, by order of the owner of the game: "-- --ink=1" (fine) or "-- --ink=2" (strong) shows it, to compare.

const LINE: ShaderMaterial = preload("res://scenes/components/ink.tres")
## None, fine and strong, in pixels of a screen of 1080 lines.
const WIDTHS: Array[float] = [0.0, 1.8, 3.8]
## Lights are not outlined.
const LIGHTS: Array[String] = ["glow", "soul", "life", "Spirit", "flame"]

const Paint: GDScript = preload("res://scenes/components/character_paint.gd")

static var _twins: Dictionary[Material, Material] = {}
## Without the line nobody pays for drawing the body twice.
static var _has_line: bool = false


## Call it before the first character is drawn.
static func set_strength(strength: int) -> void:
	_has_line = strength > 0
	RenderingServer.global_shader_parameter_set(&"ink_width", WIDTHS[clampi(strength, 0, WIDTHS.size() - 1)])


## Whether this material is the twin that a character wears.
static func is_twin(paint: Material) -> bool:
	return paint != null and _twins.values().has(paint)


static func draw(root: Node) -> void:
	if _twins.is_empty():
		for word: String in OS.get_cmdline_user_args():
			if word.begins_with("--ink="):
				set_strength(int(word.get_slice("=", 1)))
	for node: Node in [root] + root.find_children("*", "MeshInstance3D", true, false):
		var piece: MeshInstance3D = node as MeshInstance3D
		if piece == null or piece.mesh == null:
			continue
		for surface: int in piece.mesh.get_surface_count():
			# What was painted for this one alone, as the light of a rarity, keeps its own paint.
			if piece.get_surface_override_material(surface) == null:
				piece.set_surface_override_material(surface, _twin(piece.mesh.surface_get_material(surface)))


## The paint that a character wears in place of this one. Null for what keeps its own.
static func twin_of(source: Material) -> Material:
	return _twin(source)


static func _twin(source: Material) -> Material:
	var paint: BaseMaterial3D = source as BaseMaterial3D
	if paint == null or paint.next_pass != null or LIGHTS.has(paint.resource_name) or paint.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return null
	if not _twins.has(source):
		var twin: Material = Paint.of(paint)
		if twin == null:
			twin = paint.duplicate() as Material
		if _has_line:
			twin.next_pass = LINE
		_twins[source] = twin
	return _twins[source]
