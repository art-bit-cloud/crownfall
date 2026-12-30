class_name FighterRite
extends Rite
## What the abilities of the Lutador share: the gold of his blows and rings that run on the floor.

const WHO: StringName = &"fighter"
const GOLD: Color = Color(1.0, 0.72, 0.30)


func is_going() -> bool:
	return is_instance_valid(player) and player.state == Player.State.ATTACK and player.is_using(attack)


## A thin ring of light that opens on the ground.
func ring(where: Vector3, radius: float, seconds: float, color: Color = GOLD) -> void:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.albedo_color = Color(color, 0.8)
	var shape: TorusMesh = TorusMesh.new()
	shape.inner_radius = 0.965
	shape.outer_radius = 1.0
	shape.rings = 64
	shape.ring_segments = 6
	var circle: MeshInstance3D = MeshInstance3D.new()
	circle.mesh = shape
	circle.material_override = paint
	circle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	effects.add_child(circle)
	circle.global_position = effects.ground(where) + Vector3.UP * 0.12
	circle.scale = Vector3(0.2, 1.0, 0.2)
	var tween: Tween = circle.create_tween().set_parallel()
	tween.tween_property(circle, ^"scale", Vector3(radius, 1.0, radius), seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(paint, ^"albedo_color:a", 0.0, seconds).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(circle.queue_free)
