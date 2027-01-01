class_name CircusPlace
extends Node3D
## What the town and the great tent of the circus share: materials, pieces, lamps, dolls and the king who looks.

const CANVAS: Shader = preload("res://scenes/areas/circus/circus_canvas.gdshader")
const WOOD: Shader = preload("res://scenes/areas/shaders/stone.gdshader")
const DOLL: Shader = preload("res://scenes/areas/circus/circus_doll.gdshader")
const EYES: Shader = preload("res://scenes/areas/circus/circus_eyes.gdshader")
const MODELS: Dictionary[StringName, PackedScene] = {
	&"gate": preload("res://assets/models/circus/gate.glb"), &"stall": preload("res://assets/models/circus/stall.glb"),
	&"bigtop": preload("res://assets/models/circus/bigtop.glb"), &"post": preload("res://assets/models/circus/post.glb"),
	&"side_a": preload("res://assets/models/circus/side_a.glb"), &"side_b": preload("res://assets/models/circus/side_b.glb"),
	&"lamp": preload("res://assets/models/circus/lamp.glb"),
	&"garland": preload("res://assets/models/circus/garland.glb"), &"carousel": preload("res://assets/models/circus/carousel.glb"),
	&"wagon": preload("res://assets/models/circus/wagon.glb"), &"horse": preload("res://assets/models/circus/horse.glb"),
	&"box": preload("res://assets/models/circus/box.glb"), &"cannon": preload("res://assets/models/circus/cannon.glb"),
	&"dummy": preload("res://assets/models/circus/dummy.glb"),
	&"arena": preload("res://assets/models/circus/arena.glb"), &"throne": preload("res://assets/models/circus/throne.glb"),
	&"trapeze": preload("res://assets/models/circus/trapeze.glb"),
}
## The same body that fights, so that he also moves when he only looks.
const KING_BODY: PackedScene = preload("res://assets/models/bosses/jester_king.glb")
const BLOOD: Color = Color(1.0, 0.13, 0.05)
const WARM: Color = Color(1.0, 0.62, 0.28)

## Who the dolls look at. Without a hero nothing here moves.
var hero: Node3D
## Lent by the place, so that a blackout is a blackout.
var world: Environment
var dice: RandomNumberGenerator = RandomNumberGenerator.new()
var _paints: Dictionary[StringName, Material] = {}
var _lamps: Array[OmniLight3D] = []


func _mix_paints() -> void:
	_paints[&"canvas"] = _paint(CANVAS)
	_paints[&"canvas_eyes"] = _paint(CANVAS, {&"has_eyes": true, &"patches": 0.20, &"torn": 0.0})
	_paints[&"canvas_far"] = _paint(CANVAS, {&"patches": 0.10, &"thread": 0.0, &"dirt": 0.7, &"torn": 0.0})
	var plank: Dictionary[StringName, Variant] = {
		&"map_a": load("res://assets/textures/map/medieval_wood_a.png"), &"map_b": load("res://assets/textures/map/medieval_wood_b.png"),
		&"tint": Vector3(0.62, 0.52, 0.44), &"moss": 0.0, &"uses_uv": true,
	}
	_paints[&"wood"] = _paint(WOOD, plank)
	_paints[&"wood_box"] = _paint(WOOD, plank)
	_paints[&"rope"] = _plain(Color(0.33, 0.25, 0.155), 0.95)
	_paints[&"iron"] = _plain(Color(0.045, 0.045, 0.05), 0.55, 0.7)
	_paints[&"dark"] = _plain(Color(0.030, 0.032, 0.045), 1.0)
	_paints[&"flag"] = _plain(Color(0.36, 0.05, 0.06), 0.95)
	var gold: StandardMaterial3D = _plain(Color(0.78, 0.52, 0.17), 0.42, 0.6)
	# it shows the way from everywhere
	gold.emission_enabled = true
	gold.emission = Color(0.62, 0.36, 0.09)
	gold.emission_energy_multiplier = 0.9
	_paints[&"gold"] = gold
	var lamp: StandardMaterial3D = _plain(Color(1.0, 0.72, 0.36), 0.6)
	lamp.emission_enabled = true
	lamp.emission = WARM
	lamp.emission_energy_multiplier = 7.0
	_paints[&"glow"] = lamp


