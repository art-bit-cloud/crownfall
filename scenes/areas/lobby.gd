class_name Lobby
extends Node3D
## The square of the lobby: the crown that fell from the sky, broken around its own fire. Nobody fights here.
## The heroes are born around it, change their look at the mirror and leave for the hunt through the portal.

## The hero came near one of the spots, or left it.
signal spot_changed(id: StringName)

## Far from the kingdom, which stays loaded.
const AWAY: Vector3 = Vector3(0.0, 0.0, 1000.0)
## Where the heroes are born, in front of the crown, one for each player. The portal is behind the fire.
const SPAWNS: Array[Vector3] = [Vector3(0.0, 0.15, 11.6), Vector3(-1.9, 0.15, 11.9), Vector3(1.9, 0.15, 11.9), Vector3(-3.8, 0.15, 12.6), Vector3(3.8, 0.15, 12.6)]
## A piece out of "Pieces" that belongs to a place joins the group of this name and its id, to be clicked from above.
const SPOT_GROUP: String = "spot_"
## What can be done here: degrees around the crown (0 = north), metres from it, and how near the hero has to be.
## Only the ones that are ready answer to the key.
const SPOTS: Array[Dictionary] = [
	{"id": &"portal", "name": &"SQUARE_PORTAL", "around": 0.0, "away": 18.0, "reach": 3.2, "ready": true},
	{"id": &"mirror", "name": &"SQUARE_MIRROR", "around": 270.0, "away": 16.8, "reach": 2.6, "ready": true},
	{"id": &"merchant", "name": &"SQUARE_MERCHANT", "around": 120.0, "away": 16.2, "reach": 3.0, "ready": true},
	{"id": &"forge", "name": &"SQUARE_FORGE", "around": 240.0, "away": 15.9, "reach": 3.0, "ready": true},
	{"id": &"board", "name": &"SQUARE_BOARD", "around": 150.0, "away": 16.2, "reach": 2.8, "ready": true},
]
## Only in the Captive Sky: the crown of the middle leads inside itself, to the seven thrones.
const CROWN: Dictionary = {"id": &"crown", "name": &"SQUARE_CROWN", "around": 160.0, "away": 5.6, "reach": 6.4, "ready": true}
## Nobody walks past it, and the camera stays inside too.
const EDGE: float = 22.2
const EDGE_SIDES: int = 40
const MIRROR_AWAY: float = 18.6
const MIRROR_SIZE: float = 0.62
## The opening of the arch, with the edge inside the stone.
const MIRROR_EDGE: Array[Vector2] = [Vector2(-0.72, 1.38), Vector2(-0.72, 3.55), Vector2(-0.6, 3.9), Vector2(-0.35, 4.3), Vector2(-0.15, 4.72), Vector2(0.2, 4.72), Vector2(0.35, 4.3), Vector2(0.6, 3.9), Vector2(0.72, 3.55), Vector2(0.72, 1.38)]
const MESHES: String = "res://assets/map/meshes/"

const FIRE_RADIUS: float = 1.7
## Wet stains on the stone, as in Kingdom.MOODS.
const DAMP: float = 0.4

## What the game says and plays here.
var place: StringName = &"PLACE_SQUARE"
var ambience: StringName = &"amb_court"
var gate_sound: StringName = &"gate_open"
var step_sound: StringName = &"footstep_stone"

var _flames: Array[OmniLight3D] = []
var _power: PackedFloat32Array = []
var _time: float = 0.0
var _player: Player
var _effects: Effects
var _near: StringName = &""
var _air: Environment
## The finish of the picture here, and the light that the tone curve asks.
var profile: StringName = &"night"
var profile_light: float = 1.25


func _ready() -> void:
	for node: Node in find_children("*", "OmniLight3D", true, false):
		_flames.append(node as OmniLight3D)
		_power.append((node as OmniLight3D).light_energy)
	var heart: Node3D = $Heart
	# A wide bed of low flames, a tall one in the middle and the sparks that go up through the points of the crown.
	_burn(heart, 46, 1.0, 2.0, 1.6, FIRE_RADIUS)
	_burn(heart, 34, 1.1, 3.2, 3.0, FIRE_RADIUS * 0.45)
	var sparks: CPUParticles3D = Vfx.flames(60, 3.6, 0.09, 2.6)
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = FIRE_RADIUS
	sparks.gravity = Vector3(0.25, 0.7, 0.1)
	heart.add_child(sparks)
	var smoke: CPUParticles3D = Vfx.smoke(14, 5.0, 5.0, Color(0.05, 0.05, 0.06, 0.32))
	smoke.position.y = 4.0
	smoke.gravity = Vector3(0.2, 0.9, 0.0)
	heart.add_child(smoke)
	Sounds.add_loop(heart, &"fire_loop", 1.0, 20.0)
	for fire: Node in get_tree().get_nodes_in_group(&"fires"):
		if is_ancestor_of(fire):
			Sounds.add_loop(fire as Node3D, &"fire_loop", 1.2, 9.0)
	# The pieces of the square are big: they push the camera as well.
	($Solids as StaticBody3D).collision_layer = 1 | CameraRig.CAMERA_LAYER
	_make_edge()
	_make_mirror()
	_close_pieces()


