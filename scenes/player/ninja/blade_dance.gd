class_name BladeDance
extends NinjaRite
## Danca das Laminas: she is gone, stands whole beside one enemy, cuts it, is gone again, and so through the whole group.
## Then she is back where she began, holds still for a moment, and all of them are thrown away at once.

const LEAVES: int = 8
## Of each cut: the way of the blades, the tick in which they bite, and the pose that stays to be read.
const SWING: int = 6
const BITES: int = 5
const EACH: int = 17
const MOST: int = 5
## Cuts on somebody who is alone.
const ALONE: int = 3
const HOLDS: int = 18
const AFTER: int = 30
## Clip and the frame of it in which the blades are on the body.
const CUTS: Array[Array] = [[&"attack_1", 21.0, 0.55], [&"attack_4", 24.0, PI * 0.5], [&"attack_2", 21.0, -0.55], [&"attack_3", 23.0, 0.05]]
const BESIDE: float = 1.25

var _targets: Array[Enemy] = []
var _wounds: Array[Array] = []
var _light: AttackData
var _home: Vector3
var _cuts: int = 0
var _back_at: int = 0


func _open(_spot: Vector3) -> void:
	_home = player.global_position
	_choose()
	_cuts = _targets.size() if _targets.size() > 1 else ALONE if _targets.size() == 1 else 2
	_back_at = LEAVES + EACH * _cuts
	player.hold_blow(_back_at + HOLDS)
	player.visual.cut_in(attack.animation, 0.0, 9.0, LEAVES)
	# The cut itself only shoves: nobody may leave the place before she went through all of them.
	_light = attack.duplicate() as AttackData
	_light.damage = attack.damage * 0.22
	_light.knockback = 3.0
	_light.hit_stop = 3
	_light.poise = 0.0
	_light.stun_ticks = 150
	_light.is_starless = true


func _exit_tree() -> void:
	_forget_wounds()


func _tick() -> void:
	if not is_going():
		queue_free()
		return
	if ticks >= LEAVES and ticks < _back_at:
		var beat: int = (ticks - LEAVES) % EACH
		var index: int = (ticks - LEAVES) / EACH
		if beat == 0:
			_appear(index)
		elif beat == BITES:
			_bite(index)
		elif beat == SWING:
			var cut: Array = CUTS[index % CUTS.size()]
			player.visual.cut_in(cut[0], cut[1] + 2.0, cut[1] + 8.0, EACH - SWING)
	elif ticks == _back_at:
		_come_home()
	elif ticks == _back_at + HOLDS:
		player.visual.cut_in(attack.animation, 46.0, 76.0, AFTER)
		_open_the_cuts()
		queue_free()


## Nearest first, and from each one to the next that is nearest to it.
func _choose() -> void:
	var left: Array[Enemy] = []
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for enemy: Enemy in enemies(_home, attack.reach):
		if not enemy.is_over(_home) and HitQuery.is_clear(space, _home, enemy.global_position):
			left.append(enemy)
	var from: Vector3 = _home
	while not left.is_empty() and _targets.size() < MOST:
		left.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.distance_squared_to(from) < b.global_position.distance_squared_to(from))
		var next: Enemy = left.pop_front()
		_targets.append(next)
		from = next.global_position


func _target(index: int) -> Enemy:
	var enemy: Variant = _targets[index % _targets.size()] if not _targets.is_empty() else null
	return enemy as Enemy if is_instance_valid(enemy) else null


## Whole, beside it. The first time at its back, a little to one side so that who plays sees her, or as near to it as she fits.
func _appear(index: int) -> void:
	var enemy: Enemy = _target(index)
	var body: Vector3 = enemy.global_position if enemy != null else _home + way.rotated(Vector3.UP, 0.7 - 1.4 * index) * 3.2
	var wide: float = maxf(enemy.hurtbox.body_radius - 0.4, 0.0) if enemy != null else 0.0
	var side: Vector3 = -enemy.get_facing() if enemy != null else way
	side = Vector3(side.x, 0.0, side.z).normalized().rotated(Vector3.UP, TAU / 3.0 * (index / maxi(_targets.size(), 1)))
	var best: Vector3 = Vector3.INF
	var most: float = -1.0
	for angle: float in [0.75, -0.75, 0.0, 1.6, -1.6, 2.3, -2.3, PI] as Array[float]:
		var spot: Vector3 = body + side.rotated(Vector3.UP, angle) * (BESIDE + wide)
		if absf(angle) > 1.0 and best.is_finite():
			break
		var room: float = _room(spot, enemy)
		if room > most and player.fits_from(body, spot):
			most = room
			best = spot
	if best.is_finite():
		_jump(best, flat(best, body))
	var cut: Array = CUTS[index % CUTS.size()]
	player.visual.cut_in(cut[0], cut[1] - 9.0, cut[1] + 2.0, SWING)
	effects.play_at(&"swing", player.global_position, 1.1 + 0.07 * index)