static func _paint(shader: Shader, values: Dictionary[StringName, Variant] = {}) -> ShaderMaterial:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = shader
	for key: StringName in values:
		paint.set_shader_parameter(key, values[key])
	return paint


static func _plain(color: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = rough
	paint.metallic = metal
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint


func _stand(model: StringName, where: Vector3, turn: float = 0.0, size: float = 1.0, is_far: bool = false) -> Node3D:
	var piece: Node3D = MODELS[model].instantiate()
	piece.position = where
	piece.rotation.y = turn
	piece.scale = Vector3.ONE * size
	add_child(piece)
	for node: Node in piece.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		for i: int in part.mesh.get_surface_count():
			var paint: StringName = StringName(part.mesh.surface_get_material(i).resource_name)
			if is_far and paint == &"canvas":
				paint = &"canvas_far"
			if _paints.has(paint):
				part.set_surface_override_material(i, _paints[paint])
			if paint in [&"glow", &"rope"]:
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return piece


## A model of Meshy, about 1 m long and with its middle anywhere: as long as asked and with its feet on the place.
func _stand_prop(model: StringName, where: Vector3, turn: float, length: float) -> Node3D:
	var piece: Node3D = _stand(model, Vector3.ZERO)
	var box: AABB = AABB()
	for node: Node in piece.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		var own: AABB = part.transform * part.get_aabb()
		box = own if box.size == Vector3.ZERO else box.merge(own)
	var size: float = length / box.size.x
	piece.transform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), where) * Transform3D(Basis.IDENTITY, -Vector3(box.get_center().x, box.position.y, box.get_center().z))
	return piece


func _solid(shape: Shape3D, where: Vector3, turn: float = 0.0, layer: int = 65) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.position = where
	body.rotation.y = turn
	var touch: CollisionShape3D = CollisionShape3D.new()
	touch.shape = shape
	body.add_child(touch)
	add_child(body)


func _block(size: Vector3, where: Vector3, turn: float = 0.0, layer: int = 65) -> void:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	_solid(shape, where, turn, layer)


func _drum(radius: float, tall: float, where: Vector3, layer: int = 65) -> void:
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = radius
	shape.height = tall
	_solid(shape, where + Vector3.UP * tall * 0.5, 0.0, layer)


func _scatter(mesh: Mesh, places: Array, paint: Material, shadow: GeometryInstance3D.ShadowCastingSetting) -> MultiMeshInstance3D:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
	var field: MultiMeshInstance3D = MultiMeshInstance3D.new()
	field.multimesh = many
	field.material_override = paint
	field.cast_shadow = shadow
	add_child(field)
	return field


func _hang_garland(from: Vector3, to: Vector3) -> Node3D:
	var piece: Node3D = _stand(&"garland", from)
	var way: Vector3 = to - from
	piece.transform = Transform3D(Basis(Vector3.UP, atan2(-way.z, way.x)) * Basis.from_scale(Vector3(way.length() / 8.0, 1.0, 1.0)), from)
	return piece


func _lamp(where: Vector3, energy: float, reach: float) -> OmniLight3D:
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_color = WARM
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.light_specular = 0.3
	lamp.position = where
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 60.0
	lamp.distance_fade_length = 20.0
	lamp.set_meta(&"energy", energy)
	_lamps.append(lamp)
	add_child(lamp)
	return lamp


