class_name VeilRend
extends ReaperRite
## Rasga-Veu: he crosses the enemies as a shade, and the cut opens in all of them when he is already behind.

const WIDE: float = 1.5

var _from: Vector3
var _to: Vector3
var _has_left: bool = false


func _open(_spot: Vector3) -> void:
	_from = player.global_position


func _tick() -> void:
	if ticks > attack.startup_ticks + 50:
		queue_free()
	if not is_going() and ticks <= attack.startup_ticks:
		queue_free()
		return
	if ticks >= attack.vanish_from and ticks <= attack.vanish_until:
		if not _has_left:
			_has_left = true
			_from = player.global_position
			effects.haunt(player, way, (attack.vanish_until - attack.vanish_from) / 60.0, VIOLET)
		if (ticks - attack.vanish_from) % 3 == 0:
			effects.shade(player.visual, VIOLET, 0.6, 0.12)
	if ticks == attack.startup_ticks:
		_to = player.global_position
		_cut()


func _cut() -> void:
	_draw_wound()
	var line: Vector3 = _to - _from
	line.y = 0.0
	for enemy: Enemy in enemies((_from + _to) * 0.5, line.length() * 0.5 + 4.0):
		if enemy.is_over(_from):
			continue
		var offset: Vector3 = enemy.global_position - _from
		offset.y = 0.0
		var along: float = clampf(offset.dot(line) / maxf(line.length_squared(), 0.01), 0.0, 1.0)
		var body: float = maxf(enemy.hurtbox.body_radius - 0.4, 0.0)
		if (offset - line * along).length() <= WIDE + body or enemy.global_position.distance_to(_to) <= attack.radius + body:
			reap(enemy, attack, flat(enemy.global_position, _to), true)


## The veil stays open for a moment along his way: a long thin wound of light, with the night inside.
func _draw_wound() -> void:
	var ahead: Vector3 = flat(_from, _to)
	var side: Vector3 = ahead.cross(Vector3.UP)
	var drawn: ImmediateMesh = ImmediateMesh.new()
	for layer: int in 2:
		var paint_: StandardMaterial3D = Vfx._picture(null, layer == 0)
		paint_.albedo_color = Color(VIOLET.r * 1.5, VIOLET.g * 1.5, VIOLET.b * 1.5, 0.8) if layer == 0 else Color(0.01, 0.0, 0.02, 0.95)
		paint_.render_priority = layer
		for lean: Vector3 in [Vector3.UP, side] as Array[Vector3]:
			drawn.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, paint_)
			for i: int in 17:
				var share: float = i / 16.0
				var wide: float = (0.10 if layer == 0 else 0.075) * pow(sin(share * PI), 0.7)
				var at: Vector3 = _from.lerp(_to, share) - ahead * 0.6 + ahead * 1.2 * share + Vector3.UP * (1.15 + 0.10 * sin(share * PI))
				drawn.surface_add_vertex(at - lean * wide)
				drawn.surface_add_vertex(at + lean * wide)
			drawn.surface_end()
	var wound: MeshInstance3D = MeshInstance3D.new()
	wound.mesh = drawn
	wound.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wound)
	wound.global_transform = Transform3D.IDENTITY
	var tween: Tween = wound.create_tween()
	for layer: int in 2:
		tween.parallel().tween_property(drawn.surface_get_material(layer * 2), ^"albedo_color:a", 0.0, 0.30).set_delay(0.10)
		tween.parallel().tween_property(drawn.surface_get_material(layer * 2 + 1), ^"albedo_color:a", 0.0, 0.30).set_delay(0.10)
	tween.tween_callback(wound.queue_free)
	effects.shake(0.25)
