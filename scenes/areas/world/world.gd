class_name OpenWorld
extends Field
## The first stretch of the open world: the field of the title with 512 m of wood, water and rock to its south.
## The far shape of everything is always there. The real ground, its collision, the trees and the paths of the enemies come in pieces around the hero.
## Built by tools/build_world.gd. Opens with "-- --mundo"; the rest of the game does not know it.

const WORLD: String = "res://assets/map/world/"
const LAND: Rect2 = Rect2(-512.0, -512.0, 1024.0, 1536.0)
const STRIP: Rect2 = Rect2(-256.0, 512.0, 512.0, 512.0)
const PIECE: float = 128.0
const PIECES: int = 4
## A piece comes when the hero is this near to it, and goes only a good deal later, so that nobody makes it come and go at its edge.
const COMES: float = 150.0
const GOES: float = 215.0
const EDGE: float = 6.0
## A piece has hundreds of parts. So many of them enter in each picture: all at once, the picture stops.
const PARTS: int = 8
## And no more than this long: a busy computer takes fewer in each picture.
const ENTER_USEC: int = 1500
## No grass where the ground is steeper than this: there it is rock.
const BARE: float = 0.70
const START: Vector2 = Vector2(4.0, 497.0)
## Where the air of the wood begins, and where it is whole.
const DEEP_FROM: float = 545.0
const DEEP_TO: float = 690.0
## How near to a place with a curse the picture changes, in meters.
const CURSE_NEAR: float = 9.0
const CURSE_FAR: float = 26.0

## The light that the shade keeps: grey with a little of the earth in it. The sky alone made every shadow blue.
const SHADE: Color = Color(0.50, 0.49, 0.46)
## Of the whole light that has no direction, how much still comes from the sky.
const SKY_SHARE: float = 0.35
## Steps to each side of the table that corrects the colours.
const TONES: int = 17
## The strength of the sun in the open and in the wood.
const SUN_OPEN: float = 3.35
const SUN_DEEP: float = 3.15

static var _tones: ImageTexture3D

var pieces: Dictionary[Vector2i, Node3D] = {}
var _coming: Dictionary[Vector2i, bool] = {}
## The parts still to enter of the piece that is entering now.
var _entering: Vector2i
var _parts: Array[Node] = []
var _far: Node3D
var _told: Dictionary[Material, bool] = {}
var _open_air: Environment
var _sun_open: Color
var _halo: Vector3 = Vector3.INF
var _deep: float = -1.0
var weather: Weather = Weather.new()
## The mountains at the end of the sight.
var _ranges: ShaderMaterial = load(WORLD + "world_range.tres")
var fracture: CrownFracture = CrownFracture.new()
## What moves around the hero: the path in the grass, his prints, leaves, crows.
var life: WorldLife = WorldLife.new()


static func is_wanted() -> bool:
	return OS.has_feature("mages_test") or OS.get_cmdline_user_args().has("--mundo")


func _init() -> void:
	maps = WORLD
	land = LAND
	fine_until = [7.0, 30.0, INF, 11.0, 9.0]


func _ready() -> void:
	super()
	_far = (load(WORLD + "far.scn") as PackedScene).instantiate()
	add_child(_far)
	# these hills leave the place of the stretch open
	$FarHills.queue_free()
	for bed: Bed in _beds:
		for many: MultiMesh in [bed.many, bed.light]:
			if many != null:
				var blades: ShaderMaterial = many.mesh.surface_get_material(0)
				blades.set_shader_parameter(&"steepest", BARE)
				blades.set_shader_parameter(&"wild", 1.0)
				blades.set_shader_parameter(&"life_map", load(WORLD + "life.res"))
	_sun_open = ($Sun as DirectionalLight3D).light_color


func settle() -> void:
	super()
	_open_air = _air
	_air = _open_air.duplicate()
	# the weather paints the sky of this world alone
	_air.sky = _open_air.sky.duplicate()
	_air.sky.sky_material = _open_air.sky.sky_material.duplicate()
	_grade()
	add_child(weather)
	weather.begin(self, _air.sky.sky_material as ShaderMaterial)
	add_child(fracture)
	fracture.begin(_air.sky.sky_material as ShaderMaterial, self)
	add_child(life)
	life.begin(self)
	_tell(_far)
	Settings.graphics_changed.connect(_lighten)
	_lighten()