## A doll that can be turned: it looks at +Z of the node that is given back.
func _doll(where: Vector3, turn: float, size: float = 0.70) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = where
	holder.rotation.y = turn
	add_child(holder)
	var doll: Node3D = _stand_prop(&"dummy", Vector3.ZERO, 0.0, size)
	doll.reparent(holder, false)
	for node: Node in doll.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		if not _paints.has(&"doll"):
			# years in the mud
			var skin: BaseMaterial3D = part.mesh.surface_get_material(0)
			var box: AABB = part.get_aabb()
			_paints[&"doll"] = _paint(DOLL, {
				&"skin": skin.albedo_texture, &"bumps": skin.normal_texture,
				&"neck": box.position + box.size * Vector3(0.5, 0.735, 0.36),
			})
		part.set_surface_override_material(0, _paints[&"doll"])
		part.set_instance_shader_parameter(&"head_tilt", dice.randf_range(-0.32, 0.32))
		holder.set_meta(&"head", part)
	return holder


func _give_seat(holder: Node3D) -> void:
	var crate: BoxMesh = BoxMesh.new()
	crate.size = Vector3(0.55, 0.42, 0.45)
	var seat: MeshInstance3D = MeshInstance3D.new()
	seat.mesh = crate
	seat.material_override = _paints[&"wood"]
	seat.position = Vector3(0.0, 0.21, -0.22)
	holder.add_child(seat)


## The king himself, always far, always looking.
func _stand_king() -> Node3D:
	var holder: Node3D = Node3D.new()
	add_child(holder)
	var body: Node3D = KING_BODY.instantiate()
	# the holder looks at +Z
	body.rotation.y = PI
	holder.add_child(body)
	for node: Node in body.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		var paint: BaseMaterial3D = part.mesh.surface_get_material(0).duplicate()
		paint.albedo_color = Color(0.62, 0.60, 0.62)
		part.set_surface_override_material(0, paint)
	var clips: AnimationPlayer = body.find_children("*", "AnimationPlayer", true, false)[0]
	clips.get_animation(&"idle").loop_mode = Animation.LOOP_LINEAR
	holder.set_meta(&"clips", clips)
	clips.animation_finished.connect(func(_clip: StringName) -> void: clips.play(&"idle", 0.3))
	_king_does(holder, &"idle")
	return holder


## One gesture, and then he waits as in the fight. He never stands like a statue.
func _king_does(king: Node3D, clip: StringName) -> void:
	var clips: AnimationPlayer = king.get_meta(&"clips")
	clips.play(clip, 0.0)


func _cry(sound: StringName, where: Vector3, loud: float) -> void:
	var voice: AudioStreamPlayer3D = _sound("res://assets/audio/circus/%s.wav" % sound, where, loud, 12.0, 70.0)
	voice.global_position = where
	voice.finished.connect(voice.queue_free)


## Two smiling eyes that shut when somebody comes nearer than this.
func _eyes(where: Vector3, wide: float, shy: float) -> void:
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = Vector2(wide, wide * 0.5)
	var pair: MeshInstance3D = MeshInstance3D.new()
	pair.mesh = sheet
	pair.material_override = _paint(EYES, {&"shy": shy, &"luck": dice.randf() * 20.0})
	pair.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pair.position = where
	add_child(pair)


## The dolls only move when nobody looks.
static func is_unseen(eye: Camera3D, where: Vector3) -> bool:
	return (-eye.global_basis.z).dot((where + Vector3.UP - eye.global_position).normalized()) < 0.30


func _face_hero(doll: Node3D) -> void:
	var way: Vector3 = hero.global_position - doll.global_position
	doll.rotation.y = atan2(way.x, way.z)
	_look_at_hero(doll)


## Only the head, however far back it has to go.
func _look_at_hero(doll: Node3D) -> void:
	var way: Vector3 = hero.global_position - doll.global_position
	(doll.get_meta(&"head") as MeshInstance3D).set_instance_shader_parameter(&"head_turn", wrapf(atan2(way.x, way.z) - doll.global_rotation.y, -PI, PI))


func _sound(path: String, where: Vector3, loud: float, size: float, reach: float) -> AudioStreamPlayer3D:
	var voice: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	voice.stream = load(path)
	voice.volume_db = loud
	voice.unit_size = size
	voice.max_distance = reach
	voice.bus = &"Ambience"
	voice.position = where
	voice.autoplay = true
	add_child(voice)
	return voice
