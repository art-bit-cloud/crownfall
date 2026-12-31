class_name EnemyBar
extends MeshInstance3D
## Health bar over the head of an enemy, a stroke of embers. Always faces the camera. The part just lost stays pale for a moment.
## The bar of an elite is large and always there; the common ones show theirs only while they are being hurt.

const SHADER: Shader = preload("res://scenes/enemies/enemy_bar.gdshader")
## Meters from the middle to the end of the bar, and how thick it is.
const ELITE_HALF: float = 0.8
const COMMON_HALF: float = 0.45
const COMMON_THICK: float = 0.66
## Room around the bar for the glow and for the sparks that go up.
const ROOM: Vector2 = Vector2(0.2, 0.8)
## The burning point flares for a moment with each blow.
const FLARE: float = 0.4
const LOST_WAIT: float = 0.35
const LOST_SPEED: float = 0.7
## Seconds without a wound until the bar of a common one is gone, and how long it takes to fade.
const STAYS: float = 4.0
const FADES: float = 0.5

var _material: ShaderMaterial = ShaderMaterial.new()
var _is_elite: bool
var _part: float = 1.0
var _lost: float = 1.0
var _calm: float = 0.0


func _init(is_elite: bool = true) -> void:
	_is_elite = is_elite
	var quad: QuadMesh = QuadMesh.new()
	var half: float = ELITE_HALF if is_elite else COMMON_HALF
	quad.size = Vector2(half * 2.0 + ROOM.x, ROOM.y)
	mesh = quad
	_material.shader = SHADER
	# Or the leaves and the mist behind it would be drawn over it.
	_material.render_priority = 10
	_material.set_shader_parameter(&"size", quad.size)
	_material.set_shader_parameter(&"half_width", half)
	_material.set_shader_parameter(&"thick", 1.0 if is_elite else COMMON_THICK)
	_material.set_shader_parameter(&"luck", randf())
	_material.set_shader_parameter(&"is_elite", is_elite)
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_process(false)


func follow(health: HealthComponent) -> void:
	_part = float(health.health) / health.max_health
	_lost = _part
	visible = _is_elite and _part > 0.0
	_paint()
	health.changed.connect(_show)


## The level of a wild enemy, in the color of its rarity.
func tell(level: int, rank: int) -> void:
	var label: Label3D = Label3D.new()
	label.text = tr(&"LEVEL_SHORT") % level if rank == MobRank.COMMON else "%s  ·  %s" % [tr(&"LEVEL_SHORT") % level, tr(MobRank.NAMES[rank])]
	label.font = ThemeDB.get_project_theme().get_font(&"font", &"HudHeading")
	label.font_size = 40
	label.outline_size = 12
	label.pixel_size = 0.0042
	label.modulate = MobRank.COLORS[rank].lerp(Color.WHITE, 0.25)
	label.outline_modulate = Color(0.02, 0.02, 0.03, 0.85)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.render_priority = 11
	label.outline_render_priority = 10
	label.position.y = 0.2
	add_child(label)


func _show(health: int, max_health: int) -> void:
	var now: float = float(health) / max_health
	if now < _part:
		_calm = 0.0
	_part = now
	_lost = maxf(_lost, now)
	visible = health > 0 and (_is_elite or (now < 1.0 and _calm < STAYS))
	set_process(visible)
	_paint()


func _process(delta: float) -> void:
	_calm += delta
	if _calm > LOST_WAIT:
		_lost = move_toward(_lost, _part, LOST_SPEED * delta)
	if not _is_elite and _calm >= STAYS:
		visible = false
	if not visible or (_is_elite and _calm > maxf(LOST_WAIT, FLARE) and _lost <= _part):
		set_process(false)
	_paint()


func _paint() -> void:
	_material.set_shader_parameter(&"amount", _part)
	_material.set_shader_parameter(&"lost", _lost)
	_material.set_shader_parameter(&"struck", clampf(1.0 - _calm / FLARE, 0.0, 1.0) if _part < 1.0 else 0.0)
	_material.set_shader_parameter(&"seen", 1.0 if _is_elite else clampf((STAYS - _calm) / FADES, 0.0, 1.0))
