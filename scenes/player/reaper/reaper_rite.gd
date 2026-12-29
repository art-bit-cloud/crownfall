class_name ReaperRite
extends Rite
## What the abilities of the Ceifador share: the violet, the ghosts of his scythe and the mark on the souls.

const WHO: StringName = &"reaper"
const VIOLET: Color = Color(0.50, 0.18, 1.0)
const SCYTHE: PackedScene = preload("res://assets/gear/scythe.glb")

var blow: Array[Hurtbox] = []


## The scythe of the dead: it points to -Z with the edge down. The material dissolves it with "progress".
static func ghost(size: float, material: ShaderMaterial) -> Node3D:
	var scythe: Node3D = SCYTHE.instantiate() as Node3D
	scythe.scale = Vector3.ONE * size
	for mesh: Node in scythe.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).material_override = material
		(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(mesh as MeshInstance3D).extra_cull_margin = 2.0
	return scythe


static func paint(power: float, floor_y: float) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = Vfx.SHADE_SHADER
	material.set_shader_parameter(&"noise", Vfx.NOISE)
	material.set_shader_parameter(&"tint", VIOLET)
	material.set_shader_parameter(&"power", power * Settings.effects_power)
	material.set_shader_parameter(&"ground_y", floor_y)
	return material


## Damage, picture and sound of the blow on one enemy, and the mark on the soul when the blow leaves one.
func reap(enemy: Enemy, with: AttackData, push: Vector3, leaves_mark: bool) -> void:
	if not is_instance_valid(player) or not is_instance_valid(enemy) or blow.has(enemy.hurtbox):
		return
	blow.append(enemy.hurtbox)
	player.strike_from(enemy.hurtbox, with, push, player.global_position, blow.size() - 1)
	if leaves_mark and enemy.is_alive():
		SoulMark.put(enemy, effects)


## False when something stopped the hero in the middle of it.
func is_going() -> bool:
	return is_instance_valid(player) and player.state == Player.State.ATTACK


func flat(from: Vector3, to: Vector3) -> Vector3:
	var push: Vector3 = Vector3(to.x - from.x, 0.0, to.z - from.z)
	return push.normalized() if push.length() > 0.05 else way
