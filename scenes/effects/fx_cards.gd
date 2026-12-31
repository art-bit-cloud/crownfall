class_name FxCards
extends Node3D
## The animated pictures of the classes. The cards are made once and used again, and the sheets
## of a class are read when somebody becomes it, so nothing is loaded in the middle of a fight.

const SHADER: Shader = preload("res://scenes/effects/fx_card.gdshader")
## Smoke that darkens instead of light. It is drawn before the warnings of the ground, which stay on top.
const SHADOW: Shader = preload("res://scenes/effects/fx_shadow.gdshader")
const DARK: Array[StringName] = [&"algoz"]
## Cards at the same time, by quality.
const LIMITS: Array[int] = [8, 16, 32, 48]
## From this distance to the camera on, only half of the size; twice as far, nothing.
const FAR: Array[float] = [12.0, 18.0, 26.0, 40.0]
## Steel for the warrior: the plain orange of the sheets is the color of danger.
const TINTS: Dictionary[StringName, Color] = {&"warrior": Color(0.78, 0.86, 0.98), &"algoz": Color(0.72, 0.72, 0.80)}
const LIGHTS: Dictionary[StringName, Color] = {
	&"warrior": Color(1.0, 0.80, 0.62), &"fighter": Color(1.0, 0.78, 0.35), &"ninja": Color(0.9, 0.10, 0.16),
	&"reaper": Color(0.55, 0.25, 1.0), &"necromancer": Color(0.25, 1.0, 0.55), &"algoz": Color(0.42, 0.46, 0.62),
	&"bellringer": Color(1.0, 0.74, 0.34), &"crow_mage": Color(1.0, 0.20, 0.12),
	&"riok": Color(1.0, 0.58, 0.20),
}
const LAMPS: Array[int] = [0, 1, 2, 3]

var _free: Array[Card] = []
var _live: Array[Card] = []
var _sheets: Dictionary[String, Texture2D] = {}
var _lamps: Array[OmniLight3D] = []
var _next_lamp: int = 0
var _own: StringName
var _guests: Array[StringName] = []


class Card:
	var mesh: MeshInstance3D
	var material: ShaderMaterial
	var age: float
	var seconds: float
	var repeats: bool
	var follows: Node3D
	var offset: Vector3
	var turn: float


func _ready() -> void:
	var quad: QuadMesh = QuadMesh.new()
	for i: int in LIMITS[-1]:
		var card: Card = Card.new()
		card.material = ShaderMaterial.new()
		card.material.shader = SHADER
		card.mesh = MeshInstance3D.new()
		card.mesh.mesh = quad
		card.mesh.material_override = card.material
		card.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		card.mesh.extra_cull_margin = 2.0
		card.mesh.hide()
		add_child(card.mesh)
		_free.append(card)
	for i: int in LAMPS[-1]:
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.omni_range = 5.0
		lamp.hide()
		add_child(lamp)
		_lamps.append(lamp)


## Reads the sheets of a class and forgets the ones of the last class. The ones of the allies stay.
func prepare(hero: StringName) -> void:
	_own = hero
	_read()


## The classes of the other heroes in the match.
func invite(heroes: Array[StringName]) -> void:
	_guests = heroes
	_read()


func _read() -> void:
	var wanted: Dictionary[String, Texture2D] = {}
	for hero: StringName in _guests + ([_own] as Array[StringName]):
		for sheet: StringName in FxCatalog.SHEETS.get(hero, {}):
			var path: String = FxCatalog.path_of(hero, sheet)
			wanted[path] = _sheets[path] if _sheets.has(path) else load(path) as Texture2D
	_sheets = wanted


func is_ready_for(hero: StringName, sheet: StringName) -> bool:
	return _sheets.has(FxCatalog.path_of(hero, sheet))


func count() -> int:
	return _live.size()


## Shows a sheet. Size in metres, zero for its own. It may follow a node.
func show_card(hero: StringName, sheet: StringName, where: Vector3, size: float = 0.0, yaw: float = 0.0, follows: Node3D = null, seconds: float = 0.0) -> Card:
	var path: String = FxCatalog.path_of(hero, sheet)
	if not Settings.shows_effects or not _sheets.has(path):
		return null
	var info: Array = FxCatalog.SHEETS[hero][sheet]
	var is_flat: bool = info[2]
	var eye: Camera3D = get_viewport().get_camera_3d()
	var quality: int = Settings.effects_quality
	var away: float = eye.global_position.distance_to(where) / FAR[quality] if eye != null else 0.0
	if away > 2.0:
		return null
	while _live.size() >= LIMITS[quality]:
		stop(_live[0])
	var card: Card = _free.pop_back()
	_live.append(card)
	card.age = 0.0
	card.seconds = seconds if seconds > 0.0 else info[0]
	card.repeats = info[1] and seconds == 0.0
	card.follows = follows
	card.offset = where - follows.global_position if follows != null else Vector3.ZERO
	card.turn = 0.7 if is_flat else 0.0
	card.material.shader = SHADOW if hero in DARK else SHADER
	card.material.render_priority = -1 if hero in DARK else 0
	card.material.set_shader_parameter(&"sheet", _sheets[path])
	card.material.set_shader_parameter(&"faces", not is_flat)
	card.material.set_shader_parameter(&"share", 0.0)
	card.material.set_shader_parameter(&"roll", 0.0 if is_flat else yaw)
	card.material.set_shader_parameter(&"tint", TINTS.get(hero, Color.WHITE))
	card.material.set_shader_parameter(&"power", 1.5 * Settings.effects_power)
	var width: float = (size if size > 0.0 else float(info[3])) * (0.6 if away > 1.0 else 1.0)
	var turned: Basis = Basis.from_euler(Vector3(-PI * 0.5, yaw, 0.0)) if is_flat else Basis.IDENTITY
	card.mesh.global_transform = Transform3D(turned.scaled(Vector3.ONE * width), where + Vector3.UP * (0.07 if is_flat else 0.0))
	card.mesh.show()
	return card


func stop(card: Card) -> void:
	if card == null or not _live.has(card):
		return
	_live.erase(card)
	card.mesh.hide()
	card.follows = null
	_free.append(card)


## A short light in the color of the class.
func glow(hero: StringName, where: Vector3, energy: float, seconds: float) -> void:
	lamp(where, LIGHTS.get(hero, Color.WHITE), energy, 5.0, seconds)


func lamp(where: Vector3, color: Color, energy: float, reach: float, seconds: float) -> void:
	var amount: int = LAMPS[Settings.effects_quality] if Settings.shows_effects else 0
	if amount == 0:
		return
	_next_lamp = (_next_lamp + 1) % amount
	var bulb: OmniLight3D = _lamps[_next_lamp]
	bulb.global_position = where
	bulb.light_color = color
	bulb.light_energy = energy
	bulb.omni_range = reach
	bulb.show()
	var tween: Tween = bulb.create_tween()
	tween.tween_property(bulb, ^"light_energy", 0.0, seconds)
	tween.tween_callback(bulb.hide)


func _process(delta: float) -> void:
	for i: int in range(_live.size() - 1, -1, -1):
		var card: Card = _live[i]
		card.age += delta
		if card.age >= card.seconds:
			if not card.repeats:
				stop(card)
				continue
			card.age = fmod(card.age, card.seconds)
		if card.follows != null:
			if not is_instance_valid(card.follows):
				stop(card)
				continue
			card.mesh.global_position = card.follows.global_position + card.offset
		if card.turn != 0.0:
			card.mesh.rotate(Vector3.UP, card.turn * delta)
		card.material.set_shader_parameter(&"share", card.age / card.seconds)
