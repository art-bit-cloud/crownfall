class_name SoulMark
extends Node3D
## The soul of an enemy already belongs to the scythe: a small one turns over the head until the Colheita, or until the time is over.

const TICKS: int = 540
const GROUP: StringName = &"soul_marks"

var enemy: Enemy
var _ticks: int = 0
var _material: ShaderMaterial
var _scythe: Node3D
var _smoke: CPUParticles3D


static func put(on: Enemy, effects: Effects) -> void:
	var known: SoulMark = of(on)
	if known != null:
		known._ticks = 0
		return
	var mark: SoulMark = SoulMark.new()
	mark.enemy = on
	effects.add_child(mark)


static func of(who: Enemy) -> SoulMark:
	for node: Node in who.get_tree().get_nodes_in_group(GROUP):
		if (node as SoulMark).enemy == who:
			return node as SoulMark
	return null


func _ready() -> void:
	add_to_group(GROUP)
	_material = ReaperRite.paint(2.2, enemy.global_position.y)
	_scythe = ReaperRite.ghost(0.42, _material)
	add_child(_scythe)
	_scythe.position = Vector3(0.0, 0.16, 0.24)
	_smoke = Vfx.soul_tail(Settings.amount(6))
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(0.42, 0.14, 0.85, 0.22))
	ramp.set_color(1, Color(0.12, 0.02, 0.3, 0.0))
	_smoke.color_ramp = ramp
	_smoke.scale_amount_min = 0.12
	_smoke.scale_amount_max = 0.22
	add_child(_smoke)
	_follow()


func _process(delta: float) -> void:
	if not is_instance_valid(enemy) or not enemy.is_alive():
		queue_free()
		return
	_follow()
	rotation.y += delta * 2.6


func _physics_process(_delta: float) -> void:
	_ticks += 1
	_material.set_shader_parameter(&"progress", clampf((_ticks - TICKS + 40) / 40.0, 0.0, 1.0))
	if _ticks > TICKS:
		queue_free()


func _follow() -> void:
	global_position = enemy.global_position + Vector3.UP * (enemy.data.height + 0.55)
