class_name ThroneRoom
extends Node3D
## The Room of the Seven Thrones: the inside of the crown of the Captive Sky. Each throne has the face of its king, and a crack of gold
## goes from it to the heart once he fell. It only shows the campaign: what each throne does is in Main.

## The hero came near a throne (the id of its king) or near the heart, or left it.
signal near_changed(spot: StringName)

const S := Campaign.Standing
const HEART: StringName = &"heart"
const PLACE: Vector3 = Vector3(0.0, 0.0, 1800.0)
const PITCH: float = -7.0
## Nobody walks past it. A throne is used from the foot of its steps.
const EDGE: float = 15.6
const EDGE_SIDES: int = 32
const STEPS: float = 3.05
const STAND: float = 8.2
const REACH: float = 2.5
const HEART_REACH: float = 2.9

## The bodies of the spirits. Who has no body in the game yet stays in the shadow.
const GHOSTS: Array[String] = ["king", "bosses/bishop", "bosses/jester_king", "bosses/duelist", "", "", ""]
const MESHES: String = "res://assets/map/meshes/"
const MODELS: String = "res://assets/models/"
const HERE: String = "res://scenes/areas/thrones/"
const AWAY: float = 12.4
## The seat of each king, in sevenths of a turn from the north: the last one in front of who comes in, the others by the two sides.
const SEATS: Array[int] = [4, 5, 6, 3, 2, 1, 0]
const GOLD: Color = Color(1.0, 0.66, 0.28)
const COLD: Color = Color(0.45, 0.62, 1.0)

## Of each king, in the order of the chapters.
var states: Array[Campaign.Standing] = [S.UNKNOWN, S.UNKNOWN, S.UNKNOWN, S.UNKNOWN, S.UNKNOWN, S.UNKNOWN, S.UNKNOWN]
var near: StringName = &""
var air: Environment
var _noise: Texture2D = load("res://assets/map/heaven/clouds.res")
var _player: Player
var _effects: Effects
var _small: Node3D = Node3D.new()
var _time: float = 0.0
var _lit: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]


func _ready() -> void:
	position = PLACE
	for king: int in 7:
		if states[king] == S.FALLEN:
			_lit[SEATS[king]] = 1.0
	_air()
	_floor()
	_walls()
	_make_heart()
	for king: int in 7:
		_throne(king)
	_close()


func know(campaign: Campaign) -> void:
	for king: int in 7:
		states[king] = campaign.standing(StringName("king_%d" % (king + 1)))


func wake(player: Player, effects: Effects) -> void:
	_player = player
	_effects = effects
	effects.surface_at = func(_where: Vector3) -> StringName: return &"stone"
	player.visual.stepped.connect(_on_stepped)


func sleep() -> void:
	if _player != null and _player.visual.stepped.is_connected(_on_stepped):
		_player.visual.stepped.disconnect(_on_stepped)
	_player = null
	process_mode = Node.PROCESS_MODE_DISABLED


func _exit_tree() -> void:
	sleep()


func _on_stepped(is_running: bool) -> void:
	_effects.play_at(&"footstep_stone", _player.global_position, 1.0 if is_running else 0.92)


## By the door that does not exist, or in front of the throne of this king.
func born(king: StringName = &"") -> Vector3:
	return to_global((Vector3(0.0, 0.0, 9.4) if king == &"" else place_of(_number(king), STAND - 1.2)) + Vector3.UP * 0.15)


func ahead(king: StringName = &"") -> Vector3:
	return Vector3.FORWARD if king == &"" else _way(_number(king))


func _number(king: StringName) -> int:
	return int(String(king).trim_prefix("king_")) - 1


func _physics_process(_delta: float) -> void:
	if _player == null:
		return
	var at: Vector3 = to_local(_player.global_position)
	at.y = 0.0
	var found: StringName = HEART if at.length() < HEART_REACH else &""
	for king: int in 7:
		if at.distance_to(place_of(king, STAND)) < REACH:
			found = StringName("king_%d" % (king + 1))
	if found != near:
		near = found
		near_changed.emit(found)