## The look of the open world, over the air that the field lends. Chosen among the ways in tools/world_baseline.gd (mode "light").
func _grade() -> void:
	# keeps the colours of what is very bright, and does not crush what is in the shade
	_air.tonemap_mode = Environment.TONE_MAPPER_AGX
	_air.tonemap_exposure = 1.14
	_air.adjustment_contrast = 1.14
	if _tones == null:
		_tones = _make_tones()
	_air.adjustment_color_correction = _tones
	_air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_air.ambient_light_color = SHADE
	_air.ambient_light_sky_contribution = SKY_SHARE
	# dark where things touch, even in the sun
	_air.ssao_radius = 1.1
	_air.ssao_intensity = 2.0
	_air.ssao_light_affect = 0.14
	_air.ssao_detail = 0.7
	# what the lit ground gives back to what stands beside it
	_air.ssil_radius = 6.0
	_air.ssil_intensity = 1.0
	_air.ssr_max_steps = 32
	_air.glow_intensity = 0.28
	Grade.mark(_air, &"day", 1.14)


## Strong colours come nearer to their grey, yellow and blue more than the others; the lights stay a little warm and the darks neutral.
static func _make_tones() -> ImageTexture3D:
	var pages: Array[Image] = []
	for b: int in TONES:
		var page: Image = Image.create(TONES, TONES, false, Image.FORMAT_RGB8)
		for g: int in TONES:
			for r: int in TONES:
				var color: Color = Color(r, g, b) / float(TONES - 1)
				color.a = 1.0
				var light: float = color.r * 0.30 + color.g * 0.59 + color.b * 0.11
				var most: float = maxf(color.r, maxf(color.g, color.b))
				var strong: float = (most - minf(color.r, minf(color.g, color.b))) / maxf(most, 0.001)
				var yellow: float = clampf((minf(color.r, color.g) - color.b) / maxf(most, 0.001), 0.0, 1.0)
				var blue: float = clampf((color.b - color.r) / maxf(most, 0.001), 0.0, 1.0)
				var grey: float = smoothstep(0.35, 1.0, strong) * (0.06 + 0.22 * yellow) + blue * 0.30
				color = color.lerp(Color(light, light, light), grey)
				var warm: float = smoothstep(0.35, 0.9, light) * 0.018
				page.set_pixel(r, g, Color(color.r + warm, color.g + warm * 0.3, color.b - warm).clamp())
		pages.append(page)
	var table: ImageTexture3D = ImageTexture3D.new()
	table.create(Image.FORMAT_RGB8, TONES, TONES, TONES, false, pages)
	return table


## Weaker cards draw the shadows of the sun less far, and no shafts of light. The light that the ground gives back begins at the third level,
## and what the puddles reflect of the wood at the fourth.
func _lighten() -> void:
	var level: int = Settings.graphics_quality
	($Sun as DirectionalLight3D).directional_shadow_max_distance = ([70.0, 115.0, 170.0, 170.0] as Array[float])[level]
	_air.volumetric_fog_enabled = level > 0 and Settings.mist > 0.0
	_air.ssil_enabled = level > 1
	_air.ssr_enabled = level > 2
	# the air is painted again with the new choice
	weather._told.x = -1.0


func wake(hero: Node3D) -> void:
	super(hero)
	life.follow(hero)


func sleep() -> void:
	life.follow(null)
	for kind: StringName in [&"storm", &"cursed", &"night"] as Array[StringName]:
		Grade.lean(kind, 0.0)
	super()


## Everything around a place at once, for who arrives there behind the curtain.
func prepare(at: Vector2) -> void:
	_enter_parts(_parts.size(), false)
	for key: Vector2i in _wanted(at, COMES):
		if not pieces.has(key):
			_place_piece(key, load(_file(key)))


## What is needed to arrive at the start.
static func first_files() -> Array[String]:
	var files: Array[String] = [WORLD + "far.scn", "res://scenes/areas/world/world.tscn"]
	for key: Vector2i in _wanted(START, COMES):
		files.append(_file(key))
	return files


func _process(delta: float) -> void:
	super(delta)
	if _hero == null:
		return
	var here: Vector3 = to_local(_hero.global_position)
	var at: Vector2 = Vector2(here.x, here.z)
	_bring(at)
	_breathe(at, delta)


static func _file(key: Vector2i) -> String:
	return WORLD + "piece_%d_%d.scn" % [key.x, key.y]


static func rect_of(key: Vector2i) -> Rect2:
	return Rect2(STRIP.position + Vector2(key) * PIECE, Vector2.ONE * PIECE)


static func _away(key: Vector2i, at: Vector2) -> float:
	var rect: Rect2 = rect_of(key)
	return at.distance_to(at.clamp(rect.position, rect.end))


static func _wanted(at: Vector2, reach: float) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for z: int in PIECES:
		for x: int in PIECES:
			if _away(Vector2i(x, z), at) < reach:
				found.append(Vector2i(x, z))
	return found