## Takes its place in a world that already has air: from here on the air is only lent, in wake().
func settle() -> void:
	position = AWAY
	var world: WorldEnvironment = $WorldEnvironment
	_air = Grade.mark(world.environment, profile, profile_light)
	remove_child(world)
	world.queue_free()
	Settings.graphics_changed.connect(_apply_quality)
	_apply_quality()
	# The drawing of the ground is made of places in the world.
	var ground: MeshInstance3D = $Ground
	var material: ShaderMaterial = (ground.mesh.surface_get_material(0) as ShaderMaterial).duplicate()
	var area: Vector4 = material.get_shader_parameter(&"area")
	material.set_shader_parameter(&"area", area + Vector4(AWAY.x, AWAY.z, 0.0, 0.0))
	ground.material_override = material
	sleep()


## The options of the pause reach this air too (Atmosphere takes care of the one of the kingdom).
func _apply_quality() -> void:
	_air.volumetric_fog_enabled = Settings.graphics_quality > 0


func wake(player: Player, effects: Effects) -> void:
	show()
	RenderingServer.global_shader_parameter_set(&"damp", DAMP)
	process_mode = Node.PROCESS_MODE_INHERIT
	_player = player
	_effects = effects
	_near = &""
	effects.surface_at = func(_where: Vector3) -> StringName: return &"stone"
	if not player.visual.stepped.is_connected(_on_player_stepped):
		player.visual.stepped.connect(_on_player_stepped)


func sleep() -> void:
	hide()
	if _player != null and _player.visual.stepped.is_connected(_on_player_stepped):
		_player.visual.stepped.disconnect(_on_player_stepped)
	_player = null
	process_mode = Node.PROCESS_MODE_DISABLED


func air() -> Environment:
	return _air


## Where the player of this number is born.
func spawn_point(number: int = 0) -> Vector3:
	return to_global(SPAWNS[number % SPAWNS.size()])


static func spot(id: StringName) -> Dictionary:
	if id == CROWN["id"]:
		return CROWN
	for data: Dictionary in SPOTS:
		if data["id"] == id:
			return data
	return {}


func spot_point(id: StringName) -> Vector3:
	var data: Dictionary = spot(id)
	return to_global(_at(data["around"], data["away"]) + Vector3.UP * 0.15)


## All that can be done in this square.
func spots() -> Array[Dictionary]:
	return SPOTS


## Who takes care of this spot, when somebody lives there.
func keeper(_id: StringName) -> Node3D:
	return null


## Turned to the crown.
func spot_view(id: StringName) -> Vector3:
	return -_at(spot(id)["around"], 1.0)


static func _at(around: float, away: float) -> Vector3:
	return Vector3(sin(deg_to_rad(around)), 0.0, -cos(deg_to_rad(around))) * away


func _physics_process(_delta: float) -> void:
	if _player == null:
		return
	var found: StringName = &""
	var best: float = INF
	for data: Dictionary in SPOTS:
		var way: Vector3 = to_local(_player.global_position) - _at(data["around"], data["away"])
		var far: float = Vector2(way.x, way.z).length()
		if far < minf(best, data["reach"]):
			best = far
			found = data["id"]
	if found != _near:
		_near = found
		spot_changed.emit(found)


func _on_player_stepped(is_running: bool) -> void:
	_effects.play_at(step_sound, _player.global_position, 1.0 if is_running else 0.92)


## In the map, what comes near the lens is drawn in dots. Here the solid pieces already push the camera, so they stay whole.
func _close_pieces() -> void:
	var solid: Array[Mesh] = []
	for shape: Node in $Solids.get_children():
		for node: Node in $Pieces.get_children():
			var stands: MeshInstance3D = node as MeshInstance3D
			var apart: Vector3 = (shape as Node3D).position - (node as Node3D).position
			if stands != null and stands.mesh != null and Vector2(apart.x, apart.z).length() < 0.1 and not solid.has(stands.mesh):
				solid.append(stands.mesh)
	var closed: Dictionary[Material, Material] = {}
	for node: Node in $Pieces.get_children():
		var piece: MeshInstance3D = node as MeshInstance3D
		if piece == null or not solid.has(piece.mesh):
			continue
		for i: int in piece.mesh.get_surface_count():
			var own: ShaderMaterial = piece.mesh.surface_get_material(i) as ShaderMaterial
			if own == null or own.get_shader_parameter(&"opens") != true:
				continue
			if not closed.has(own):
				closed[own] = own.duplicate()
				(closed[own] as ShaderMaterial).set_shader_parameter(&"opens", false)
			piece.set_surface_override_material(i, closed[own])