func _process(delta: float) -> void:
	_time += delta
	_small.rotation.y = sin(_time * 0.16) * 0.10
	_small.position.y = sin(_time * 0.7) * 0.07
	if _player != null:
		RenderingServer.global_shader_parameter_set(&"hero_place", _player.get_global_transform_interpolated().origin + Vector3.UP)


## The floor, the steps of each throne and the wall, for the hero and for the camera.
func _close() -> void:
	var body: StaticBody3D = _solid(1)
	var ground: BoxShape3D = BoxShape3D.new()
	ground.size = Vector3(50.0, 1.0, 50.0)
	_shape(body, ground, Vector3.DOWN * 0.5)
	for king: int in 7:
		var foot: CylinderShape3D = CylinderShape3D.new()
		foot.radius = STEPS * (1.55 if king == 6 else (1.08 if king == 0 else 1.0))
		foot.height = 5.0
		_shape(body, foot, place_of(king) + Vector3.UP * 2.5)
	var wall: StaticBody3D = _solid(1 | CameraRig.CAMERA_LAYER)
	for i: int in EDGE_SIDES:
		var turn: float = TAU * i / EDGE_SIDES
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(TAU * EDGE / EDGE_SIDES + 0.5, 12.0, 1.0)
		_shape(wall, box, Vector3(sin(turn), 0.0, -cos(turn)) * (EDGE + 0.5) + Vector3.UP * 5.0).rotation.y = -turn


## The room stands still while its images are made behind the curtain, and the floor has to hold the hero all the same.
func _solid(layer: int) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
	add_child(body)
	return body


func _shape(body: StaticBody3D, shape: Shape3D, at: Vector3) -> CollisionShape3D:
	var node: CollisionShape3D = CollisionShape3D.new()
	node.shape = shape
	node.position = at
	body.add_child(node)
	return node


func place_of(king: int, away: float = AWAY) -> Vector3:
	return _way(king) * away


func _way(king: int) -> Vector3:
	var turn: float = SEATS[king] / 7.0 * TAU
	return Vector3(sin(turn), 0.0, -cos(turn))


func _shader(file: String, values: Dictionary = {}) -> ShaderMaterial:
	var sheet: ShaderMaterial = ShaderMaterial.new()
	sheet.shader = load(file if file.begins_with("res://") else HERE + file + ".gdshader")
	sheet.set_shader_parameter(&"noise", _noise)
	for key: StringName in values:
		sheet.set_shader_parameter(key, values[key])
	return sheet


func _air() -> void:
	air = (load("res://assets/map/heaven/air.tres") as Environment).duplicate()
	air.ambient_light_color = Color(0.46, 0.50, 0.60)
	air.ambient_light_energy = 0.38
	air.fog_light_color = Color(0.030, 0.034, 0.060)
	air.volumetric_fog_density = 0.014
	air.volumetric_fog_albedo = Color(0.70, 0.72, 0.84)
	air.volumetric_fog_enabled = Settings.graphics_quality > 0
	var finish: NightFinish = NightFinish.new()
	add_child(finish)
	var moon: DirectionalLight3D = DirectionalLight3D.new()
	moon.basis = Basis.looking_at(-Vector3(0.45, 0.85, 0.30).normalized())
	moon.light_color = Color(0.70, 0.79, 0.95)
	moon.light_energy = 0.5
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 60.0
	add_child(moon)
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 120.0
	ball.height = 240.0
	ball.material = _shader("res://scenes/areas/shaders/captive_vault.gdshader", {&"hole": Vector3(0.0, 1.0, -0.25), &"hole_size": 0.62, &"below": Vector3(0.050, 0.046, 0.085)})
	_mesh(self, ball, Transform3D.IDENTITY).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _mesh(parent: Node3D, mesh: Mesh, form: Transform3D, sheet: Material = null) -> MeshInstance3D:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.mesh = mesh
	piece.transform = form
	piece.material_override = sheet
	parent.add_child(piece)
	return piece


