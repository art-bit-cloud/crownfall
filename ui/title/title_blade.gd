class_name TitleBlade
extends Control
## The sword across the title, with the words of the menu cut in it. It turns over to show other words.

signal chosen(word: BladeWord)

const SWORD: String = "res://assets/gear/ruin.glb"
const SIZE: Vector2 = Vector2(2200.0, 520.0)
## The whole sword fits across the picture, from the pommel to the point.
const SHARE: float = 0.92
## The picture is 2.3 m long, and its middle is 0.65 m from the grip.
const METRES: float = 2.3
const MIDDLE: float = 0.65
## Where the words fit, between the crown near the guard and the point.
const ROOM: Rect2 = Rect2(922.0, 200.0, 1010.0, 134.0)
## Over the groove.
const CROWNS: Rect2 = Rect2(1110.0, 165.0, 754.0, 46.0)
const LINE: Color = Color(0.72, 0.56, 0.36, 0.8)
const TURN_SECONDS: float = 0.46
const HEAT_SPEED: float = 14.0

var _container: SubViewportContainer = SubViewportContainer.new()
var _room: SubViewport = SubViewport.new()
var _sword: Node3D
var _heat: ShaderMaterial = ShaderMaterial.new()
var _ember: OmniLight3D = OmniLight3D.new()
var _words: HBoxContainer = HBoxContainer.new()
var _crowns: KingCrowns = KingCrowns.new()
## What is cut in the steel, and turns with it.
var _face: Control = Control.new()
var _at: float = 0.9
var _wide: float = 0.2
var _turning: Tween
var _next: Array[BladeWord] = []
var _next_focus: int = 0
var _age: float = 0.0


func _ready() -> void:
	size = SIZE
	pivot_offset = SIZE * 0.5
	scale = Vector2.ONE * SHARE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_container.stretch = true
	_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_container)
	_container.size = SIZE
	_room.own_world_3d = true
	_room.transparent_bg = true
	_room.msaa_3d = Viewport.MSAA_4X
	_room.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_room.handle_input_locally = false
	_container.add_child(_room)
	_build()
	_words.position = ROOM.position
	_words.size = ROOM.size
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.size = SIZE
	_face.pivot_offset = SIZE * 0.5
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_face)
	_crowns.position = CROWNS.position
	_crowns.size = CROWNS.size
	_crowns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.add_child(_crowns)
	_face.add_child(_words)


func set_kings(count: int) -> void:
	_crowns.kings = count


func is_turning() -> bool:
	return _turning != null and _turning.is_valid()


func words() -> Array[BladeWord]:
	var list: Array[BladeWord] = []
	for child: Node in _words.get_children():
		if child is BladeWord and not child.is_queued_for_deletion():
			list.append(child)
	return list