## The files are read in another thread. At most one piece takes its place in each picture.
func _bring(at: Vector2) -> void:
	if not _parts.is_empty():
		_enter_parts(PARTS)
		return
	for key: Vector2i in _wanted(at, COMES):
		if not pieces.has(key) and not _coming.has(key):
			_coming[key] = true
			ResourceLoader.load_threaded_request(_file(key))
	for key: Vector2i in _coming.keys():
		var state: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(_file(key))
		if state == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_coming.erase(key)
		var scene: PackedScene = ResourceLoader.load_threaded_get(_file(key))
		if scene != null and _away(key, at) < GOES and not pieces.has(key):
			_begin_piece(key, scene)
			return
	for key: Vector2i in pieces.keys():
		if _away(key, at) > GOES:
			pieces[key].queue_free()
			pieces.erase(key)
			_far.get_node("Ground_%d_%d" % [key.x, key.y]).show()
			return


## The piece itself enters empty. What the hero steps on goes first, alone, and the ground that is seen goes last, with the far one leaving.
func _begin_piece(key: Vector2i, scene: PackedScene) -> void:
	var piece: Node3D = _made(scene)
	_open_fort(key, piece)
	_tell(piece)
	_parts = piece.get_children()
	for part: Node in _parts:
		part.owner = null
		piece.remove_child(part)
	# taken from the end
	_parts.sort_custom(func(a: Node, b: Node) -> bool: return _order(a) < _order(b))
	add_child(piece)
	pieces[key] = piece
	_entering = key


## Nothing in a piece moves. With the smoothing of movement on, each group of plants that enters makes the processor wait for the card:
## a whole picture lost, dozens of times on the way.
static func _made(scene: PackedScene) -> Node3D:
	var piece: Node3D = scene.instantiate()
	piece.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return piece


static func _order(part: Node) -> int:
	return [&"Ground", &"", &"Paths", &"Solid"].find(part.name) if part.name in [&"Ground", &"Paths", &"Solid"] else 1


func _enter_parts(count: int, slowly: bool = true) -> void:
	if _parts.is_empty():
		return
	var from: int = Time.get_ticks_usec()
	for i: int in count:
		if slowly and Time.get_ticks_usec() - from > ENTER_USEC:
			return
		var part: Node = _parts.pop_back()
		pieces[_entering].add_child(part)
		if _parts.is_empty():
			_far.get_node("Ground_%d_%d" % [_entering.x, _entering.y]).hide()
			return
		if slowly and _order(part) > 1:
			return


func _exit_tree() -> void:
	for part: Node in _parts:
		part.free()
	_parts.clear()


func _place_piece(key: Vector2i, scene: PackedScene) -> void:
	var piece: Node3D = _made(scene)
	_open_fort(key, piece)
	_tell(piece)
	add_child(piece)
	pieces[key] = piece
	_far.get_node("Ground_%d_%d" % [key.x, key.y]).hide()


## The enemies walk around the walls of the fort, and through its gate.
func _open_fort(key: Vector2i, piece: Node3D) -> void:
	if key == FortPlan.PIECE:
		(piece.get_node(^"Paths") as NavigationRegion3D).navigation_mesh = load(FortPlan.FILES + "paths.res")


## The materials draw by the place in the field, so each one has to know where the field is.
func _tell(from: Node) -> void:
	for node: Node in from.find_children("*", "GeometryInstance3D", true, false):
		var found: Array[Material] = []
		if node is MeshInstance3D:
			for i: int in (node as MeshInstance3D).mesh.get_surface_count():
				found.append((node as MeshInstance3D).get_active_material(i))
		elif node is MultiMeshInstance3D:
			var mesh: Mesh = (node as MultiMeshInstance3D).multimesh.mesh
			for i: int in mesh.get_surface_count():
				found.append(mesh.surface_get_material(i))
		for material: Material in found:
			if material is ShaderMaterial and not _told.has(material):
				_told[material] = true
				(material as ShaderMaterial).set_shader_parameter(&"field_at", AWAY)


