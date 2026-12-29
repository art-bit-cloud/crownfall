class_name NinjaRite
extends Rite
## What the abilities of the Ninja share: her red, and the thin cuts that wait on the bodies.

const WHO: StringName = &"ninja"
const BLOOD: Color = Color(1.0, 0.06, 0.10)

var blow: Array[Hurtbox] = []


func hurt(enemy: Enemy, with: AttackData, push: Vector3, from: Vector3 = Vector3.INF) -> void:
	if not is_instance_valid(player) or not is_instance_valid(enemy) or not enemy.is_alive() or blow.has(enemy.hurtbox):
		return
	blow.append(enemy.hurtbox)
	player.strike_from(enemy.hurtbox, with, push, from if from.is_finite() else player.global_position, blow.size() - 1)


func is_going() -> bool:
	return is_instance_valid(player) and player.state == Player.State.ATTACK


func flat(from: Vector3, to: Vector3) -> Vector3:
	var push: Vector3 = Vector3(to.x - from.x, 0.0, to.z - from.z)
	return push.normalized() if push.length() > 0.05 else way


## A thread of light with sharp ends, that faces whoever looks. It stays until somebody takes it away.
static func thread(from: Vector3, to: Vector3, wide: float, color: Color) -> MeshInstance3D:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_color = color
	var drawn: ImmediateMesh = ImmediateMesh.new()
	var ahead: Vector3 = (to - from).normalized()
	var side: Vector3 = ahead.cross(Vector3.UP).normalized() if absf(ahead.y) < 0.98 else Vector3.RIGHT
	for lean: Vector3 in [side, side.cross(ahead)] as Array[Vector3]:
		drawn.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, paint)
		for i: int in 9:
			var share: float = i / 8.0
			var at: Vector3 = from.lerp(to, share)
			var half: float = wide * sin(share * PI)
			drawn.surface_add_vertex(at - lean * half)
			drawn.surface_add_vertex(at + lean * half)
		drawn.surface_end()
	var line: MeshInstance3D = MeshInstance3D.new()
	line.mesh = drawn
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return line