## How far the others are: she stands where nobody hides her.
func _room(spot: Vector3, but: Enemy) -> float:
	var nearest: float = 3.0
	for index: int in _targets.size():
		var other: Enemy = _target(index)
		if other != null and other != but:
			nearest = minf(nearest, other.global_position.distance_to(spot))
	return nearest


func _bite(index: int) -> void:
	var ahead: Vector3 = player.get_facing()
	var lean: float = CUTS[index % CUTS.size()][2]
	effects.razor(player.global_position, ahead, 1.9, 140.0, index % 2 == 0, lean, player.hero.trail_color)
	var enemy: Enemy = _target(index)
	if enemy == null or not enemy.is_alive():
		return
	blow.clear()
	hurt(enemy, _light, ahead)
	if not enemy.is_alive():
		return
	# The way of the blade over the body, as it is seen by her.
	var across: Vector3 = ahead.cross(Vector3.UP).rotated(ahead, lean)
	var wound: MeshInstance3D = thread(-across * 0.75, across * 0.75, 0.016, Color(BLOOD.r * 1.6, BLOOD.g * 1.6, BLOOD.b * 1.6))
	enemy.add_child(wound)
	wound.global_transform = Transform3D(Basis.IDENTITY, enemy.global_position + Vector3.UP * enemy.data.height * 0.58)
	_wounds.append([enemy, wound, lean])


## Not there any more, and here. A thin line says from where.
func _jump(spot: Vector3, ahead: Vector3) -> void:
	var before: Vector3 = player.global_position
	effects.shadow_puff(before + Vector3.UP * 0.7, 8)
	player.appear_at(spot, ahead)
	player.visual.flash(Color(BLOOD, 0.35), 3, true)
	var line: MeshInstance3D = thread(Vector3.ZERO, spot - before, 0.02, Color(BLOOD.r * 1.8, BLOOD.g * 1.8, BLOOD.b * 1.8, 0.9))
	effects.add_child(line)
	line.global_transform = Transform3D(Basis.IDENTITY, before + Vector3.UP * 1.1)
	var tween: Tween = line.create_tween().set_parallel()
	for surface: int in 2:
		tween.tween_property((line.mesh as ImmediateMesh).surface_get_material(surface), ^"albedo_color:a", 0.0, 0.25)
	tween.chain().tween_callback(line.queue_free)


func _come_home() -> void:
	var middle: Vector3 = Vector3.ZERO
	var alive: int = 0
	for index: int in _targets.size():
		if _target(index) != null:
			middle += _target(index).global_position
			alive += 1
	_jump(_home, flat(_home, middle / alive) if alive > 0 else way)
	player.visual.cut_in(attack.animation, 39.0, 46.0, HOLDS)
	effects.dust(_home, -player.get_facing(), 8)
	effects.play(&"sword_sheathe")


## Each one opens as it was cut, and goes away from her.
func _open_the_cuts() -> void:
	effects.play(&"swing_heavy")
	for wound: Array in _wounds:
		if is_instance_valid(wound[0]) and (wound[0] as Enemy).is_alive():
			var enemy: Enemy = wound[0]
			effects.cleave(enemy.global_position + Vector3.UP * enemy.data.height * 0.58, 3.0, wound[2], player.hero.trail_color)
	_forget_wounds()
	blow.clear()
	if not _targets.is_empty():
		effects.shake(0.4)
	for index: int in _targets.size():
		var enemy: Enemy = _target(index)
		if enemy != null and enemy.is_alive():
			hurt(enemy, attack, flat(_home, enemy.global_position), enemy.global_position - enemy.get_facing())


func _forget_wounds() -> void:
	for wound: Array in _wounds:
		if is_instance_valid(wound[1]):
			(wound[1] as Node).queue_free()
	_wounds.clear()
