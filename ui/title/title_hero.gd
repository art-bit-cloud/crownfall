class_name TitleHero
extends SubViewportContainer
## The hero of the title from the chest up, coming out of the dark, with what he wears now: fire on one side and cold light on the other.

## From the lens of the picture that was approved (docs/estudos/menu/cena.py): 84 mm, 3.3 m away and a little below the eyes.
const SIGHT: float = 13.75
const AWAY: float = 3.3
const BELOW_HEAD: float = 0.04
const CAMERA_DROP: float = 0.32
## He stands on the right of the picture: this much, in metres, of it.
const ASIDE: float = 0.30
const FIRE: Color = Color(1.0, 0.36, 0.10)
const COLD: Color = Color(0.48, 0.68, 1.0)
## The place of the head is followed slowly: he breathes, and the picture does not.
const FOLLOW: float = 2.2

var _room: SubViewport = SubViewport.new()
var _eye: Camera3D = Camera3D.new()
var _visual: CharacterVisual
var _hero: HeroClass
var _head: Vector3 = Vector3.INF


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_room.own_world_3d = true
	_room.transparent_bg = true
	_room.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_room.handle_input_locally = false
	_room.msaa_3d = Viewport.MSAA_4X
	add_child(_room)
	_build()


func show_hero() -> void:
	if _visual == null:
		_visual = CharacterVisual.new()
		_visual.name = "Visual"
		var body: Node = Session.hero.model.instantiate()
		body.name = "Model"
		_visual.add_child(body)
		_visual.rotation.y = PI
		_room.add_child(_visual)
	elif _hero != Session.hero:
		_visual.embody(Session.hero.model)
	_hero = Session.hero
	_visual.play(&"relax" if _visual.has_clip(&"relax") else &"idle")
	_visual.show_sheet(Session.sheet(), _hero)
	# The blade of the menu is the only one in the picture.
	for mesh: MeshInstance3D in _visual.weapon_meshes():
		mesh.hide()
	_head = Vector3.INF


func _process(delta: float) -> void:
	if _visual == null:
		return
	var head: Vector3 = _visual.bone_point(&"head")
	if _head == Vector3.INF:
		# the first pose is only known after a moment
		_head = head
	else:
		_head = _head.lerp(head, 1.0 - exp(-FOLLOW * delta))
	var aim: Vector3 = Vector3(_head.x, _head.y - BELOW_HEAD, 0.0)
	_eye.look_at_from_position(aim + Vector3(0.0, -CAMERA_DROP, AWAY), aim)


func _build() -> void:
	var air: Environment = Environment.new()
	air.background_mode = Environment.BG_CLEAR_COLOR
	air.sky = Sky.new()
	var paper: PanoramaSkyMaterial = PanoramaSkyMaterial.new()
	paper.panorama = _lights_around()
	air.sky.sky_material = paper
	air.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	air.ambient_light_energy = 0.22
	air.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	air.tonemap_mode = Environment.TONE_MAPPER_AGX
	air.ssao_enabled = true
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = air
	_room.add_child(world)
	_eye.fov = SIGHT
	_eye.h_offset = -ASIDE
	_room.add_child(_eye)
	_lamp(Vector3(-1.5, 2.3, -1.3), FIRE, 30.0, true)
	_lamp(Vector3(1.6, 2.0, -1.2), COLD, 17.0, true)
	_lamp(Vector3(-0.1, 3.0, -1.2), Color(1.0, 0.78, 0.55), 8.0, false)
	_lamp(Vector3(-0.3, 0.25, 1.5), FIRE, 1.1, false)
	_lamp(Vector3(1.3, 2.3, 2.2), Color(0.8, 0.88, 1.0), 0.5, false)


func _lamp(place: Vector3, color: Color, energy: float, has_shadow: bool) -> void:
	var lamp: SpotLight3D = SpotLight3D.new()
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.light_size = 0.3
	lamp.spot_range = 6.0
	lamp.spot_angle = 40.0
	lamp.shadow_enabled = has_shadow
	_room.add_child(lamp)
	lamp.look_at_from_position(place, Vector3(0.0, 1.45, 0.0))


## What the steel reflects: two tall lights behind him, and the night.
func _lights_around() -> ImageTexture:
	var image: Image = Image.create_empty(256, 128, false, Image.FORMAT_RGBF)
	var fire: Vector2 = _on_paper(Vector3(-1.5, 0.75, -1.1))
	var cold: Vector2 = _on_paper(Vector3(1.6, 0.6, -1.0))
	var low: Vector2 = _on_paper(Vector3(-0.3, -1.1, 1.4))
	for y: int in 128:
		for x: int in 256:
			var at: Vector2 = Vector2((x + 0.5) / 256.0, (y + 0.5) / 128.0)
			var color: Color = Color(0.010, 0.014, 0.020)
			color += FIRE * _patch(at, fire, Vector2(0.045, 0.20)) * 7.0
			color += COLD * _patch(at, cold, Vector2(0.045, 0.20)) * 5.0
			color += FIRE * _patch(at, low, Vector2(0.14, 0.05)) * 0.5
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)


static func _on_paper(way: Vector3) -> Vector2:
	way = way.normalized()
	return Vector2(atan2(way.x, -way.z) / TAU + 0.5, acos(way.y) / PI)


static func _patch(at: Vector2, middle: Vector2, half: Vector2) -> float:
	var off: Vector2 = Vector2(absf(wrapf(at.x - middle.x, -0.5, 0.5)), absf(at.y - middle.y)) / half
	return (1.0 - smoothstep(0.7, 1.15, off.x)) * (1.0 - smoothstep(0.7, 1.15, off.y))
