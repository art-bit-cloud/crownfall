class_name LastToll
extends BellRite
## Ultimo Toque: a great bell comes over the group. While it tolls nobody dies, and whoever had fallen stands up.

const WARD: BuffData = preload("res://data/buffs/ward.tres")
const SIZE: float = 5.6
const HIGH: float = 4.3
const STAND_UP: float = 0.4
const EVERY: int = 60
const LEAVE: int = 40

var _pivot: Node3D
var _paint: ShaderMaterial
var _middle: Vector3
var _toll: int = 0
var _swing: float = 0.0
var _flash: float = 0.0


func _open(_spot: Vector3) -> void:
	_middle = player.global_position
	# When the staff touches the ground.
	_toll = maxi(attack.startup_ticks - attack.rite_from, 1)
	_paint = paint(GHOST, 1.0)
	_pivot = Node3D.new()
	add_child(_pivot)
	var bell: Node3D = ghost(_paint)
	bell.scale = Vector3.ONE * SIZE
	_pivot.add_child(bell)
	_pivot.global_position = _middle + Vector3.UP * HIGH
	_pivot.rotation.y = ViewMath.facing_yaw(way)
	_paint.set_shader_parameter(&"there", 0.0)
	effects.play_at(&"last_rise", _middle)


func _tick() -> void:
	if ticks < _toll and (not is_instance_valid(player) or player.state != Player.State.ATTACK):
		# Somebody stopped her before the toll.
		queue_free()
		return
	var out: float = smoothstep(0.0, 1.0, float(ticks) / _toll)
	var last: int = _toll + WARD.ticks
	var over: float = clampf(float(ticks - last) / LEAVE, 0.0, 1.0)
	_paint.set_shader_parameter(&"there", (out if ticks <= _toll else lerpf(1.0, 0.50, clampf((ticks - _toll) / 50.0, 0.0, 1.0))) * (1.0 - over))
	_flash = maxf(_flash - 0.035, 0.0)
	_paint.set_shader_parameter(&"flash", _flash * _flash)
	# It goes back before the toll and then swings alone.
	if ticks < _toll:
		_swing = 0.55 * out
	else:
		_swing = 0.55 * cos((ticks - _toll) * TAU / (EVERY * 2.0)) * (1.0 - 0.6 * (ticks - _toll) / WARD.ticks)
	_pivot.basis = Basis(Vector3.UP, ViewMath.facing_yaw(way)) * Basis(Vector3.RIGHT, _swing)
	# After the toll it waits higher, so that it does not cover who is ahead of her.
	var rest: float = smoothstep(10.0, 80.0, float(ticks - _toll))
	_pivot.global_position = _middle + Vector3.UP * (HIGH + 2.2 * (1.0 - out) + 1.5 * rest + over * 1.2)
	if ticks == _toll:
		_strike_the_hour()
	elif ticks > _toll and ticks < last and (ticks - _toll) % EVERY == 0:
		_flash = 0.7
		effects.play_at(&"toll_soft", _middle + Vector3.UP * 3.0, 0.8)
		effects.lamp(_middle + Vector3.UP * 2.5, GOLD, 1.6, 8.0, 0.5)
	if ticks > last + LEAVE:
		queue_free()


func _strike_the_hour() -> void:
	_flash = 1.0
	effects.play_at(&"last_toll", _middle + Vector3.UP * 2.0)
	effects.quake(_middle + way * 0.6, 2.6, &"", GOLD)
	effects.lamp(_middle + Vector3.UP * 3.0, GOLD, 5.0, 14.0, 0.9)
	effects.shake(0.55)
	effects.arrival(_middle, 3.6, GOLD * 0.7)
	for fallen: StatusComponent in player.status.fallen_near(attack.radius):
		var hero: Player = fallen.body() as Player
		if hero == null:
			continue
		hero.rise_again(STAND_UP)
		LightThreads.coil(effects, hero, 6, 0.20, 0.7, GOLD, 2.0)
		MightFlight.pulse(effects, hero, GOLD, 1.0, 0.0)
	for ally: StatusComponent in player.status.allies_near(attack.radius):
		ally.take(WARD, player.status)
