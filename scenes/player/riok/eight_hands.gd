class_name EightHands
extends RiokRite
## Oito Maos: he stops praying, the ring lights up and eight giant hands crush the ground ahead. They close every breach there, and for
## some seconds each ally that would fall is held once by one of them.

const WARD: BuffData = preload("res://data/buffs/held_hand.tres")
const HANDS: Array[String] = ["high_r", "low_r", "high_l", "low_l", "high_r", "low_r", "high_l", "low_l"]
const AHEAD: float = 2.6
const SIZE: float = 3.6
const HIGH: float = 5.6
const COME: int = 12
const FALL: int = 9
const PRESS: int = 26
const GO: int = 22
## How long the hand that holds somebody is seen, and the time that he has to leave.
const CATCH: int = 70
const SAFE: int = 60
const HELP: float = 0.10

var _hit: int = 0
var _middle: Vector3
var _arms: Array[RiokArm] = []
var _floors: Array[Vector3] = []
var _outs: Array[Vector3] = []
var _lamp: OmniLight3D
var _glow: MeshInstance3D
## The hands that hold somebody: [arm, hero, since].
var _catches: Array[Array] = []
var _held: Array[Player] = []


func _open(_spot: Vector3) -> void:
	_hit = maxi(attack.startup_ticks - attack.rite_from, COME + FALL + 4)
	_middle = effects.ground(player.global_position + way * AHEAD)
	_lamp = OmniLight3D.new()
	_lamp.light_color = HALO
	_lamp.omni_range = 9.0
	_lamp.light_energy = 0.0
	add_child(_lamp)
	_glow = corona(_halo(), 0.6, 0.0, HALO, 0.55)
	look_up(_hit)
	effects.play_at(&"riok_rise", player.global_position + Vector3.UP * 2.0)


func _tick() -> void:
	if not is_instance_valid(player) or (ticks < _hit and is_broken()):
		queue_free()
		return
	var lit: float = smoothstep(0.0, 1.0, float(ticks) / _hit) * clampf(1.0 - float(ticks - _hit - PRESS) / 40.0, 0.0, 1.0)
	_lamp.global_position = _halo()
	_lamp.light_energy = 3.0 * lit
	_glow.global_position = _halo()
	_glow.scale = Vector3.ONE * maxf(1.55 * lit * (1.0 + 0.05 * sin(ticks * 0.4)), 0.01)
	if ticks == COME:
		_appear()
	for i: int in _arms.size():
		_arms[i].go(_over(i))
	if ticks == _hit:
		_crush()
	if ticks == _hit + PRESS + GO:
		for arm: RiokArm in _arms:
			arm.queue_free()
		_arms.clear()
	_follow_catches()
	if ticks > _hit + WARD.ticks + CATCH and _catches.is_empty():
		queue_free()


func _halo() -> Vector3:
	return player.visual.bone_point(&"halo")


func _appear() -> void:
	for i: int in HANDS.size():
		var out: Vector3 = way.rotated(Vector3.UP, TAU * (i + 0.5) / HANDS.size())
		var far: float = attack.radius * (0.52 if i % 2 == 0 else 0.80)
		_outs.append(out)
		_floors.append(effects.ground(_middle + out * far + Vector3.UP, 12.0))
		var arm: RiokArm = RiokArm.make(HANDS[i])
		add_child(arm)
		_arms.append(arm)


## Each one comes from above and from outside, falls a little after the one before it, and lies on the ground with the palm down.
func _over(i: int) -> RiokArm.Pose:
	var late: int = i % 4 - 3
	var out: Vector3 = _outs[i]
	var down: float = pow(clampf(float(ticks - _hit - late + FALL) / FALL, 0.0, 1.0), 2.6)
	down = 1.0 if ticks >= _hit else down
	var born: float = smoothstep(0.0, 1.0, float(ticks - COME) / 14.0)
	var gone: float = smoothstep(0.0, 1.0, float(ticks - _hit - PRESS) / GO)
	var pose: RiokArm.Pose = RiokArm.Pose.new()
	pose.size = SIZE * maxf(born * (1.0 - gone), 0.02)
	var raised: Vector3 = _floors[i] + Vector3.UP * (HIGH + 0.25 * sin(ticks * 0.12 + i)) + out * 1.4
	pose.wrist = raised.lerp(_floors[i] + Vector3.UP * 0.20 * SIZE * 0.5 + out * 0.3, down) + Vector3.DOWN * gone * 0.6
	pose.shoulder = pose.wrist + out * lerpf(1.1, 1.5, down) * SIZE * 0.4 + Vector3.UP * lerpf(0.42, 0.52, down) * SIZE
	pose.fingers = (-out).lerp(Vector3.UP, 0.75 * (1.0 - down)) + Vector3.DOWN * 0.10 * down
	pose.palm = Vector3.DOWN.lerp(-out, 0.6 * (1.0 - down))
	pose.bend = out + Vector3.UP
	return pose


func _crush() -> void:
	effects.play_at(&"riok_crush", _middle)
	effects.quake(_middle, attack.radius * 0.8, &"", HALO)
	effects.scars.break_at(_middle, attack.radius * 0.62, 1.8)
	effects.lamp(_middle + Vector3.UP * 1.5, HALO, 6.0, 15.0, 0.6)
	effects.shake(0.75)
	shock(_middle, attack.radius * 1.25, 0.55, HALO, EMBER)
	for where: Vector3 in _floors:
		effects.dust(where, Vector3.UP, 8)
	burst(_middle + Vector3.UP * 0.4, 1.5, 46, HALO)
	strike(_middle, attack.radius, attack, [], way)
	for ally: StatusComponent in player.status.allies_near(attack.reach):
		var hero: Player = ally.body() as Player
		if hero != null and ally.take(WARD, player.status):
			hero.health.held.connect(_on_held.bind(hero))


## Only once for each one: the ward ends a moment later.
func _on_held(hero: Player) -> void:
	if _held.has(hero):
		return
	_held.append(hero)
	hero.status.hurry(BuffData.Kind.WARD, SAFE)
	hero.heal(HELP)
	var arm: RiokArm = RiokArm.make("high_l")
	add_child(arm)
	_catches.append([arm, hero, ticks])
	effects.play_at(&"riok_catch", hero.global_position + Vector3.UP)
	effects.lamp(hero.global_position + Vector3.UP * 1.4, HALO, 4.0, 6.0, 0.5)
	puff(hero.global_position + Vector3.UP * 1.2 - hero.get_facing() * 0.9, 14)


## A great hand behind the back, which does not let him fall.
func _follow_catches() -> void:
	for i: int in range(_catches.size() - 1, -1, -1):
		var arm: RiokArm = _catches[i][0]
		var age: int = ticks - (_catches[i][2] as int)
		if not is_instance_valid(_catches[i][1]) or age > CATCH:
			arm.queue_free()
			_catches.remove_at(i)
			continue
		var hero: Player = _catches[i][1]
		var ahead: Vector3 = hero.get_facing()
		var there: float = smoothstep(0.0, 1.0, age / 8.0) * (1.0 - smoothstep(0.0, 1.0, float(age - CATCH + 16) / 16.0))
		var pose: RiokArm.Pose = RiokArm.Pose.new()
		pose.size = maxf(2.4 * there, 0.02)
		pose.wrist = hero.global_position + Vector3.UP * 0.62 - ahead * 0.62
		pose.shoulder = pose.wrist - ahead * 1.25 + Vector3.UP * 0.75
		pose.fingers = Vector3.UP + ahead * 0.25
		pose.palm = ahead
		pose.bend = ahead.cross(Vector3.UP)
		arm.go(pose)
