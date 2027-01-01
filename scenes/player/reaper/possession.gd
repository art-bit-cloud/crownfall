class_name Possession
extends ReaperRite
## Possessao: he enters the body of the enemy, that rises and fights against him, and tears his way out of it. Everybody near is marked.
## The picture of the blow is a SoulBurst, that gathers while he is inside. The blow comes in the tick it always came.

const RISE: float = 1.25
const GHOSTS: int = 7
const GONE: int = 44

var _victim: Enemy
var _belly: Vector3
var _is_in: bool = false
var _is_held: bool = false
var _centre: Vector3
var _ghosts: Array[Node3D] = []
var _material: ShaderMaterial
var _burst_at: int = -1
var _picture: SoulBurst


func _open(_spot: Vector3) -> void:
	_victim = player._target if is_instance_valid(player._target) and player._target.is_alive() and player.far_to(player._target) <= attack.aim_range else null


func _exit_tree() -> void:
	if is_instance_valid(_picture):
		_picture.give_up()
	_free_victim()


func _tick() -> void:
	if _burst_at < 0 and not is_going():
		queue_free()
		return
	if ticks == attack.vanish_from:
		effects.haunt(player, way, attack.enters_in / 60.0, VIOLET)
	if ticks >= attack.vanish_from and ticks <= attack.vanish_from + attack.enters_in and (ticks - attack.vanish_from) % 4 == 0:
		effects.shade(player.visual, VIOLET, 0.5, 0.05)
	if ticks == attack.vanish_from + attack.enters_in:
		_enter()
	if _is_in and _burst_at < 0:
		_fight()
	if ticks == attack.startup_ticks:
		_burst()
	if _burst_at >= 0:
		_scatter(ticks - _burst_at)


func _enter() -> void:
	_is_in = true
	_centre = player.global_position
	effects.play(&"spin")
	if not is_instance_valid(_victim) or not _victim.is_alive():
		_victim = null
	else:
		_centre = _victim.global_position
	_picture = SoulBurst.gather(effects, effects.ground(_centre), attack.radius, (attack.startup_ticks - ticks) / 60.0, _way_of(0))
	if _victim == null:
		return
	effects.shadow_puff(_centre, 16)
	effects.glow(WHO, _centre + Vector3.UP, 2.2, 0.4)
	_victim.visual.flash(Color(0.16, 0.03, 0.34, 0.86), attack.startup_ticks - ticks + 2, true)
	if _victim.can_be_held():
		_belly = _victim.visual.bone_point(&"spine")
		_victim.hold()
		_is_held = true


## The body shakes harder and harder, with his smoke all around it.
func _fight() -> void:
	var share: float = clampf(float(ticks - attack.vanish_from - attack.enters_in) / maxi(attack.startup_ticks - attack.vanish_from - attack.enters_in, 1), 0.0, 1.0)
	if _is_held and is_instance_valid(_victim):
		var shake: Vector3 = Vector3(sin(ticks * 2.9), sin(ticks * 3.7) * 0.6, cos(ticks * 2.3)) * 0.10 * share * share
		_victim.carry(_belly + Vector3.UP * RISE * smoothstep(0.0, 0.7, share) + shake, -way, 0.12 * share)
	if ticks % 5 == 0:
		effects.shadow_puff(_centre + Vector3.UP * (0.3 + RISE * share), 6)
	if ticks % 9 == 0:
		effects.shake(0.05 + 0.14 * share)
		effects.glow(WHO, _centre + Vector3.UP * (1.0 + RISE * share), 0.8 + 1.8 * share, 0.18)


func _free_victim() -> void:
	if _is_held and is_instance_valid(_victim) and _victim.state == Enemy.State.HELD:
		_victim.let_go()
	_is_held = false


func _burst() -> void:
	_burst_at = ticks
	if is_instance_valid(_victim):
		effects.shade(_victim.visual, VIOLET, 0.9, 0.0)
	effects.play_at(&"king_slam", _centre)
	if is_instance_valid(_picture):
		_picture.open(effects.ground(_centre))
	effects.shake(0.8)
	# The one he was in goes first. Held, it is thrown by the blow.
	if is_instance_valid(_victim) and _victim.is_alive():
		reap(_victim, attack, flat(player.global_position, _victim.global_position), true)
	_is_held = _is_held and is_instance_valid(_victim) and _victim.state == Enemy.State.HELD
	_free_victim()
	for enemy: Enemy in enemies(_centre, attack.radius + 1.0):
		if enemy.global_position.distance_to(_centre) <= attack.radius + maxf(enemy.hurtbox.body_radius - 0.4, 0.0):
			reap(enemy, attack, flat(_centre, enemy.global_position), true)
	_material = SoulBurst.ghost_paint()
	for i: int in GHOSTS:
		var scythe: Node3D = ghost(1.5, _material)
		add_child(scythe)
		_ghosts.append(scythe)
	_scatter(0)


func _way_of(which: int) -> Vector3:
	return way.rotated(Vector3.UP, TAU * (which + 0.5) / GHOSTS)


## Seven scythes leave the wound at once, from inside to outside.
func _scatter(after: int) -> void:
	var out: float = 1.0 - pow(1.0 - clampf(after / 16.0, 0.0, 1.0), 2.6)
	for i: int in _ghosts.size():
		var facing: Vector3 = _way_of(i)
		_ghosts[i].global_basis = Basis.looking_at(facing) * Basis(Vector3.RIGHT, lerpf(1.25, -0.12, out)) * Basis.from_scale(Vector3.ONE * lerpf(0.7, 1.55, out))
		_ghosts[i].global_position = _centre + facing * lerpf(0.1, attack.radius - 2.4, out) + Vector3.UP * lerpf(0.6, 1.5, out)
	_material.set_shader_parameter(&"progress", clampf((after - 14.0) / (GONE - 14.0), 0.0, 1.0))
	if after >= GONE:
		queue_free()
