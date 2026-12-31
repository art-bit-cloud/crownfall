class_name BreachMark
extends Node3D
## How the breach of one enemy is seen and heard: a crack of white light in the body and a broken crown over the head. The boss has the
## crown beside its health bar.

const CROWN_SHADER: Shader = preload("res://scenes/group/breach_mark.gdshader")
const FISSURE_SHADER: Shader = preload("res://scenes/group/fissure.gdshader")
const CROWN: Texture2D = preload("res://assets/ui/group/crown_broken.svg")
const LIGHT: Color = Color(0.80, 0.90, 1.0)
const CROWN_SIZE: float = 0.66
## The light of the crack while it waits.
const CALM: float = 0.55

var _enemy: Enemy
var _crown: MeshInstance3D
var _crack: MeshInstance3D
var _crown_paint: ShaderMaterial
var _crack_paint: ShaderMaterial
var _seen: float = 0.0
var _pulse: float = 0.0
var _opening: float = 0.0
var _high: float = 0.0


func _init(enemy: Enemy) -> void:
	name = "BreachMark"
	_enemy = enemy
	hide()


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_enemy.breach.opened.connect(_on_opened)
	_enemy.breach.closed.connect(_on_closed)


## Made only for who is opened: most of the enemies never are.
func _make() -> void:
	_crack_paint = ShaderMaterial.new()
	_crack_paint.shader = FISSURE_SHADER
	_crack_paint.set_shader_parameter(&"seed", randf())
	_crack_paint.set_shader_parameter(&"ahead", _enemy.hurtbox.body_radius + 0.15)
	_crack = _card(_crack_paint, Vector2(0.62, 0.72) * _enemy.data.height)
	if _enemy is King:
		return
	_crown_paint = ShaderMaterial.new()
	_crown_paint.shader = CROWN_SHADER
	_crown_paint.render_priority = 10
	_crown_paint.set_shader_parameter(&"crown", CROWN)
	_crown = _card(_crown_paint, Vector2.ONE)


func _card(paint: ShaderMaterial, size: Vector2) -> MeshInstance3D:
	var card: MeshInstance3D = MeshInstance3D.new()
	card.mesh = QuadMesh.new()
	card.material_override = paint
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.extra_cull_margin = 1.0
	card.scale = Vector3(size.x, size.y, 1.0)
	add_child(card)
	return card


func _on_opened(is_new: bool) -> void:
	if _crack == null:
		_make()
	_pulse = 1.0
	if not is_new:
		return
	show()
	_seen = 1.0
	_opening = 0.0
	_high = _wanted_height()
	_place()
	var middle: Vector3 = _enemy.breast()
	_enemy.effects.play_at(&"breach_open", middle)
	_enemy.effects.lamp(middle + Vector3.UP * 0.4, LIGHT, 2.0, 4.0, 0.25)
	var chips: ShardBurst = ShardBurst.new(ShardBurst.splinters(Settings.amount(14), Vector3(0.25, 0.5, 0.25), 0.16), Vector3.ZERO, 0.5, 3.4, 9.0, LIGHT, false)
	_enemy.effects.add_child(chips)
	chips.global_position = middle


func _on_closed(is_duo: bool, by: StatusComponent) -> void:
	hide()
	_seen = 0.0
	var middle: Vector3 = _enemy.breast()
	BreachBurst.show_at(_enemy.effects, middle, _enemy.data.height, _enemy.hurtbox.body_radius, is_duo)
	if not is_duo:
		return
	for ally: StatusComponent in [_enemy.breach.author, by]:
		if is_instance_valid(ally):
			BreachBurst.link(_enemy.effects, ally.body().global_position + Vector3.UP * 1.3, middle)


func _process(delta: float) -> void:
	if not visible:
		return
	_seen = 1.0 if _enemy.breach.is_open() else move_toward(_seen, 0.0, delta * 4.0)
	if _seen <= 0.0:
		hide()
		return
	_opening = minf(_opening + delta / 0.16, 1.0)
	_pulse = move_toward(_pulse, 0.0, delta * 3.5)
	_place()
	var part: float = _enemy.breach.part()
	# In the last second it calls.
	var hurry: float = (0.5 + 0.5 * sin(part * _enemy.breach.total / 60.0 * 14.0)) * 0.35 if part < 0.2 else 0.0
	_crack_paint.set_shader_parameter(&"open_part", 1.0 - pow(1.0 - _opening, 3.0))
	_crack_paint.set_shader_parameter(&"burst", _pulse * 0.35)
	_crack_paint.set_shader_parameter(&"light", (CALM + _pulse * 1.2 + hurry) * _seen * Settings.effects_power)
	if _crown != null:
		_crown_paint.set_shader_parameter(&"part", part)
		_crown_paint.set_shader_parameter(&"pulse", _pulse + hurry)
		_crown_paint.set_shader_parameter(&"seen", _seen)
		_crown.scale = Vector3.ONE * CROWN_SIZE * (1.0 + _pulse * 0.45)


func _wanted_height() -> float:
	if _enemy.state in [Enemy.State.DOWN, Enemy.State.DEAD]:
		return 1.15
	return _enemy.data.height + (0.95 if _enemy.data.is_elite else 0.55)


func _place() -> void:
	var feet: Vector3 = _enemy.get_global_transform_interpolated().origin
	_high = lerpf(_high, _wanted_height(), 0.15)
	_crack.global_position = _enemy.breast() + Vector3.UP * 0.05
	if _crown != null:
		_crown.global_position = feet + Vector3.UP * _high