## At once, or with the sword turning over.
func cut(list: Array[BladeWord], turns: bool, focus: int = 0) -> void:
	_next = list
	_next_focus = focus
	if is_turning():
		_turning.kill()
	_sword.rotation = Vector3.ZERO
	_face.scale.y = 1.0
	if not turns or Settings.reduced_motion or not is_visible_in_tree():
		_put()
		return
	_turning = create_tween()
	_turning.tween_method(_spin, 0.0, 1.0, TURN_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _spin(share: float) -> void:
	_sword.rotation.z = TAU * share
	if share >= 0.5 and not _next.is_empty():
		_put()
	_face.scale.y = maxf(cos(TAU * share), 0.001)
	_face.modulate.a = clampf(cos(TAU * share) * 1.6, 0.0, 1.0)


func _put() -> void:
	for child: Node in _words.get_children():
		_words.remove_child(child)
		child.queue_free()
	_face.modulate.a = 1.0
	# few words stand apart, many go from side to side
	var apart: bool = _next.size() < 4
	_words.add_theme_constant_override(&"separation", 0)
	if apart:
		_words.add_child(_space())
	for i: int in _next.size():
		if i > 0:
			_words.add_child(_space(true))
		var word: BladeWord = _next[i]
		_words.add_child(word)
		word.focus_entered.connect(chosen.emit.bind(word))
	if apart:
		_words.add_child(_space())
	for i: int in _next.size():
		var before: BladeWord = _next[posmod(i - 1, _next.size())]
		var after: BladeWord = _next[(i + 1) % _next.size()]
		_next[i].focus_neighbor_left = _next[i].get_path_to(before)
		_next[i].focus_neighbor_right = _next[i].get_path_to(after)
		_next[i].focus_previous = _next[i].focus_neighbor_left
		_next[i].focus_next = _next[i].focus_neighbor_right
		_next[i].focus_neighbor_top = ^"."
		_next[i].focus_neighbor_bottom = ^"."
	var first: BladeWord = _next[clampi(_next_focus, 0, _next.size() - 1)]
	_next = []
	if is_visible_in_tree():
		first.grab_focus()


func _space(has_line: bool = false) -> Control:
	var space: Control = Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if has_line:
		space.draw.connect(func() -> void:
			var x: float = roundf(space.size.x * 0.5)
			for half: float in [-1.0, 1.0]:
				space.draw_polygon([Vector2(x - 1.0, 67.0), Vector2(x + 1.0, 67.0), Vector2(x + 1.0, 67.0 + half * 27.0), Vector2(x - 1.0, 67.0 + half * 27.0)], [LINE, LINE, Color(LINE, 0.15), Color(LINE, 0.15)]))
	return space


func _process(delta: float) -> void:
	_age += delta
	for word: BladeWord in words():
		if word.has_focus():
			var middle: float = ROOM.position.x + word.position.x + word.size.x * 0.5
			var soon: float = 1.0 if Settings.reduced_motion else 1.0 - exp(-HEAT_SPEED * delta)
			_at = lerpf(_at, MIDDLE + (middle / SIZE.x - 0.5) * METRES, soon)
			_wide = lerpf(_wide, (word.size.x * 0.5 + 75.0) / SIZE.x * METRES, soon)
	var beat: float = 1.0 if Settings.reduced_motion else 0.88 + 0.12 * sin(_age * 2.6) + 0.03 * sin(_age * 11.0)
	_heat.set_shader_parameter(&"heat_at", _at)
	_heat.set_shader_parameter(&"heat_wide", _wide)
	_heat.set_shader_parameter(&"power", beat)
	_ember.position = Vector3(0.16, -0.01, -_at)
	_ember.light_energy = 0.25 * beat


func _build() -> void:
	var air: Environment = Environment.new()
	air.background_mode = Environment.BG_CLEAR_COLOR
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.50, 0.64, 0.66)
	air.ambient_light_energy = 0.2
	air.tonemap_mode = Environment.TONE_MAPPER_ACES
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = air
	_room.add_child(world)
	var eye: Camera3D = Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = METRES * SIZE.y / SIZE.x
	_room.add_child(eye)
	eye.look_at_from_position(Vector3(5.0, 0.0, -MIDDLE), Vector3(0.0, 0.0, -MIDDLE))
	_sword = (load(SWORD) as PackedScene).instantiate()
	_room.add_child(_sword)
	_heat.shader = preload("res://ui/title/blade_heat.gdshader")
	for node: Node in _sword.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node
		var place: Transform3D = mesh.transform
		var up: Node = mesh.get_parent()
		while up != _sword and up is Node3D:
			place = (up as Node3D).transform * place
			up = up.get_parent()
		_heat.set_shader_parameter(&"to_sword", place)
		mesh.material_overlay = _heat
	_lamp(Vector3(1.0, 1.5, -0.5), Color(0.80, 0.97, 1.0), 1.0)
	_lamp(Vector3(0.9, 1.3, -1.5), Color(0.80, 0.97, 1.0), 0.75)
	_lamp(Vector3(0.8, 0.5, 1.2), Color(1.0, 0.55, 0.25), 0.35)
	_lamp(Vector3(0.9, -0.5, -2.3), Color(1.0, 0.52, 0.20), 0.9)
	_lamp(Vector3(3.0, -0.6, -0.7), Color(1.0, 0.97, 0.84), 0.5)
	_ember.light_color = Color(1.0, 0.34, 0.07)
	_ember.omni_range = 0.55
	_room.add_child(_ember)


func _lamp(place: Vector3, color: Color, energy: float) -> void:
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = place
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.light_size = 0.25
	lamp.omni_range = 5.0
	_room.add_child(lamp)