## From the open field to the wood the light goes down, the blue leaves and the mist comes near.
func _breathe(at: Vector2, delta: float) -> void:
	var wants: float = smoothstep(DEEP_FROM, DEEP_TO, at.y)
	var now: float = wants if _deep < 0.0 else move_toward(_deep, wants, delta * 0.5)
	var is_changing: bool = weather.go_on(delta)
	_lean(at)
	if is_equal_approx(now, _deep) and not is_changing and not fracture.moves_light():
		return
	_deep = now
	_air.fog_density = lerpf(_open_air.fog_density, 0.0052, _deep)
	_air.fog_light_color = _open_air.fog_light_color.lerp(Color(0.30, 0.37, 0.40), _deep)
	_air.fog_sun_scatter = lerpf(_open_air.fog_sun_scatter, 0.06, _deep)
	_air.fog_sky_affect = lerpf(0.0, 0.55, _deep)
	_air.volumetric_fog_density = lerpf(0.0022, 0.0029, _deep)
	# the light in the mist spreads around the sun, over the sky too: a mountain before it does not shine more than what is behind
	_air.volumetric_fog_anisotropy = lerpf(_open_air.volumetric_fog_anisotropy, 0.62, _deep)
	_air.volumetric_fog_sky_affect = lerpf(_open_air.volumetric_fog_sky_affect, 0.3, _deep)
	_air.ambient_light_energy = lerpf(1.7, 2.5, _deep)
	_air.background_energy_multiplier = lerpf(1.0, 0.62, _deep)
	_air.adjustment_saturation = lerpf(1.02, 0.98, _deep)
	var sun: DirectionalLight3D = $Sun
	sun.light_energy = lerpf(SUN_OPEN, SUN_DEEP, _deep)
	sun.light_color = _sun_open.lerp(Color(1.0, 0.85, 0.68), _deep)
	weather.tint(_air, sun)
	fracture.tint(_air, sun)
	_haze()


## The finish of the picture follows the storm, the sky that ends and the places with a curse.
func _lean(at: Vector2) -> void:
	Grade.lean(&"storm", (weather.now.z + weather.now.w) * 0.5)
	var ill: float = minf(fracture.ill() * 1.2, 1.0)
	for place: Node in get_tree().get_nodes_in_group(&"cursed"):
		var far: float = at.distance_to((place as SecretSite).at)
		ill = maxf(ill, 1.0 - smoothstep(CURSE_NEAR, CURSE_FAR, far))
	Grade.lean(&"cursed", ill)


## The far mountains take their haze from the air of the moment. The fog of the scene would hide them all alike; in mist and in rain they do go.
func _haze() -> void:
	var fog: Color = (_air.fog_light_color.srgb_to_linear() * _air.fog_light_energy).lerp(Color(0.27, 0.34, 0.43) * _air.background_energy_multiplier, 0.55 * (1.0 - weather.now.x))
	var closed: float = maxf(_air.fog_density - 0.0052, 0.0)
	_ranges.set_shader_parameter(&"haze", Vector3(fog.r, fog.g, fog.b))
	weather.veil(Vector3(fog.r, fog.g, fog.b), fracture.is_on and maxi(fracture.stage, fracture.drawn) > 0)
	var sun: DirectionalLight3D = $Sun
	var warm: Color = sun.light_color.srgb_to_linear() * sun.light_energy * 0.27
	_ranges.set_shader_parameter(&"to_sun", sun.global_basis.z)
	_ranges.set_shader_parameter(&"glow", Vector3(warm.r, warm.g, warm.b))
	# each change paints the light of the sky again: only when it is seen
	var halo: Vector3 = Vector3(warm.r, warm.g, warm.b) * lerpf(0.35, 3.0, _deep) * (1.0 - weather.now.x)
	if _halo.distance_to(halo) > 0.04 or (halo == Vector3.ZERO and _halo != halo):
		_halo = halo
		var sky: ShaderMaterial = _air.sky.sky_material
		sky.set_shader_parameter(&"to_sun", sun.global_basis.z)
		sky.set_shader_parameter(&"sun_glow", halo)
	_ranges.set_shader_parameter(&"bank", weather.bank * Settings.mist)
	_ranges.set_shader_parameter(&"thick", 0.00033 + closed * 0.35)
	_ranges.set_shader_parameter(&"least", clampf(lerpf(0.30, 0.52, _deep) + closed * 30.0, 0.0, 0.80))


## Nobody leaves the land: at the field its own edges, in the stretch the walls of the valley.
static func keep_in(at: Vector2, before: Vector2) -> Vector2:
	var field: Rect2 = Rect2(-512.0, -512.0, 1024.0, 1024.0).grow(-EDGE)
	field.size.y += EDGE
	var strip: Rect2 = Rect2(STRIP.position.x + EDGE, STRIP.position.y - EDGE, STRIP.size.x - EDGE * 2.0, STRIP.size.y)
	if field.has_point(at) or strip.has_point(at):
		return at
	var home: Rect2 = field if before.y < STRIP.position.y else strip
	return at.clamp(home.position, home.end)
