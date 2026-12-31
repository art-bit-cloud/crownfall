class_name HalfMoon
extends NinjaRite
## Meia-Lua: a curved blade goes and comes back to the hand. It leaves a red crescent on the first one that it cuts,
## and while that shines the same key takes her to the back of that enemy.

const BLADE: PackedScene = preload("res://assets/gear/half_moon.glb")
const GOES: int = 22
const WIDE: float = 0.95
const RETURNS: float = 26.0
const LASTS: int = 270
const HIGH: float = 1.15

var marked: Enemy
var _blade: Node3D
var _crescent: Node3D
var _from: Vector3
## Who flies: the blade climbs to it.
var _high: Enemy
var _has_turned: bool = false
var _is_home: bool = false
var _marked_at: int = 0


func _open(_spot: Vector3) -> void:
	_from = player.global_position + Vector3.UP * HIGH
	if is_instance_valid(player._target) and player._target.is_over(player.global_position):
		_high = player._target
	_blade = BLADE.instantiate() as Node3D
	add_child(_blade)
	_blade.global_position = _from + way * 0.7
	effects.play_at(&"swing_heavy", _from, 1.35)


func _exit_tree() -> void:
	if is_instance_valid(player) and marked != null and player.second_rite == self:
		player.second_rite = null
		player.close_second()


func _tick() -> void:
	if not is_instance_valid(player):
		queue_free()
		return
	if not _is_home:
		_fly()
	if marked != null:
		_shine()
	elif _is_home:
		queue_free()


func _fly() -> void:
	var before: Vector3 = _blade.global_position
	var next: Vector3
	if ticks <= GOES:
		var share: float = float(ticks) / GOES
		var out: float = 1.0 - pow(1.0 - share, 1.8)
		var ahead: Vector3 = way
		var far: float = attack.reach
		if is_instance_valid(_high) and _high.is_alive():
			ahead = (_high.heart() - _from).normalized()
			far = _high.heart().distance_to(_from) + 0.8
		next = _from + ahead * lerpf(0.7, far, out) + way.cross(Vector3.UP) * sin(share * PI) * 0.9
		if not HitQuery.is_clear(get_world_3d().direct_space_state, before - Vector3.UP * HIGH, next - Vector3.UP * HIGH):
			effects.play_at(&"hit_wall", before)
			ticks = GOES
			next = before
	else:
		# On the way back it only cuts who was not cut yet: nobody turns, so the back of the marked one stays where it was.
		_has_turned = true
		var home: Vector3 = player.global_position + Vector3.UP * HIGH
		next = before.move_toward(home, RETURNS * minf((ticks - GOES) / 8.0, 1.0) / 60.0)
		if next.distance_to(home) < 0.7 or ticks > GOES + 120:
			_is_home = true
			_blade.visible = false
			effects.play_at(&"sword_draw", home, 1.4)
			effects.glow(WHO, home, 0.8, 0.12)
			return
	_blade.global_position = next
	_blade.rotation = Vector3(0.16, ticks * 0.72, 0.0)
	if ticks % 2 == 0 and before.distance_to(next) > 0.02:
		_trail(before, next)
	for enemy: Enemy in enemies(next - Vector3.UP * HIGH, WIDE + 2.0):
		var gap: Vector3 = enemy.global_position - next
		if enemy.is_over(player.global_position):
			gap = enemy.heart() - next
		else:
			gap.y = 0.0
		if gap.length() > WIDE + maxf(enemy.hurtbox.body_radius - 0.4, 0.0) or blow.has(enemy.hurtbox):
			continue
		blow.append(enemy.hurtbox)
		player.strike_from(enemy.hurtbox, attack, (next - before).normalized() if next.distance_to(before) > 0.01 else way, before - Vector3.UP * HIGH, blow.size() - 1)
		if marked == null and not _has_turned and enemy.is_alive():
			_mark(enemy)


func _trail(before: Vector3, next: Vector3) -> void:
	var line: MeshInstance3D = thread(Vector3.ZERO, (next - before) * 3.0, 0.10, Color(BLOOD.r * 1.6, BLOOD.g * 1.6, BLOOD.b * 1.6, 0.8))
	add_child(line)
	line.global_transform = Transform3D(Basis.IDENTITY, before - (next - before))
	var tween: Tween = line.create_tween()
	tween.tween_property((line.mesh as ImmediateMesh).surface_get_material(0), ^"albedo_color:a", 0.0, 0.22)
	tween.parallel().tween_property((line.mesh as ImmediateMesh).surface_get_material(1), ^"albedo_color:a", 0.0, 0.22)
	tween.tween_callback(line.queue_free)


func _mark(enemy: Enemy) -> void:
	marked = enemy
	_marked_at = ticks
	_crescent = BLADE.instantiate() as Node3D
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(BLOOD.r * 2.6, BLOOD.g * 2.6, BLOOD.b * 2.6)
	for mesh: Node in _crescent.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).material_override = paint
		(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_crescent)
	player.second_rite = self
	player.open_second(attack)


func _shine() -> void:
	var left: int = LASTS - (ticks - _marked_at)
	if not is_instance_valid(marked) or not marked.is_alive() or left <= 0 or player.second_rite != self:
		marked = marked if is_instance_valid(marked) else null
		if _crescent != null:
			_crescent.queue_free()
			_crescent = null
		if player.second_rite == self:
			player.second_rite = null
			player.close_second()
		if _is_home:
			queue_free()
		return
	_crescent.global_position = marked.global_position + Vector3.UP * (marked.data.height + 0.45)
	# Standing over the head, and it closes as the time goes.
	_crescent.rotation = Vector3(PI * 0.5, ticks * 0.05, 0.0)
	_crescent.scale = Vector3.ONE * lerpf(0.35, 0.8, float(left) / LASTS)