func _model(parent: Node3D, file: String, at: Vector3, size: float, turn: Vector3 = Vector3.ZERO) -> Node3D:
	var piece: Node3D
	if file.ends_with(".res"):
		piece = MeshInstance3D.new()
		(piece as MeshInstance3D).mesh = load(MESHES + file)
	else:
		piece = (load(file if file.begins_with("res://") else MODELS + file) as PackedScene).instantiate()
	piece.position = at
	piece.rotation_degrees = turn
	piece.scale = Vector3.ONE * size
	parent.add_child(piece)
	return piece


func _floor() -> void:
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = 24.0
	disc.bottom_radius = 24.0
	disc.height = 1.0
	disc.radial_segments = 96
	_mesh(self, disc, Transform3D(Basis.IDENTITY, Vector3.DOWN * 0.5), _shader("crown_floor", {&"heart": Vector2(PLACE.x, PLACE.z), &"lit": _lit}))


## The walls are the great Crown: the part of each living king is torn from the others and dark; the one of a fallen king is back, with gold.
func _walls() -> void:
	for king: int in 7:
		var out: Vector3 = _way(king)
		var is_back: bool = states[king] == S.FALLEN
		var form: Transform3D = Transform3D(Basis(Vector3.UP, -SEATS[king] / 7.0 * TAU), Vector3.ZERO)
		if not is_back:
			form = Transform3D(Basis(out, 0.05 * (king % 3 - 1)) * Basis(out.cross(Vector3.UP), -0.075) * form.basis, out * 1.2 + Vector3.DOWN * (0.3 + 0.5 * (king % 2)))
		_mesh(self, CrownSmith.part(14.0 if king == 6 else 10.0, false, _iron(is_back)), form)
		if is_back:
			for side: float in [-0.24, 0.24]:
				_lamp(out.rotated(Vector3.UP, side) * 14.2 + Vector3.UP * 1.2, Color(1.0, 0.74, 0.44), 1.7, 8.0)
			_lamp(out * 14.4 + Vector3.UP * 9.0, Color(1.0, 0.78, 0.50), 2.0, 9.0)
		else:
			_lamp(out * 13.6 + Vector3.UP * 8.5, COLD, 1.5, 10.0)


func _iron(is_back: bool) -> ShaderMaterial:
	return _shader("res://scenes/areas/shaders/captive_iron.gdshader", {&"glow": Color(1.0, 0.50, 0.12) if is_back else Color(0.20, 0.16, 0.42), &"glow_power": 3.2 if is_back else 0.35})


func _lamp(at: Vector3, color: Color, power: float, reach: float, parent: Node3D = self) -> OmniLight3D:
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = power
	lamp.omni_range = reach
	parent.add_child(lamp)
	return lamp


## The floating Crown of the middle is the same as the walls, small: it comes together part by part.
func _make_heart() -> void:
	add_child(_small)
	for king: int in 7:
		var out: Vector3 = _way(king)
		var is_back: bool = states[king] == S.FALLEN
		var form: Transform3D = Transform3D(Basis(Vector3.UP, -SEATS[king] / 7.0 * TAU).scaled(Vector3.ONE * 0.15), Vector3.UP * 6.7)
		if not is_back:
			form = Transform3D(Basis(out, 0.28 * (king % 3 - 1)) * Basis(out.cross(Vector3.UP), -0.22) * form.basis, out * 0.75 + Vector3.UP * (6.6 + 0.4 * sin(king * 2.1)))
		_mesh(_small, CrownSmith.part(14.0 if king == 6 else 10.0, is_back, _iron(is_back)), form)
		if is_back:
			_lamp(out * 3.2 + Vector3.UP * 7.0, GOLD, 1.8, 3.2)
	var share: float = states.count(S.FALLEN) / 7.0
	_lamp(Vector3.UP * 7.0, GOLD, 1.6 + 4.0 * share, 10.0)
	_motes(self, Vector3.UP * 6.2, roundi(30 + 110 * share), 1.9, 4.0)