func _make_edge() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Edge"
	body.collision_layer = 1 | CameraRig.CAMERA_LAYER
	body.collision_mask = 0
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(TAU * EDGE / EDGE_SIDES + 0.6, 16.0, 1.0)
	for i: int in EDGE_SIDES:
		var around: float = 360.0 / EDGE_SIDES * i
		var shape: CollisionShape3D = CollisionShape3D.new()
		shape.shape = box
		shape.position = _at(around, EDGE + 0.5) + Vector3.UP * 6.0
		shape.rotation_degrees.y = -around
		body.add_child(shape)
	add_child(body)


## A tall dark mirror under a small arch, between two banners.
func _make_mirror() -> void:
	var stand: Node3D = Node3D.new()
	stand.name = "Mirror"
	stand.position = _at(270.0, MIRROR_AWAY)
	stand.rotation_degrees.y = -270.0
	add_child(stand)
	_piece(stand, "arch", Vector3.ZERO, MIRROR_SIZE)
	for side: float in [-1.0, 1.0]:
		_piece(stand, "banner", Vector3(side * 3.0, 3.6, 0.0), 0.95)
		_piece(stand, "candles", Vector3(side * 1.25, 0.0, 1.0), 1.0)
	var glass: MeshInstance3D = MeshInstance3D.new()
	glass.mesh = _glass()
	glass.position.z = 0.05
	glass.scale = Vector3(MIRROR_SIZE, MIRROR_SIZE, 1.0)
	stand.add_child(glass)
	var light: OmniLight3D = OmniLight3D.new()
	light.position = Vector3(0.0, 1.7, 0.9)
	light.light_color = Color(0.62, 0.74, 1.0)
	light.light_energy = 0.5
	light.omni_range = 4.0
	stand.add_child(light)
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1 | CameraRig.CAMERA_LAYER
	body.collision_mask = 0
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(4.2, 4.0, 1.4)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	shape.position.y = 2.0
	body.add_child(shape)
	stand.add_child(body)


## Old silver: dark at the edges, with a pale light that crosses it.
func _glass() -> ArrayMesh:
	var shine: Gradient = Gradient.new()
	shine.offsets = PackedFloat32Array([0.0, 0.34, 0.44, 0.52, 0.60, 1.0])
	shine.colors = PackedColorArray([Color(0.03, 0.05, 0.09), Color(0.10, 0.15, 0.24), Color(0.42, 0.52, 0.66), Color(0.14, 0.20, 0.31), Color(0.27, 0.35, 0.48), Color(0.03, 0.04, 0.08)])
	var picture: GradientTexture2D = GradientTexture2D.new()
	picture.gradient = shine
	picture.fill_to = Vector2(1.0, 0.75)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_texture = picture
	# No shine of its own: the lamp on the hero would burn a white spot behind his head.
	material.metallic_specular = 0.0
	material.roughness = 1.0
	material.emission_enabled = true
	material.emission_texture = picture
	material.emission_energy_multiplier = 0.5
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	tool.set_normal(Vector3.BACK)
	for i: int in range(1, MIRROR_EDGE.size() - 1):
		for corner: Vector2 in [MIRROR_EDGE[0], MIRROR_EDGE[i], MIRROR_EDGE[i + 1]] as Array[Vector2]:
			tool.set_uv(Vector2(corner.x / 1.44 + 0.5, 1.0 - (corner.y - 1.38) / 3.34))
			tool.add_vertex(Vector3(corner.x, corner.y, 0.0))
	return tool.commit()


func _piece(parent: Node3D, title: String, where: Vector3, size: float) -> MeshInstance3D:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.mesh = load(MESHES + title + ".res")
	piece.position = where
	piece.scale = Vector3.ONE * size
	parent.add_child(piece)
	return piece


func _burn(parent: Node3D, amount: int, seconds: float, size: float, speed: float, radius: float) -> void:
	var fire: CPUParticles3D = Vfx.flames(amount, seconds, size, speed)
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fire.emission_sphere_radius = radius
	fire.spread = 22.0
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 0.8))
	shrink.add_point(Vector2(0.3, 1.0))
	shrink.add_point(Vector2(1.0, 0.1))
	fire.scale_amount_curve = shrink
	parent.add_child(fire)


func _process(delta: float) -> void:
	_time += delta
	for i: int in _flames.size():
		var beat: float = sin(_time * 7.0 + i * 1.7) * 0.06 + sin(_time * 13.0 + i * 3.1) * 0.05 + sin(_time * 23.0 + i) * 0.03
		_flames[i].light_energy = _power[i] * (1.0 + beat)
