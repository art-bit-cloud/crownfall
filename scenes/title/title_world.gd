class_name TitleWorld
extends Node3D
## The scene of the title: a broken abbey on a mountain, the hero of the saved match by a fire, and the kingdom before him.
## The ruin, the fire and the hero are real; the valley and the fortress are pictures in layers, with mist between them (art/title).
## It reads how many kings fell and shows it. It changes nothing of the match.
## Places come from the picture that was approved: at() gives the point that is seen at x, y of a 16:9 screen.

const HALF: float = 0.36397
const EYE: Vector3 = Vector3(0.0, 3.2, 0.0)
## The horizon is a little over the middle.
const HORIZON: float = 0.45
## What the layers of art/title/far.py cover, in heights of the picture.
const TALL: float = 1.10
const WIDE: float = 2.62
const FILES: String = "res://assets/title/"
const MESHES: String = "res://assets/map/meshes/"
const THINGS: String = "res://assets/models/map/"
const STONES: String = "res://assets/textures/map/"
## Where he stands, and how much he turns to the fortress.
const HERO_AT: Vector3 = Vector3(1.66, 0.0, -12.75)
const HERO_TURN: float = -0.30
const FIRE_AT: Vector3 = Vector3(-2.75, 0.0, -12.5)
const FIRE: Color = Color(1.0, 0.58, 0.28)
const SKY: Color = Color(0.56, 0.72, 1.0)

## By the number of kings that fell, from 0 to 7. The last one is only the last number of each list: the end of the story is still open.
const FORT: Array[int] = [0, 0, 0, 1, 1, 2, 2, 2]
const GLOOM: Array[float] = [0.0, 0.05, 0.10, 0.26, 0.36, 0.62, 0.72, 0.45]
const CRACK: Array[float] = [0.30, 0.85, 0.95, 1.0, 1.05, 1.1, 1.2, 1.6]
const ASH: Array[float] = [0.0, 0.35, 0.45, 0.7, 0.8, 1.0, 1.0, 1.0]
const SMOKE: Array[float] = [0.0, 0.0, 0.0, 0.8, 1.0, 0.8, 0.8, 0.5]
const SHARDS: Array[int] = [0, 0, 0, 0, 0, 7, 12, 16]
const STORM: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 1.0, 0.0]

## Each picture of the valley a little darker than it was made, the near ones more.
const GAIN: Dictionary[StringName, Vector3] = {&"range": Vector3(0.52, 0.59, 0.70), &"fort": Vector3(0.74, 0.78, 0.86), &"bridge": Vector3(0.52, 0.58, 0.68), &"near": Vector3(0.50, 0.56, 0.66)}

## When the crows leave, and when the storm shows itself: for the sounds.
signal crows_flew
signal struck

## Light of the sky and of the fire for who has to read over the picture: 1 whole.
var calm: float = 1.0
var visual: CharacterVisual
var kings: int = -1

var _eye: Camera3D = Camera3D.new()
var _air: Environment = Environment.new()
var _noise: NoiseTexture2D = NoiseTexture2D.new()
var _sky: ShaderMaterial
var _layers: Dictionary[StringName, ShaderMaterial] = {}
var _fort: MeshInstance3D
var _smoke: Array[MeshInstance3D] = []
var _shards: Node3D = Node3D.new()
var _fire: OmniLight3D = OmniLight3D.new()
var _moon: DirectionalLight3D = DirectionalLight3D.new()
var _edge: DirectionalLight3D = DirectionalLight3D.new()
var _ash: GPUParticles3D
var _floaters: Array[GPUParticles3D] = []
var _leaves: Array[ShaderMaterial] = []
var _birds: MultiMeshInstance3D = MultiMeshInstance3D.new()
var _shaft: ShaderMaterial
var _hero: HeroClass
var _age: float = 0.0
var _flight: float = -6.0
var _flash: float = 0.0
var _next_flash: float = 9.0
## Where the lens is between the whole picture (0) and the hero (1), where the mouse pulls it, and that place now.
var _near: float = 0.0
var _goes_near: bool = false
var _closing: Tween
var _turning: Tween
var _pull: Vector2 = Vector2.ZERO
var _pulled: Vector2 = Vector2.ZERO


static func at(x: float, y: float, far: float) -> Vector3:
	return Vector3((x - 0.5) * 2.0 * HALF * 16.0 / 9.0 * far, EYE.y + (HORIZON - y) * 2.0 * HALF * far, -far)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_make_noise()
	_make_air()
	_make_far()
	_make_ruin()
	_make_things()
	_make_fire()
	_make_floating()
	_make_birds()
	_eye.near = 0.2
	_eye.far = 2600.0
	_eye.keep_aspect = Camera3D.KEEP_HEIGHT
	add_child(_eye)
	_place_eye(0.0)
	tune()