func _paint(color: Color, metal: float, rough: float) -> StandardMaterial3D:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = color
	paint.metallic = metal
	paint.roughness = rough
	paint.uv1_triplanar = true
	paint.roughness_texture = _noise
	return paint


func _box(parent: Node3D, size: Vector3, at: Vector3, paint: Material, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	return _mesh(parent, box, Transform3D(Basis.from_euler(turn * PI / 180.0), at), paint)


## A seat with worn rails on its edges and a stone in front, so that it is not a plain box.
func _edged(parent: Node3D, size: Vector3, at: Vector3, paint: Material, rail: Material) -> void:
	_box(parent, size, at, paint)
	for side: float in [-1.0, 1.0]:
		_box(parent, Vector3(size.x + 0.12, 0.10, 0.10), at + Vector3(0.0, side * size.y * 0.5, size.z * 0.5), rail)
		_box(parent, Vector3(0.10, size.y, 0.10), at + Vector3(side * size.x * 0.5, 0.0, size.z * 0.5), rail)
		_box(parent, Vector3(0.10, 0.10, size.z), at + Vector3(side * size.x * 0.5, size.y * 0.5, 0.0), rail)
	_box(parent, Vector3(size.y, size.y, 0.10) * Vector3(0.42, 0.42, 1.0), at + Vector3(0.0, 0.0, size.z * 0.5), rail, Vector3(0.0, 0.0, 45.0))


func _throne(king: int) -> void:
	var root: Node3D = Node3D.new()
	add_child(root)
	root.position = place_of(king)
	# its front looks to the heart
	root.basis = Basis.looking_at(_way(king))
	var body: Node3D = Node3D.new()
	root.add_child(body)
	var seat: Vector3 = ([_first, _bishop, _jester, _duelist, _swamp, _war, _last][king] as Callable).call(body)
	if king != 0 and king != 6:
		for step: int in 2:
			var disc: CylinderMesh = CylinderMesh.new()
			disc.top_radius = 3.0 - step * 0.45
			disc.bottom_radius = disc.top_radius + 0.06
			disc.height = 0.22 * (step + 1)
			disc.radial_segments = 40
			_mesh(root, disc, Transform3D(Basis.IDENTITY, Vector3.UP * disc.height * 0.5), _shader("crown_floor", {&"heart": Vector2(PLACE.x, PLACE.z), &"lit": PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])}))
	match states[king]:
		S.UNKNOWN:
			_hide(root, body, seat)
		S.HEARD:
			if GHOSTS[king] == "":
				_hide(root, body, seat)
			else:
				_haunt(root, king)
		S.OPEN:
			_open(root)
		S.FALLEN:
			_lay_crown(root, king, seat)


# --- the seven seats: each one gives the place of the crown on it ---

func _first(body: Node3D) -> Vector3:
	_model(body, "throne.res", Vector3.ZERO, 0.86)
	return Vector3(0.0, 2.75, 0.0)


