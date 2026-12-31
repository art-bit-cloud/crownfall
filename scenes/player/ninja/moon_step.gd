class_name MoonStep
extends NinjaRite
## The second part of the Meia-Lua: she is not there any more, she is at the back of the marked one, already falling on it.

const GOES: int = 3

var _victim: Enemy


func _open(_spot: Vector3) -> void:
	var moon: HalfMoon = player.second_rite as HalfMoon if is_instance_valid(player.second_rite) else null
	if moon != null and is_instance_valid(moon.marked) and moon.marked.is_alive():
		_victim = moon.marked
	player.second_rite = null
	effects.shadow_puff(player.global_position + Vector3.UP * 0.5, 9)
	effects.play(&"dodge")


func _tick() -> void:
	if not is_going():
		queue_free()
		return
	if ticks == GOES and is_instance_valid(_victim) and _victim.is_alive() and not _is_high():
		_arrive()
	if ticks == attack.startup_ticks and _is_high():
		# Nobody stands up there: the crescent itself opens the cut.
		way = flat(player.global_position, _victim.global_position)
		player.turn_at_once(way)
		effects.cleave(_victim.heart(), 4.2, PI * 0.5, player.hero.trail_color)
		effects.glow(WHO, _victim.heart(), 1.8, 0.2)
		hurt(_victim, attack, way, _victim.global_position - _victim.get_facing())
		queue_free()
	elif ticks == attack.startup_ticks:
		var middle: Vector3 = player.global_position + way * 1.2 + Vector3.UP * 1.1
		effects.cleave(middle, 3.4, PI * 0.5, player.hero.trail_color)
		effects.razor(player.global_position, way, 2.1, 150.0, true, PI * 0.5, player.hero.trail_color)
		for target: Hurtbox in HitQuery.find(get_world_3d().direct_space_state, player.global_position, way, attack.radius, attack.arc_deg, HitQuery.ENEMY_HURTBOX_MASK):
			hurt(target.owner as Enemy, attack, way)
		queue_free()


func _is_high() -> bool:
	return is_instance_valid(_victim) and _victim.is_alive() and _victim.is_over(player.global_position)


## The nearest place to its back where she fits.
func _arrive() -> void:
	var back: Vector3 = -_victim.get_facing()
	back.y = 0.0
	back = back.normalized()
	var far: float = 1.25 + maxf(_victim.hurtbox.body_radius - 0.4, 0.0)
	for angle: float in [0.0, 0.5, -0.5, 1.0, -1.0] as Array[float]:
		var spot: Vector3 = _victim.global_position + back.rotated(Vector3.UP, angle) * far
		if not player.fits_from(_victim.global_position, spot):
			continue
		way = flat(spot, _victim.global_position)
		player.appear_at(spot, way)
		player.visual.flash(Color(BLOOD, 0.8), 6, true)
		effects.glow(WHO, spot + Vector3.UP, 1.6, 0.2)
		effects.shadow_puff(spot + Vector3.UP * 0.5, 7)
		return
	# No room behind it: she strikes from where she is.
	way = flat(player.global_position, _victim.global_position)
	player.turn_at_once(way)
