class_name VharogZone
extends Node3D
## Poison on the floor, with a clock of its own. It never hurts by frame: each pulse asks the master once for each victim.

const PULSE_TICKS: int = 30
const GROW_TICKS: int = 14
const FADE_TICKS: int = 30
const GROUP: StringName = &"vharog_zones"

var radius: float = 1.4
var life_ticks: int = 300
var damage: int = 20

var _master: VharogStage
var _sheet: StringName
var _ticks: int = 0
var _material: ShaderMaterial = ShaderMaterial.new()


func setup(master: VharogStage, p_radius: float, p_life: int, p_damage: int, sheet: StringName) -> void:
	_master = master
	radius = p_radius
	life_ticks = p_life
	damage = p_damage
	_sheet = sheet


func _ready() -> void:
	add_to_group(GROUP)
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	_material.shader = preload("res://scenes/enemies/vharog/vharog_pool.gdshader")
	_material.set_shader_parameter(&"share", 0.05)
	plane.material = _material
	var floor_mark: MeshInstance3D = MeshInstance3D.new()
	floor_mark.mesh = plane
	floor_mark.position.y = 0.035
	floor_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_mark)
	_master.loop(_sheet, global_position, radius * 2.35, self, 0.22)


func _physics_process(_delta: float) -> void:
	if HitStop.is_active():
		return
	_ticks += 1
	_material.set_shader_parameter(&"share", smoothstep(0.0, 1.0, minf(float(_ticks) / GROW_TICKS, 1.0)))
	_material.set_shader_parameter(&"pulse", maxf(0.0, 1.0 - float(_ticks % PULSE_TICKS) / 9.0))
	var left: int = life_ticks - _ticks
	_material.set_shader_parameter(&"strength", clampf(float(left) / FADE_TICKS, 0.0, 1.0))
	if left <= 0:
		queue_free()
		return
	if _ticks >= GROW_TICKS and _ticks % PULSE_TICKS == 0 and left > FADE_TICKS / 2:
		for victim: Hurtbox in _master.victims(global_position):
			var away: Vector3 = victim.global_position - global_position
			if Vector2(away.x, away.z).length() <= radius and absf(away.y) < 1.0:
				_master.poison(victim, damage)