func _bishop(body: Node3D) -> Vector3:
	var arch: Node3D = _model(body, "arch.res", Vector3(0.0, 0.40, -0.9), 0.80)
	(arch as MeshInstance3D).material_overlay = _shader("wax_coat", {&"top": 6.0})
	var stone: StandardMaterial3D = _paint(Color(0.16, 0.15, 0.15), 0.0, 0.85)
	var coat: ShaderMaterial = _shader("wax_coat", {&"top": 2.2})
	for box: Array in [[Vector3(1.7, 0.95, 1.3), Vector3(0.0, 0.9, 0.2)], [Vector3(0.35, 1.55, 1.3), Vector3(-1.0, 1.2, 0.2)], [Vector3(0.35, 1.55, 1.3), Vector3(1.0, 1.2, 0.2)]]:
		_box(body, box[0], box[1], stone).material_overlay = coat
	for candle: Array in [[-1.9, 0.9, 1.5], [1.9, 0.7, 1.7], [-2.25, -0.3, 2.0], [2.2, -0.4, 1.9], [-1.0, 0.45, 0.8], [1.0, 0.35, 0.7]]:
		_model(body, "candles.glb", Vector3(candle[0], 0.42 if absf(candle[0]) > 1.5 else 1.95, candle[1]), candle[2], Vector3(0.0, candle[0] * 70.0, 0.0))
		if absf(candle[0]) > 1.5 and candle[1] > 0.0:
			_lamp(Vector3(candle[0], 1.9, candle[1] + 0.2), Color(1.0, 0.62, 0.28), 1.3, 5.0, body)
	return Vector3(0.0, 1.62, 0.25)


func _jester(body: Node3D) -> Vector3:
	_model(body, "circus/throne.glb", Vector3(0.0, 0.44 + 2.6, 0.0), 5.2)
	_model(body, "circus/horse.glb", Vector3(-2.35, 0.44 + 0.75, 0.7), 2.0, Vector3(0.0, 25.0, 0.0))
	_model(body, "circus/box.glb", Vector3(2.1, 0.44 + 0.5, 0.9), 1.0, Vector3(0.0, -25.0, 0.0))
	return Vector3(0.0, 2.0, 0.4)


func _duelist(body: Node3D) -> Vector3:
	var silver: StandardMaterial3D = _paint(Color(0.50, 0.53, 0.62), 0.9, 0.5)
	for i: int in 5:
		var lean: float = (i - 2) * 17.0
		var tall: float = 5.4 - absf(i - 2) * 0.75
		var mirror: Node3D = _model(body, "bosses/place/mirror.glb", Vector3((i - 2) * 0.62, 0.45, -0.75 - 0.10 * (i % 2)), tall, Vector3(-4.0, 0.0, -lean))
		for piece: MeshInstance3D in _meshes(mirror):
			var made: BaseMaterial3D = piece.mesh.surface_get_material(0)
			piece.material_override = _shader("res://scenes/areas/bosses/mirror_glass.gdshader", {&"color_map": made.albedo_texture, &"normal_map": made.normal_texture, &"orm_map": made.roughness_texture})
	_box(body, Vector3(1.6, 0.16, 1.2), Vector3(0.0, 1.30, 0.15), silver)
	_edged(body, Vector3(1.3, 0.85, 0.95), Vector3(0.0, 0.85, 0.05), _paint(Color(0.05, 0.05, 0.08), 0.5, 0.6), silver)
	for side: float in [-1.0, 1.0]:
		_model(body, "bosses/rapier.glb", Vector3(side * 1.05, 2.2, 0.55), 1.5, Vector3(90.0, 0.0, 0.0))
	return Vector3(0.0, 1.55, 0.2)


func _swamp(body: Node3D) -> Vector3:
	_model(body, "tree_stump_02.res", Vector3(0.0, 0.3, -0.1), 2.6)
	for i: int in 9:
		var lean: float = (i - 4) * 15.0
		_model(body, "dead_tree_trunk_02.res" if i % 2 == 0 else "dead_tree_trunk.res", Vector3((i - 4) * 0.34, 2.7 - absf(i - 4) * 0.22, -0.75 - 0.1 * (i % 3)), 1.15, Vector3(0.0, 20.0 * i, 90.0 - lean))
	for side: float in [-1.0, 1.0]:
		_model(body, "dead_tree_trunk_02.res", Vector3(side * 1.15, 1.75, 0.35), 0.50, Vector3(0.0, 90.0, side * 12.0))
		_model(body, "rock_moss_set_01_%s.res" % ("b" if side > 0.0 else "d"), Vector3(side * 1.75, 0.40, 0.9), 0.42)
	return Vector3(0.0, 1.85, 0.2)