## What the options of quality change. It is called again when they do.
func tune() -> void:
	var level: int = Settings.graphics_quality
	_air.ssr_enabled = level >= 1
	_air.ssr_max_steps = [16, 32, 56, 96][level]
	_air.ssao_enabled = level >= 2
	_air.glow_enabled = level >= 1
	_fire.shadow_enabled = level >= 1
	_moon.shadow_enabled = level >= 1
	for floater: GPUParticles3D in _floaters:
		floater.amount_ratio = [0.35, 0.65, 1.0, 1.0][Settings.effects_quality]
	var still: float = 0.0 if Settings.reduced_motion else 1.0
	for leaf: ShaderMaterial in _leaves:
		leaf.set_shader_parameter(&"still", still)
	_sky.set_shader_parameter(&"pace", still)


## The hero with all that he wears, as the match left him. Another class may be tried, with the same things.
func show_hero(hero: HeroClass = Session.hero) -> void:
	if visual == null:
		visual = CharacterVisual.new()
		visual.name = "Visual"
		var body: Node = hero.model.instantiate()
		body.name = "Model"
		visual.add_child(body)
		visual.position = HERO_AT
		visual.rotation.y = HERO_TURN
		add_child(visual)
	elif _hero != hero:
		visual.embody(hero.model)
	_hero = hero
	visual.show_sheet(Session.sheet(), hero)
	TitlePose.take(visual, hero.id)


