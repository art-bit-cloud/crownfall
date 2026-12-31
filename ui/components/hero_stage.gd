class_name HeroStage
extends SubViewportContainer
## The hero of now on a stage of its own, with armor, weapon and wings. He turns with the mouse or the right stick, and comes nearer.

const FAR: float = 6.3
const NEAR: float = 2.2
const DRAG: float = 0.0085
const STICK: float = 2.8
const SLOW_DOWN: float = 4.0
const FRONT: float = PI + 0.3

var _hero: HeroClass
var _visual: CharacterVisual
var _room: SubViewport = SubViewport.new()
var _eye: Camera3D = Camera3D.new()
var _yaw: float = FRONT
var _spin: float = 0.0
var _wanted: float = 0.0
var _near: float = 0.0
var _is_held: bool = false


func _init() -> void:
	stretch = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	_room.own_world_3d = true
	# He turns with each picture, not with each step of the physics.
	_room.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_room.handle_input_locally = false
	_room.msaa_3d = get_tree().root.msaa_3d
	_room.scaling_3d_scale = get_tree().root.scaling_3d_scale
	add_child(_room)
	_build()
	visibility_changed.connect(_rest)
	_rest()


## Dresses him as he is now, or as this sheet says.
func show_hero(sheet: HeroSheet = Session.sheet()) -> void:
	if _visual == null:
		_visual = CharacterVisual.new()
		_visual.name = "Visual"
		var body: Node = Session.hero.model.instantiate()
		body.name = "Model"
		_visual.add_child(body)
		_room.add_child(_visual)
		_hero = Session.hero
		_visual.bridge_poses(true)
		_stand()
	elif _hero != Session.hero:
		_hero = Session.hero
		_visual.embody(_hero.model)
		_visual.bridge_poses(true)
		_stand()
	_visual.show_sheet(sheet, _hero)
	_visual.rotation.y = _yaw


## With the blade on the shoulder, for who has it: on guard it would hide the face.
func _stand() -> void:
	_visual.play(&"shoulder" if _visual.has_clip(&"shoulder") else &"idle")


func face_front() -> void:
	_yaw = FRONT
	_spin = 0.0
	_wanted = 0.0
	_near = 0.0


## From 0, seen whole, to 1.
func nearness() -> float:
	return _near


func turn(radians: float) -> void:
	_yaw = wrapf(_yaw + radians, -PI, PI)


func approach(share: float) -> void:
	_wanted = clampf(_wanted + share, 0.0, 1.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button: InputEventMouseButton = event
		if button.button_index == MOUSE_BUTTON_LEFT:
			_is_held = button.pressed
			accept_event()
		elif button.pressed and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			approach(0.16 if button.button_index == MOUSE_BUTTON_WHEEL_UP else -0.16)
			accept_event()
	elif event is InputEventMouseMotion and _is_held:
		var way: float = (event as InputEventMouseMotion).relative.x * DRAG
		turn(way)
		_spin = lerpf(_spin, way / maxf(get_process_delta_time(), 0.001), 0.4)
		accept_event()


func _process(delta: float) -> void:
	if _visual == null:
		return
	if _is_held:
		# Held still, he does not go on turning when the hand leaves.
		_spin = move_toward(_spin, 0.0, delta * 12.0)
	else:
		turn(_spin * delta)
		_spin *= exp(-SLOW_DOWN * delta)
	turn(Input.get_axis(&"look_left", &"look_right") * STICK * delta)
	approach(Input.get_axis(&"look_down", &"look_up") * 1.4 * delta)
	_near = lerpf(_near, _wanted, 1.0 - exp(-9.0 * delta))
	_visual.rotation.y = _yaw
	_eye.position = Vector3(0.0, lerpf(1.02, 1.5, _near), lerpf(FAR, NEAR, _near))


## Out of sight, nobody breathes and nothing is drawn.
func _rest() -> void:
	_is_held = false
	process_mode = Node.PROCESS_MODE_INHERIT if is_visible_in_tree() else Node.PROCESS_MODE_DISABLED


func _build() -> void:
	var air: Environment = Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0.008, 0.01, 0.016)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.42, 0.5, 0.68)
	air.ambient_light_energy = 0.55
	air.tonemap_mode = Environment.TONE_MAPPER_ACES
	air.tonemap_exposure = 1.15
	air.glow_enabled = true
	air.glow_intensity = 0.45
	air.glow_hdr_threshold = 1.3
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = air
	_room.add_child(world)
	_eye.fov = 29.0
	_room.add_child(_eye)
	_lamp(Vector3(-2.2, 3.4, 3.4), Color(1.0, 0.88, 0.72), 5.5, true)
	_lamp(Vector3(2.8, 1.6, 3.0), Color(0.62, 0.74, 1.0), 1.6, false)
	_lamp(Vector3(-2.4, 2.8, -2.6), Color(0.45, 0.66, 1.0), 7.0, false)
	_lamp(Vector3(2.6, 2.6, -2.4), Color(0.5, 0.68, 1.0), 6.0, false)
	_plate(Vector2(9.0, 7.0), Vector3(0.0, 1.35, -3.6), Vector3.ZERO, Color(0.045, 0.085, 0.16))
	_plate(Vector2(4.6, 4.6), Vector3.ZERO, Vector3(-PI / 2.0, 0.0, 0.0), Color(0.16, 0.165, 0.18), true)


func _lamp(place: Vector3, color: Color, energy: float, has_shadow: bool) -> void:
	var lamp: SpotLight3D = SpotLight3D.new()
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.spot_range = 9.0
	lamp.spot_angle = 38.0
	lamp.shadow_enabled = has_shadow
	_room.add_child(lamp)
	lamp.look_at_from_position(place, Vector3(0.0, 1.1, 0.0))


## A light, or a floor that takes light, that fades to nothing at the edges.
func _plate(plate_size: Vector2, place: Vector3, turned: Vector3, color: Color, is_floor: bool = false) -> void:
	var fade: Gradient = Gradient.new()
	fade.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	fade.colors = PackedColorArray([color, Color(color, 0.0)])
	var glow: GradientTexture2D = GradientTexture2D.new()
	glow.gradient = fade
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.width = 256
	glow.height = 256
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL if is_floor else BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.roughness = 0.9
	paint.metallic_specular = 0.2
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_texture = glow
	var quad: QuadMesh = QuadMesh.new()
	quad.size = plate_size
	var plate: MeshInstance3D = MeshInstance3D.new()
	plate.mesh = quad
	plate.material_override = paint
	plate.position = place
	plate.rotation = turned
	_room.add_child(plate)