func _war(body: Node3D) -> Vector3:
	var iron: StandardMaterial3D = _paint(Color(0.12, 0.115, 0.12), 0.85, 0.7)
	for i: int in 11:
		var lean: float = (i - 5) * 12.0
		var blade: Node3D = _model(body, "res://assets/gear/ruin.glb", Vector3.ZERO, 2.0)
		# the blades go along -Z: they stand on their points, with the hilts up in a fan
		blade.transform = Transform3D(Basis(Vector3.BACK, -deg_to_rad(lean)) * Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3.ONE * 1.75), Vector3((i - 5) * 0.10, 0.9, -0.6 - 0.14 * (i % 2)) + Vector3(sin(deg_to_rad(lean)), cos(deg_to_rad(lean)), 0.0) * (3.3 - absf(i - 5) * 0.13))
	_edged(body, Vector3(1.7, 1.0, 1.3), Vector3(0.0, 0.9, 0.2), iron, _paint(Color(0.45, 0.10, 0.07), 0.8, 0.55))
	for side: float in [-1.0, 1.0]:
		_model(body, "kite_shield.res", Vector3(side * 1.05, 0.5, 0.75), 1.25, Vector3(-8.0, side * 24.0, 0.0))
		_model(body, "kite_shield.res", Vector3(side * 1.75, 0.45, 0.2), 1.05, Vector3(-12.0, side * 50.0, side * 8.0))
	return Vector3(0.0, 1.75, 0.3)


func _last(body: Node3D) -> Vector3:
	_model(body, "throne.res", Vector3.ZERO, 1.25)
	return Vector3(0.0, 3.95, 0.0)


# --- the four states ---

func _meshes(root: Node) -> Array[MeshInstance3D]:
	var all: Array[MeshInstance3D] = []
	all.assign(root.find_children("*", "MeshInstance3D", true, false))
	return all


func _hide(root: Node3D, body: Node3D, seat: Vector3) -> void:
	var cloak: ShaderMaterial = _shader("shadow_cloak")
	for piece: MeshInstance3D in _meshes(body):
		piece.material_override = cloak
		piece.material_overlay = null
	for lamp: Node in body.find_children("*", "Light3D", true, false):
		lamp.queue_free()
	var smoke: CPUParticles3D = Vfx.shadow_smoke(70, 4.5, 2.2)
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	smoke.emission_box_extents = Vector3(2.2, 1.3, 1.0)
	smoke.position = Vector3(0.0, 1.0, 0.5)
	smoke.preprocess = 4.5
	root.add_child(smoke)


func _haunt(root: Node3D, king: int) -> void:
	var ghost: Node3D = _model(root, GHOSTS[king] + ".glb", Vector3(0.0, 0.44, 1.05), 1.18, Vector3(0.0, 180.0, 0.0))
	var spirit: ShaderMaterial = _shader("res://scenes/areas/shaders/spirit.gdshader", {&"tint": Color(0.45, 0.62, 1.0), &"strength": 0.62})
	for piece: MeshInstance3D in _meshes(ghost):
		piece.material_override = spirit
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var moves: AnimationPlayer = ghost.find_child("AnimationPlayer", true, false)
	if moves != null:
		for clip: String in moves.get_animation_list():
			if clip.begins_with("idle"):
				moves.play(clip)
				break
	_lamp(Vector3(0.0, 2.2, 1.6), COLD, 2.4, 6.0, root)