## Turns him: his face to the lens with 0, and a quarter more with each one. With -1 he looks to the fortress again.
func face(quarters: int) -> void:
	if visual == null:
		return
	var to: float = HERO_TURN if quarters < 0 else HERO_TURN + PI + 0.35 + quarters * PI * 0.5
	if _turning != null:
		_turning.kill()
	if Settings.reduced_motion or not is_inside_tree():
		visual.rotation.y = to
		return
	_turning = create_tween()
	_turning.tween_property(visual, ^"rotation:y", visual.rotation.y + angle_difference(visual.rotation.y, to), 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## The picture of this many kings: the fortress, the crack in the sky, the ash and the storm.
func set_kings(count: int) -> void:
	count = clampi(count, 0, Campaign.KINGS)
	if count == kings:
		return
	kings = count
	_paint_layer(_fort, &"fort", "fort_%d" % FORT[count])
	for layer: StringName in _layers:
		_layers[layer].set_shader_parameter(&"gloom", GLOOM[count])
	_sky.set_shader_parameter(&"fracture", load(CrownFracture.MASKS % count))
	_sky.set_shader_parameter(&"gloom", GLOOM[count])
	_sky.set_shader_parameter(&"power", CRACK[count])
	_shaft.set_shader_parameter(&"power", 0.20 * (1.0 - GLOOM[count]))
	_ash.emitting = ASH[count] > 0.0
	_ash.amount_ratio = maxf(ASH[count], 0.01)
	for card: MeshInstance3D in _smoke:
		card.visible = SMOKE[count] > 0.0
		(card.material_override as ShaderMaterial).set_shader_parameter(&"power", SMOKE[count] * 1.3)
	for i: int in _shards.get_child_count():
		(_shards.get_child(i) as Node3D).visible = i < SHARDS[count]


## Goes to the hero, or back to exactly where it was.
func come_near(on: bool, seconds: float = 1.5) -> void:
	if on == _goes_near:
		return
	_goes_near = on
	if _closing != null:
		_closing.kill()
	if Settings.reduced_motion or not is_inside_tree():
		_near = 1.0 if on else 0.0
		return
	_closing = create_tween()
	_closing.tween_property(self, ^"_near", 1.0 if on else 0.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## The mouse in the picture, from -1 to 1.
func pull(to: Vector2) -> void:
	_pull = to.limit_length(1.5)


func _process(delta: float) -> void:
	_age += delta
	_place_eye(delta)
	var beat: float = 1.0
	if not Settings.reduced_motion:
		beat = 1.0 + 0.09 * sin(_age * 8.3) + 0.07 * sin(_age * 13.7 + 1.3) + 0.08 * sin(_age * 2.9) + 0.05 * sin(_age * 0.71)
	_fire.light_energy = 2.7 * beat * lerpf(0.55, 1.0, calm)
	_fire.position = FIRE_AT + Vector3(0.05 * sin(_age * 6.1), 0.85 + 0.05 * sin(_age * 7.7), 0.25)
	_edge.light_energy = lerpf(0.30, 1.3, _near)
	_air.adjustment_brightness = lerpf(0.62, 1.0, calm)
	_shards.rotation.y = sin(_age * 0.021) * 0.02
	for i: int in _shards.get_child_count():
		var one: Node3D = _shards.get_child(i)
		one.position.y += sin(_age * 0.23 + i * 1.7) * delta * 1.2
		one.rotate_y(delta * 0.02 * (1.0 if i % 2 == 0 else -1.0))
	_fly(delta)
	_strike(delta)


func _place_eye(delta: float) -> void:
	var aspect: float = 16.0 / 9.0
	if is_inside_tree():
		var box: Vector2 = get_viewport().get_visible_rect().size
		aspect = box.x / maxf(box.y, 1.0)
	# on a screen that is less wide the sides stay, and there is more above and below
	_eye.fov = rad_to_deg(2.0 * atan(HALF * maxf(1.0, 16.0 / 9.0 / aspect)))
	_pulled = _pulled.lerp(_pull, 1.0 - exp(-1.6 * delta))
	var sway: Vector2 = Vector2(sin(_age * 0.11) * 0.10 + sin(_age * 0.063) * 0.06, sin(_age * 0.083 + 1.0) * 0.045)
	if Settings.reduced_motion:
		sway = Vector2.ZERO
		_pulled = Vector2.ZERO
	var side: Vector2 = (sway + _pulled * Vector2(0.26, -0.10)) * lerpf(1.0, 0.45, _near)
	var whole: Transform3D = Transform3D(Basis.IDENTITY, EYE + Vector3(side.x, side.y, 0.0))
	# he stays where he was in the picture while the mountain goes by a little
	whole = whole.looking_at(Vector3(side.x * 0.35, EYE.y + side.y * 0.35 - (0.5 - HORIZON) * 2.0 * HALF * 60.0, -60.0))
	var from: Vector3 = HERO_AT + Vector3(-0.35, 1.42, 3.75) + Vector3(side.x, side.y, 0.0)
	var close: Transform3D = Transform3D(Basis.IDENTITY, from).looking_at(HERO_AT + Vector3(-0.62, 1.06, 0.0))
	_eye.transform = whole.interpolate_with(close, _near)


## Some crows cross the valley, and then nobody for a while.
func _fly(delta: float) -> void:
	_flight += delta
	var share: float = _flight / 34.0
	_birds.visible = share > 0.0 and share < 1.0
	if share >= 1.0:
		_flight = -18.0 - fposmod(_age * 7.3, 20.0)
	elif share > 0.0 and share < delta / 34.0 * 1.5:
		crows_flew.emit()
	_birds.position = at(0.36, 0.33, 150.0).lerp(at(1.12, 0.20, 190.0), clampf(share, 0.0, 1.0)) + Vector3(0.0, sin(share * 9.0) * 3.0, 0.0)


func _strike(delta: float) -> void:
	_flash = maxf(_flash - delta * 2.6, 0.0)
	if kings >= 0 and STORM[kings] > 0.0 and not Settings.reduced_motion:
		_next_flash -= delta
		if _next_flash <= 0.0:
			_next_flash = 11.0 + fposmod(_age * 3.7, 14.0)
			_flash = 0.8
			struck.emit()
	_sky.set_shader_parameter(&"flash", _flash * _flash)


# ------------------------------------------------------------------ made once

func _make_noise() -> void:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 12
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.008
	noise.fractal_octaves = 6
	_noise.width = 512
	_noise.height = 512
	_noise.seamless = true
	_noise.generate_mipmaps = true
	_noise.noise = noise


func _make_air() -> void:
	_air.background_mode = Environment.BG_COLOR
	_air.background_color = Color(0.10, 0.14, 0.20)
	var sky: Sky = Sky.new()
	var paper: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	paper.sky_top_color = Color(0.10, 0.145, 0.22)
	paper.sky_horizon_color = Color(0.62, 0.80, 1.05)
	paper.ground_bottom_color = Color(0.015, 0.018, 0.024)
	paper.ground_horizon_color = Color(0.16, 0.21, 0.28)
	paper.sun_angle_max = 0.0
	sky.sky_material = paper
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	_air.sky = sky
	_air.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_air.ambient_light_energy = 0.85
	_air.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_air.tonemap_white = 3.0
	_air.glow_intensity = 0.22
	_air.glow_bloom = 0.0
	_air.glow_hdr_threshold = 1.1
	_air.ssr_fade_in = 0.08
	_air.ssr_fade_out = 1.2
	_air.ssr_depth_tolerance = 0.4
	_air.ssao_radius = 0.8
	_air.ssao_intensity = 2.4
	_air.adjustment_enabled = true
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = _air
	add_child(world)
	# the cold light comes from the valley, over his head, and draws the edges
	_moon.light_color = SKY
	_moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_moon.light_energy = 0.9
	_moon.light_specular = 0.06
	_moon.light_angular_distance = 3.0
	_moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_moon.directional_shadow_max_distance = 26.0
	add_child(_moon)
	_moon.look_at_from_position(Vector3(5.0, 7.5, -8.0), Vector3.ZERO)
	# what the open sky behind the lens gives to the faces that look at it
	var fill: DirectionalLight3D = DirectionalLight3D.new()
	fill.light_color = SKY
	fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	fill.light_energy = 0.42
	fill.light_specular = 0.2
	add_child(fill)
	fill.look_at_from_position(Vector3(7.0, 5.0, 6.0), Vector3.ZERO)
	# and a little from the side, only on him, so that the steel has a form
	_edge.light_color = SKY
	_edge.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_edge.light_energy = 0.45
	_edge.light_cull_mask = 2
	add_child(_edge)
	_edge.look_at_from_position(Vector3(6.0, 4.0, 5.0), Vector3.ZERO)


func _card(size: Vector2, place: Vector3, material: Material, order: int) -> MeshInstance3D:
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = size
	var card: MeshInstance3D = MeshInstance3D.new()
	card.mesh = sheet
	card.material_override = material
	card.position = place
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material.render_priority = order
	add_child(card)
	return card


func _paper(shader: String, values: Dictionary[StringName, Variant]) -> ShaderMaterial:
	var made: ShaderMaterial = ShaderMaterial.new()
	made.shader = load("res://scenes/title/%s.gdshader" % shader)
	made.set_shader_parameter(&"noise", _noise)
	for name_of: StringName in values:
		made.set_shader_parameter(name_of, values[name_of])
	return made


## A picture of far.py, cut to what is there, at its place.
func _paint_layer(card: MeshInstance3D, layer: StringName, file: String) -> void:
	var box: Array = _places()[file]
	var far: float = -card.position.z
	var whole: Vector2 = Vector2(WIDE, TALL) * 2.0 * HALF * far
	(card.mesh as QuadMesh).size = Vector2(box[2] - box[0], box[3] - box[1]) * whole
	card.position.x = ((box[0] + box[2]) * 0.5 - 0.5) * whole.x
	card.position.y = EYE.y - (0.5 - HORIZON) * 2.0 * HALF * far - ((box[1] + box[3]) * 0.5 - 0.5) * whole.y
	_layers[layer].set_shader_parameter(&"picture", load(FILES + file + ".png"))


static func _places() -> Dictionary:
	return (load(FILES + "far.json") as JSON).data


func _make_far() -> void:
	var far: float = 1400.0
	var wide: float = 2.0 * HALF * far
	_sky = _paper("title_sky", {&"clouds": load("res://assets/map/field/field_sky.png"), &"shape": 3.0 / 1.25})
	_card(Vector2(3.0, 1.25) * wide, at(0.5, 0.20, far), _sky, -20)
	for layer: Array in [[&"range", 1200.0, -18], [&"fort", 800.0, -15], [&"bridge", 400.0, -12], [&"near", 180.0, -9]]:
		_layers[layer[0]] = _paper("title_layer", {&"fires": 0.8, &"gain": GAIN[layer[0]]})
		var card: MeshInstance3D = _card(Vector2.ONE, Vector3(0.0, 0.0, -float(layer[1])), _layers[layer[0]], layer[2])
		if layer[0] == &"fort":
			_fort = card
		else:
			_paint_layer(card, layer[0], String(layer[0]))
	_shaft = _paper("title_mist", {&"is_light": 1.0, &"tint": Vector3(0.95, 0.88, 0.72), &"power": 0.3, &"heart": Vector2(0.5, 0.0)})
	_card(Vector2(0.80, 0.40) * 2.0 * HALF * 1000.0, at(0.70, 0.36, 1000.0), _shaft, -17)
	# mist: where its middle is, its size in heights of the picture, how far, strength, order, grain and pace
	for sheet: Array in [
		[0.52, 0.43, Vector2(3.0, 0.20), 1100.0, 0.55, -17, Vector2(2.2, 0.30), 0.0035],
		[0.50, 0.52, Vector2(3.0, 0.26), 600.0, 0.75, -14, Vector2(2.6, 0.36), 0.0050],
		[0.76, 0.44, Vector2(1.1, 0.14), 700.0, 0.40, -14, Vector2(1.1, 0.25), 0.0060],
		[0.50, 0.62, Vector2(3.0, 0.34), 300.0, 0.85, -11, Vector2(2.2, 0.42), 0.0065],
		[0.55, 0.74, Vector2(2.8, 0.44), 120.0, 0.90, -8, Vector2(1.7, 0.45), 0.0085],
		[0.72, 0.86, Vector2(1.9, 0.46), 45.0, 0.52, -7, Vector2(1.1, 0.42), 0.0110],
	]:
		var reach: float = sheet[3]
		var mist: ShaderMaterial = _paper("title_mist", {&"power": sheet[4], &"size": sheet[6], &"pace": Vector2(sheet[7], 0.0), &"seed": reach * 0.0137, &"tint": Vector3(0.115, 0.185, 0.285)})
		_card((sheet[2] as Vector2) * 2.0 * HALF * reach, at(sheet[0], sheet[1], reach), mist, sheet[5])
	for column: Array in [[0.790, 0.18, 0.34], [0.875, 0.24, 0.26], [0.715, 0.32, 0.20]]:
		var dark: ShaderMaterial = _paper("title_mist", {&"power": 0.5, &"side": 0.5, &"size": Vector2(0.50, 0.62), &"pace": Vector2(-0.004, 0.016), &"seed": column[0] * 9.0, &"tint": Vector3(0.050, 0.058, 0.072)})
		_smoke.append(_card(Vector2(column[2], 0.42) * 2.0 * HALF * 790.0, at(column[0], column[1] - 0.05, 790.0), dark, -14))
	_make_flags()
	_make_shards()


func _make_flags() -> void:
	for spot: Array in [[0.4335, 0.400, 395.0, 5.0], [0.5535, 0.395, 395.0, 5.5]]:
		var sheet: PlaneMesh = PlaneMesh.new()
		sheet.orientation = PlaneMesh.FACE_Z
		sheet.size = Vector2(1.0, 0.55) * float(spot[3])
		sheet.center_offset = Vector3(sheet.size.x * 0.5, 0.0, 0.0)
		sheet.subdivide_width = 12
		var flag: MeshInstance3D = MeshInstance3D.new()
		flag.mesh = sheet
		flag.material_override = _paper("title_flag", {})
		flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flag.position = at(spot[0], spot[1], spot[2])
		add_child(flag)


## Pieces of the land that hang in the air when the sky is about to fall.
func _make_shards() -> void:
	add_child(_shards)
	var chance: RandomNumberGenerator = RandomNumberGenerator.new()
	chance.seed = 5
	var stone: StandardMaterial3D = StandardMaterial3D.new()
	stone.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stone.albedo_color = Color(0.085, 0.105, 0.140)
	stone.disable_fog = true
	for i: int in SHARDS[-1]:
		var piece: MeshInstance3D = MeshInstance3D.new()
		piece.mesh = load(MESHES + ["rock_face_01", "rock_face_02", "namaqualand_cliff_01"][i % 3] + ".res")
		piece.material_override = stone
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.scale = Vector3.ONE * chance.randf_range(0.5, 2.4)
		piece.rotation = Vector3(chance.randf() * TAU, chance.randf() * TAU, chance.randf() * 0.6)
		piece.position = at(chance.randf_range(0.60, 1.0), chance.randf_range(0.05, 0.30), 380.0)
		_shards.add_child(piece)


func _stone(kind: String, values: Dictionary[StringName, Variant]) -> ShaderMaterial:
	var made: ShaderMaterial = _paper("title_stone", values)
	made.set_shader_parameter(&"stone_a", load(STONES + kind + "_a.png"))
	made.set_shader_parameter(&"stone_b", load(STONES + kind + "_b.png"))
	return made


func _make_ruin() -> void:
	var model: Node3D = (load(FILES + "ruin.glb") as PackedScene).instantiate()
	add_child(model)
	var worked: ShaderMaterial = _stone("cliff", {&"scale": 0.42, &"tint": Vector3(0.62, 0.64, 0.68), &"moss": 0.55, &"wet": 0.35, &"relief": 0.8})
	var walls: ShaderMaterial = _stone("cliff", {&"scale": 0.36, &"tint": Vector3(0.40, 0.42, 0.46), &"moss": 0.5, &"wet": 0.35, &"dark_left": 0.16})
	var slabs: ShaderMaterial = _stone("cliff", {&"scale": 0.30, &"tint": Vector3(0.95, 0.97, 1.02), &"moss": 0.55, &"wet": 0.80, &"pools": 0.95, &"relief": 0.7, &"dark_left": 0.5})
	var earth: ShaderMaterial = _stone("mud_forest", {&"scale": 0.5, &"tint": Vector3(0.30, 0.30, 0.28), &"moss": 1.0, &"wet": 0.7, &"pools": 0.62, &"dark_left": 0.5})
	var looks: Dictionary[StringName, ShaderMaterial] = {&"wall": walls, &"blind": walls, &"slabs": slabs, &"earth": earth, &"ivy": _leaf("res://assets/map/field/leaf_one.png", {&"is_ivy": true, &"wind": 0.05})}
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = looks.get(StringName(node.name), worked)


func _leaf(picture: String, values: Dictionary[StringName, Variant]) -> ShaderMaterial:
	var made: ShaderMaterial = _paper("title_leaf", values)
	if picture != "":
		made.set_shader_parameter(&"picture", load(picture))
		made.set_shader_parameter(&"has_picture", true)
	_leaves.append(made)
	return made


## Rocks that hold the floor over the valley, rubble, a small broken arch and the grass.
func _make_things() -> void:
	var rocks: ShaderMaterial = _stone("cliff", {&"scale": 0.30, &"tint": Vector3(0.50, 0.52, 0.56), &"moss": 0.7, &"wet": 0.25})
	for rock: Array in [
		# the edge, from the right of the fire to the corner and back to the lens
		["namaqualand_cliff_01", Vector3(1.2, -2.75, -14.35), 0.1, 0.62], ["namaqualand_cliff_01", Vector3(3.9, -2.95, -13.1), -0.55, 0.66],
		["namaqualand_cliff_01", Vector3(3.2, -3.0, -10.2), -1.25, 0.64], ["namaqualand_cliff_01", Vector3(2.3, -3.1, -7.2), -1.35, 0.66],
		["rock_face_02", Vector3(4.55, -1.55, -12.3), -0.9, 0.55], ["rock_face_02", Vector3(3.55, -1.6, -11.0), -1.4, 0.6], ["rock_face_01", Vector3(2.75, -2.1, -9.0), -1.3, 0.55],
		["namaqualand_cliff_01", Vector3(-1.3, -2.5, -15.6), 0.2, 0.60],
		["rock_moss_set_02_a", Vector3(4.25, -0.12, -12.9), 0.4, 0.34], ["rock_moss_set_02_c", Vector3(3.55, -0.10, -11.2), 1.4, 0.30],
		["rock_moss_set_02_b", Vector3(3.15, -0.42, -9.5), 0.5, 0.80], ["rock_moss_set_02_d", Vector3(2.75, -0.40, -8.5), 1.9, 0.85],
		# rubble on the floor
		["rock_moss_set_02_b", Vector3(0.0, -0.05, -12.95), 2.0, 0.34], ["rock_moss_set_02_d", Vector3(-.55, -0.06, -13.1), 0.5, 0.42], ["rock_moss_set_02_e", Vector3(2.5, -0.05, -9.9), 0.9, 0.40],
		["rock_moss_set_02_f", Vector3(-1.1, -0.08, -13.4), 0.2, 0.55], ["rock_moss_set_02_g", Vector3(-4.3, -0.05, -12.6), 2.2, 0.5], ["rock_moss_set_02_c", Vector3(-4.9, -0.05, -11.9), 1.2, 0.55],
		# the corner near the lens, on the left
		["rock_moss_set_02_a", Vector3(-3.05, -0.35, -7.0), 0.7, 1.05], ["rock_face_02", Vector3(-4.75, -0.15, -7.3), 0.3, 0.72], ["rock_moss_set_02_b", Vector3(-4.0, 0.0, -7.3), 1.1, 1.1], ["rock_moss_set_02_d", Vector3(-1.9, -0.25, -7.1), 2.6, 0.95],
		["rock_moss_set_01_a", Vector3(-1.55, -0.22, -6.9), 0.3, 0.42], ["rock_moss_set_02_f", Vector3(-1.05, -0.12, -7.5), 1.9, 0.5],
	]:
		_piece(rock[0], rocks, Transform3D(Basis(Vector3.UP, rock[2]).scaled(Vector3.ONE * float(rock[3])), rock[1]))
	# the niche behind the fire and the small arch over the valley
	_piece("arch", null, Transform3D(Basis(Vector3.UP, 0.42).scaled(Vector3(0.44, 0.50, 0.50)), Vector3(-3.75, -0.1, -13.55)))
	_piece("arch", null, Transform3D(Basis(Vector3.UP, -0.25).scaled(Vector3(0.24, 0.27, 0.30)), Vector3(-0.72, -0.12, -14.35)))
	_piece("rubble", rocks, Transform3D(Basis(Vector3.UP, 1.0).scaled(Vector3.ONE * 0.55), Vector3(-1.7, -0.05, -13.35)))
	_plant()


func _piece(kind: String, material: Material, place: Transform3D) -> MeshInstance3D:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.mesh = load(MESHES + kind + ".res")
	piece.material_override = material
	piece.transform = place
	add_child(piece)
	return piece


func _plant() -> void:
	var chance: RandomNumberGenerator = RandomNumberGenerator.new()
	chance.seed = 14
	var places: Array[Transform3D] = []
	# tufts in some joints, thick at the edges and around the rocks of the corner
	for spot: Array in [[Vector3(0.9, 0.0, -8.0), 1.1, 0.5, 34, 0.55], [Vector3(-1.2, 0.0, -8.6), 1.3, 0.5, 26, 0.42], [Vector3(-2.9, 0.0, -8.2), 1.1, 0.5, 30, 0.55], [Vector3(2.3, 0.0, -8.6), 0.4, 0.9, 20, 0.45],
			[Vector3(3.1, 0.0, -10.8), 0.3, 0.8, 16, 0.40], [Vector3(4.0, 0.0, -12.7), 0.5, 0.4, 18, 0.38], [Vector3(0.4, 0.0, -13.5), 1.6, 0.3, 30, 0.34], [Vector3(-4.6, 0.0, -12.4), 0.9, 0.5, 22, 0.42],
			[Vector3(-1.4, 0.0, -13.3), 0.7, 0.4, 20, 0.40], [Vector3(0.4, 0.0, -10.4), 2.4, 1.4, 26, 0.26], [Vector3(-3.2, 0.0, -10.2), 2.2, 1.0, 26, 0.32], [Vector3(-5.5, 0.0, -9.0), 1.4, 1.6, 40, 0.55]]:
		for i: int in int(spot[3]):
			var where: Vector3 = (spot[0] as Vector3) + Vector3(chance.randfn(0.0, 0.5) * float(spot[1]), -0.05, chance.randfn(0.0, 0.5) * float(spot[2]))
			if where.distance_to(HERO_AT) < 0.55 or where.distance_to(FIRE_AT) < 0.85:
				continue
			var size: float = float(spot[4]) * chance.randf_range(0.6, 1.35)
			places.append(Transform3D(Basis(Vector3.UP, chance.randf() * TAU).scaled(Vector3(size * 1.1, size, size * 1.1)), where))
	for kind: int in 3:
		var many: MultiMesh = MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = load(MESHES + ["grass_a", "grass_b", "grass_c"][kind] + ".res")
		var mine: Array[Transform3D] = []
		for i: int in places.size():
			if i % 3 == kind:
				mine.append(places[i])
		many.instance_count = mine.size()
		for i: int in mine.size():
			many.set_instance_transform(i, mine[i])
		var field: MultiMeshInstance3D = MultiMeshInstance3D.new()
		field.multimesh = many
		field.material_override = _leaf("", {&"tall": many.mesh.get_aabb().size.y, &"wind": 0.16})
		field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(field)


func _make_fire() -> void:
	var around: Node3D = Node3D.new()
	around.position = FIRE_AT
	add_child(around)
	var stones: ShaderMaterial = _stone("cliff", {&"scale": 0.8, &"tint": Vector3(0.40, 0.38, 0.37), &"moss": 0.1, &"wet": 0.2})
	var ring: MeshInstance3D = _piece("stone_fire_pit", stones, Transform3D(Basis.from_scale(Vector3.ONE * 0.82), FIRE_AT + Vector3(0.0, -0.04, 0.0)))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var burnt: ShaderMaterial = _stone("bark_willow_02", {&"scale": 1.2, &"tint": Vector3(0.16, 0.13, 0.12), &"moss": 0.0, &"wet": 0.0})
	for i: int in 6:
		var angle: float = TAU * i / 6.0 + sin(i * 2.4) * 0.3
		var foot: Vector3 = Vector3(cos(angle) * 0.40, 0.03, sin(angle) * 0.40)
		var tip: Vector3 = Vector3(-cos(angle) * 0.07, 0.44 + 0.08 * sin(i * 1.9), -sin(angle) * 0.07)
		var way: Vector3 = (tip - foot).normalized()
		var side: Vector3 = way.cross(Vector3.UP).normalized()
		var turn: Basis = Basis(way, side.cross(way).normalized(), side) * Basis(Vector3.RIGHT, i * 1.3)
		_piece("dead_tree_trunk", burnt, Transform3D(turn.scaled_local(Vector3(0.22, 0.34, 0.34)), FIRE_AT + (foot + tip) * 0.5)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var flame: MeshInstance3D = MeshInstance3D.new()
	flame.mesh = load(MESHES + "bonfire1.res")
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.scale = Vector3.ONE * 0.50
	flame.position.y = 0.06
	around.add_child(flame)
	_fire.light_color = FIRE
	_fire.omni_range = 8.0
	_fire.omni_attenuation = 1.5
	_fire.light_specular = 0.07
	_fire.light_size = 0.12
	_fire.shadow_blur = 1.6
	add_child(_fire)


func _make_floating() -> void:
	# sparks of the fire, smoke of the fire, embers and ash that cross the picture
	_floaters.append(_dust(46, 3.4, FIRE_AT + Vector3(0.0, 0.4, 0.0), Vector3(0.25, 0.1, 0.25), Vector3(0.10, 0.95, 0.15), 0.020, Color(1.0, 0.42, 0.10), 5.0, 0.9))
	_floaters.append(_dust(42, 13.0, Vector3(0.0, 1.6, -10.5), Vector3(6.5, 1.8, 3.0), Vector3(0.34, 0.16, 0.0), 0.016, Color(1.0, 0.40, 0.10), 3.2, 0.5))
	_ash = _dust(150, 15.0, Vector3(1.0, 4.2, -10.5), Vector3(8.0, 2.2, 3.5), Vector3(0.30, -0.26, 0.05), 0.026, Color(0.30, 0.32, 0.35), 1.0, 0.45)
	_floaters.append(_ash)
	var smoke: GPUParticles3D = _dust(16, 5.5, FIRE_AT + Vector3(0.0, 1.1, 0.0), Vector3(0.10, 0.05, 0.10), Vector3(0.16, 0.62, 0.05), 1.0, Color(0.10, 0.11, 0.125, 0.16), 1.0, 0.25)
	(smoke.draw_pass_1 as QuadMesh).size = Vector2.ONE * 0.9
	var process: ParticleProcessMaterial = smoke.process_material
	var grows: Curve = Curve.new()
	grows.add_point(Vector2(0.0, 0.25))
	grows.add_point(Vector2(1.0, 1.0))
	var size: CurveTexture = CurveTexture.new()
	size.curve = grows
	process.scale_curve = size
	process.angle_max = 360.0


func _dust(count: int, life: float, where: Vector3, half: Vector3, way: Vector3, size: float, color: Color, light: float, turbulence: float) -> GPUParticles3D:
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = half
	process.direction = way.normalized()
	process.spread = 16.0
	process.initial_velocity_min = way.length() * 0.6
	process.initial_velocity_max = way.length() * 1.3
	process.gravity = Vector3.ZERO
	process.scale_min = 0.45
	process.scale_max = 1.2
	process.turbulence_enabled = true
	process.turbulence_noise_strength = turbulence
	process.turbulence_noise_scale = 2.2
	process.turbulence_influence_min = 0.03
	process.turbulence_influence_max = 0.10
	var fade: Gradient = Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.14, 0.7, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	var ramp: GradientTexture1D = GradientTexture1D.new()
	ramp.gradient = fade
	process.color_ramp = ramp
	var spot: Gradient = Gradient.new()
	spot.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var round_one: GradientTexture2D = GradientTexture2D.new()
	round_one.gradient = spot
	round_one.fill = GradientTexture2D.FILL_RADIAL
	round_one.fill_from = Vector2(0.5, 0.5)
	round_one.fill_to = Vector2(1.0, 0.5)
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.albedo_color = Color(color.r * light, color.g * light, color.b * light, color.a)
	paint.albedo_texture = round_one
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.billboard_keep_scale = true
	# one that passes by the lens would be a ball of fire
	paint.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	paint.distance_fade_min_distance = 2.2
	paint.distance_fade_max_distance = 4.5
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = Vector2.ONE * size * 2.0
	sheet.material = paint
	var dust: GPUParticles3D = GPUParticles3D.new()
	dust.amount = count
	dust.lifetime = life
	dust.preprocess = life
	dust.process_material = process
	dust.draw_pass_1 = sheet
	dust.position = where
	dust.visibility_aabb = AABB(Vector3(-14, -8, -10), Vector3(28, 18, 20))
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)
	return dust


func _make_birds() -> void:
	var tool_of: SurfaceTool = SurfaceTool.new()
	tool_of.begin(Mesh.PRIMITIVE_TRIANGLES)
	# body and two wings, 1 m from tip to tip, flying to +X
	for corner: Vector3 in [Vector3(0, 0, -0.06), Vector3(0, 0, 0.06), Vector3(0, 0.02, -0.30)] as Array[Vector3]:
		tool_of.add_vertex(corner)
	for side: float in [-1.0, 1.0]:
		for corner: Vector3 in [Vector3(0, 0, -0.13), Vector3(side * 0.30, 0, -0.17), Vector3(0, 0, 0.10), Vector3(side * 0.30, 0, -0.17), Vector3(side * 0.62, 0, 0.03), Vector3(0, 0, 0.10)] as Array[Vector3]:
			tool_of.add_vertex(corner)
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = tool_of.commit()
	many.instance_count = 9
	var chance: RandomNumberGenerator = RandomNumberGenerator.new()
	chance.seed = 3
	for i: int in many.instance_count:
		var turn: Basis = Basis(Vector3.UP, -PI * 0.5 + chance.randf_range(-0.3, 0.3)) * Basis(Vector3.RIGHT, 0.35)
		many.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * chance.randf_range(1.5, 2.4)), Vector3(-i * 2.6 + chance.randfn(0.0, 2.0), chance.randfn(0.0, 3.2), chance.randfn(0.0, 9.0))))
		many.set_instance_custom_data(i, Color(chance.randf(), 0, 0, 0))
	_birds.multimesh = many
	_birds.material_override = _paper("title_bird", {})
	_birds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_birds.custom_aabb = AABB(Vector3(-60, -30, -40), Vector3(120, 60, 80))
	add_child(_birds)
