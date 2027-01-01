extends Node
## Finishes the picture of the game with the profile of the place where the hero is, and goes softly from one to the other.
## Each place signs its air with mark(). What happens there leans the picture to another profile for a while: lean(), and watch() for a boss.
## Nothing is drawn over the screen but the dark of the corners: the colours go in the tone curve of the engine, before the interface.

const SECONDS: float = 2.8
## The table is mixed a few pages at each picture, so that no picture waits for it.
const PAGES: int = 3
const OVER: Array[StringName] = [&"dungeon", &"night", &"storm", &"cursed", &"boss"]
const SIGN: StringName = &"color_profile"
const LIGHT: StringName = &"color_light"
const BOSS_SIGHT: float = 48.0

## How much the picture leans to each profile over the one of the place, as it is now.
var leaning: Dictionary[StringName, float] = {}

var _wanted: Dictionary[StringName, float] = {}
var _air: Environment
var _base: StringName = &"day"
var _profiles: Dictionary[String, ColorProfile] = {}
var _task: int = -1
var _boss: Node3D
var _table: ImageTexture3D = ImageTexture3D.new()
var _has_table: bool = false
var _mixed: PackedByteArray
var _page: int = -1
## The shares of the table that is being made, of the one that is shown, in the order of OVER.
var _shares: PackedFloat32Array
var _shown: PackedFloat32Array
var _edge: ColorRect = ColorRect.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# after who paints the air
	process_priority = 100
	for what: StringName in OVER:
		leaning[what] = 0.0
		_wanted[what] = 0.0
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = -20
	add_child(layer)
	_edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge.material = ShaderMaterial.new()
	(_edge.material as ShaderMaterial).shader = preload("res://scripts/grade_edge.gdshader")
	_edge.hide()
	layer.add_child(_edge)
	# the tables take a moment to make: not in the middle of a picture
	for kind: StringName in ColorProfile.KINDS:
		_profiles[String(kind)] = null
	_task = WorkerThreadPool.add_task(func() -> void:
		for kind: StringName in ColorProfile.KINDS:
			_profiles[String(kind)] = ColorProfile.of(kind))


func _exit_tree() -> void:
	_wait()


## With no name, the place keeps its own finish. The air of a place says which profile is its own, and how much light the tone curve asks there.
static func mark(air: Environment, kind: StringName, light: float) -> Environment:
	if kind == &"":
		return air
	air.set_meta(SIGN, kind)
	air.set_meta(LIGHT, light)
	return air


## From 0 to 1. Goes there softly, over the profile of the place.
func lean(kind: StringName, share: float) -> void:
	_wanted[kind] = clampf(share, 0.0, 1.0)


## The picture is the one of a great fight while this one stands near.
func watch(boss: Node3D) -> void:
	_boss = boss


## Everything at its end at once, for who arrives behind a curtain and for the pictures of the tools.
func snap() -> void:
	_wait()
	_find_air()
	if _air == null:
		return
	_ask()
	for kind: StringName in OVER:
		leaning[kind] = _wanted[kind]
	_page = -1
	_begin(_now())
	while _page >= 0:
		_go_on(ColorProfile.SIDE)
	_apply()


func _process(delta: float) -> void:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		_wait()
	var before: Environment = _air
	_find_air()
	if _air == null:
		return
	if _air != before:
		snap()
		return
	_ask()
	for kind: StringName in OVER:
		leaning[kind] = move_toward(leaning[kind], _wanted[kind], delta / SECONDS)
	if _page >= 0:
		_go_on(PAGES)
	elif _now() != _shown:
		_begin(_now())
	_apply()


func _wait() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _find_air() -> void:
	var world: World3D = get_viewport().find_world_3d()
	var air: Environment = world.environment if world != null else null
	if air != null and not air.has_meta(SIGN):
		air = null
	if air == _air:
		return
	_air = air
	_edge.visible = air != null
	if air == null:
		return
	_base = air.get_meta(SIGN)


func _ask() -> void:
	var is_fight: bool = false
	if is_instance_valid(_boss) and _boss.is_inside_tree() and _boss is Enemy and (_boss as Enemy).health.health > 0:
		var eye: Camera3D = get_viewport().get_camera_3d()
		is_fight = eye != null and eye.global_position.distance_to(_boss.global_position) < BOSS_SIGHT
	_wanted[&"boss"] = 1.0 if is_fight else 0.0


func _now() -> PackedFloat32Array:
	var shares: PackedFloat32Array = []
	for kind: StringName in OVER:
		shares.append(smoothstep(0.0, 1.0, leaning[kind]))
	return shares


func _begin(shares: PackedFloat32Array) -> void:
	_shares = shares
	_page = 0
	_mixed = _profiles[String(_base)].table.duplicate()


## One page is a slice of the table, and it is mixed with each profile that has a share.
func _go_on(pages: int) -> void:
	var size: int = ColorProfile.SIDE * ColorProfile.SIDE * 3
	for i: int in pages:
		for k: int in OVER.size():
			var share: int = roundi(_shares[k] * 256.0)
			if share == 0 or OVER[k] == _base:
				continue
			var other: PackedByteArray = _profiles[String(OVER[k])].table
			if share == 256:
				for at: int in range(_page * size, (_page + 1) * size):
					_mixed[at] = other[at]
			else:
				for at: int in range(_page * size, (_page + 1) * size):
					_mixed[at] += (other[at] - _mixed[at]) * share >> 8
		_page += 1
		if _page == ColorProfile.SIDE:
			_finish()
			return


func _finish() -> void:
	var size: int = ColorProfile.SIDE * ColorProfile.SIDE * 3
	var pages: Array[Image] = []
	for i: int in ColorProfile.SIDE:
		var page: Image = Image.create_from_data(ColorProfile.SIDE, ColorProfile.SIDE, false, Image.FORMAT_RGB8, _mixed.slice(i * size, (i + 1) * size))
		# the card keeps no colours of three bytes, and would refuse the next ones
		page.convert(Image.FORMAT_RGBA8)
		pages.append(page)
	if not _has_table:
		_has_table = true
		_table.create(Image.FORMAT_RGBA8, ColorProfile.SIDE, ColorProfile.SIDE, ColorProfile.SIDE, false, pages)
	else:
		_table.update(pages)
	_shown = _shares
	_page = -1


func _number(what: String) -> float:
	var out: float = _profiles[String(_base)].numbers[what]
	for kind: StringName in OVER:
		if leaning[kind] > 0.0 and kind != _base:
			out = lerpf(out, _profiles[String(kind)].numbers[what], smoothstep(0.0, 1.0, leaning[kind]))
	return out


func _apply() -> void:
	_air.tonemap_mode = Environment.TONE_MAPPER_AGX
	_air.tonemap_exposure = float(_air.get_meta(LIGHT)) * pow(2.0, _number("ev"))
	_air.tonemap_agx_contrast = 1.25
	_air.tonemap_agx_white = 16.29
	_air.adjustment_enabled = true
	# the contrast of the engine turns around the middle grey and cuts the darks: the one of the table does not
	_air.adjustment_contrast = 1.0
	_air.adjustment_color_correction = _table
	# only what has a light of its own shines: nothing of the rest of the picture is spread
	_air.glow_enabled = true
	_air.glow_bloom = 0.0
	_air.glow_intensity = _number("glow")
	_air.glow_hdr_threshold = _number("glow_from")
	_air.glow_hdr_scale = 1.6
	_air.glow_hdr_luminance_cap = 8.0
	(_edge.material as ShaderMaterial).set_shader_parameter(&"power", _number("edge"))