func _open(root: Node3D) -> void:
	var beam: SpotLight3D = SpotLight3D.new()
	beam.position = Vector3(0.0, 12.5, 3.2)
	beam.basis = Basis.looking_at(Vector3(0.0, 2.0, 0.2) - beam.position)
	beam.light_color = Color(1.0, 0.84, 0.58)
	beam.light_energy = 16.0
	beam.light_volumetric_fog_energy = 5.0
	beam.spot_range = 20.0
	beam.spot_angle = 17.0
	beam.shadow_enabled = true
	root.add_child(beam)
	for side: float in [-1.0, 1.0]:
		for half: String in ["brazier.res", "brazier1.res"]:
			_model(root, half, Vector3(side * 3.1, 0.0, 2.3), 0.95)
		var fire: CPUParticles3D = Vfx.flames(40, 0.9, 0.42, 1.6)
		fire.position = Vector3(side * 3.1, 1.35, 2.3)
		fire.preprocess = 1.0
		fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		fire.emission_sphere_radius = 0.22
		root.add_child(fire)
		_lamp(Vector3(side * 3.1, 2.0, 2.4), Color(1.0, 0.55, 0.20), 2.6, 7.0, root)


func _lay_crown(root: Node3D, king: int, seat: Vector3) -> void:
	var crown: Node3D
	if king == 2:
		crown = _model(root, "res://assets/gear/jester_mask.glb", seat + Vector3.UP * 0.25, 4.0, Vector3(-12.0, 180.0, 0.0))
	else:
		crown = _model(root, "map/court_crown.glb", seat + Vector3.UP * 0.10, 0.068 if king != 6 else 0.10, Vector3(-9.0, 20.0, 5.0))
		var coat: StandardMaterial3D = StandardMaterial3D.new()
		coat.albedo_color = [Color(0.95, 0.66, 0.26), Color(0.88, 0.76, 0.55), Color.WHITE, Color(0.72, 0.78, 0.95), Color(0.42, 0.50, 0.26), Color(0.55, 0.16, 0.12), Color(1.0, 0.72, 0.30)][king]
		coat.metallic = 0.0 if king == 1 else 0.85
		coat.roughness = 0.38
		for piece: MeshInstance3D in _meshes(crown):
			piece.material_override = coat
	var lamp: SpotLight3D = SpotLight3D.new()
	lamp.position = seat + Vector3(0.0, 2.6, 1.8)
	lamp.basis = Basis.looking_at(seat - lamp.position)
	lamp.light_color = GOLD
	lamp.light_energy = 7.0
	lamp.spot_range = 6.0
	lamp.spot_angle = 24.0
	root.add_child(lamp)
	_lamp(seat + Vector3(0.0, 0.5, 0.6), GOLD, 1.0, 2.4, root)
	_motes(root, seat + Vector3.UP * 0.3, 26, 0.7, 2.6)


## Points of gold that go up and die.
func _motes(parent: Node3D, at: Vector3, amount: int, reach: float, seconds: float) -> void:
	var dot: GradientTexture2D = GradientTexture2D.new()
	dot.width = 32
	dot.height = 32
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	dot.gradient = Gradient.new()
	dot.gradient.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	var light: StandardMaterial3D = StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	light.albedo_color = Color(2.6, 1.4, 0.45)
	light.billboard_keep_scale = true
	light.albedo_texture = dot
	# a spark beside the lens would be a lamp
	light.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	light.distance_fade_min_distance = 2.5
	light.distance_fade_max_distance = 6.0
	var card: QuadMesh = QuadMesh.new()
	card.size = Vector2.ONE * 0.05
	card.material = light
	var cloud: CPUParticles3D = CPUParticles3D.new()
	cloud.mesh = card
	cloud.amount = amount
	cloud.lifetime = seconds
	cloud.preprocess = seconds
	cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	cloud.emission_sphere_radius = reach
	cloud.direction = Vector3.UP
	cloud.spread = 30.0
	cloud.gravity = Vector3.UP * 0.1
	cloud.initial_velocity_min = 0.1
	cloud.initial_velocity_max = 0.4
	cloud.scale_amount_min = 0.4
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.position = at
	parent.add_child(cloud)
