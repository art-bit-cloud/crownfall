class_name BuriedKing
extends Rite
## O Rei Enterrado: a colossal skeleton leaves the ground to the waist and breaks everything under its two hands.

const BODY: PackedScene = preload("res://assets/models/buried_king.glb")
const SIZE: float = 4.8
## Height of the model that stays at the level of the ground.
const WAIST: float = 1.04
## From the middle of the body to the hands when they fall.
const REACH: float = 3.5
const CLIP: StringName = &"smite"
const PACE: float = 1.35
## Degrees that the lens of the game opens.
const WIDER: float = 18.0
const RISE: int = 22
const IMPACT: int = 52
const LEAVE: int = 98
## The hands pass by the sky this long before they reach the ground.
const FROM_SKY: int = 9
## Before that, souls leave the raised hands and take who flies.
const SOULS: int = 24
const GONE: int = 142
## He comes from beside the target and looks a little to the camera.
const TURN: float = 1.9

var _model: Node3D
var _meshes: Array[MeshInstance3D] = []
var _anim: AnimationPlayer
var _home: Vector3
var _hands: Vector3
var _lamp: OmniLight3D
var _eye: Camera3D
var _lens: float = 0.0
var _struck: Array[Hurtbox] = []


func _open(spot: Vector3) -> void:
	# Who flies is caught on the way down of the hands, over the floor below it.
	var high: Dragon = player._target as Dragon if is_instance_valid(player._target) else null
	if high != null and high.is_over(player.global_position):
		spot = high.ahead_of(IMPACT - FROM_SKY)
	_hands = effects.ground(spot, 40.0)
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var facing: Vector3 = way.rotated(Vector3.UP, TURN)
	if not HitQuery.is_clear(space, _hands, _hands - facing * REACH):
		var other: Vector3 = way.rotated(Vector3.UP, -TURN)
		if HitQuery.is_clear(space, _hands, _hands - other * REACH):
			facing = other
	_home = effects.ground(_hands - facing * REACH)
	_home.y = _hands.y if absf(_home.y - _hands.y) > 1.0 else _home.y
	_model = BODY.instantiate() as Node3D
	add_child(_model)
	_model.scale = Vector3.ONE * SIZE
	_model.rotation.y = ViewMath.facing_yaw(facing)
	_model.global_position = _home + Vector3.DOWN * SIZE * 2.2
	_meshes = NecroPaint.dress(_model, 0.4, 0.06)
	NecroPaint.tell(_meshes, &"heat", 1.0)
	for mesh: MeshInstance3D in _meshes:
		mesh.extra_cull_margin = 6.0
	_anim = _model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_anim.play(CLIP)
	_lamp = OmniLight3D.new()
	_lamp.light_color = GREEN
	_lamp.omni_range = 11.0
	_lamp.light_energy = 0.0
	add_child(_lamp)
	_lamp.global_position = _home + facing * 1.6 + Vector3.UP * 1.0
	_eye = get_viewport().get_camera_3d()
	_lens = _eye.fov if _eye != null else 0.0
	effects.play_at(&"king_roar", _home, 0.72)
	effects.quake(_home, 3.2, &"gate_open", GREEN)


func _tick() -> void:
	var out: float = 1.0 - pow(1.0 - clampf(float(ticks) / RISE, 0.0, 1.0), 2.6)
	var under: float = smoothstep(0.0, 1.0, float(ticks - LEAVE) / (GONE - LEAVE))
	_model.global_position = _home + Vector3.DOWN * SIZE * (WAIST + 1.3 * (1.0 - out) + 0.9 * under)
	_anim.advance(PACE / 60.0)
	_open_lens(smoothstep(0.0, 1.0, float(ticks) / RISE) * (1.0 - smoothstep(0.0, 1.0, float(ticks - IMPACT - 14) / 40.0)))
	_lamp.light_energy = 1.6 * out * (1.0 - under)
	NecroPaint.tell(_meshes, &"dissolve", under)
	NecroPaint.tell(_meshes, &"heat", 1.0 if ticks < IMPACT else lerpf(1.0, 0.2, clampf((ticks - IMPACT) / 40.0, 0.0, 1.0)))
	if ticks < RISE and ticks % 5 == 0:
		effects.shake(0.10)
		effects.dust(_home + Vector3.FORWARD.rotated(Vector3.UP, ticks * 1.3) * 1.8, Vector3.UP, 6)
	if ticks >= IMPACT - SOULS and ticks < IMPACT - FROM_SKY and ticks % 3 == 0:
		_send_up()
	if ticks == IMPACT - FROM_SKY:
		effects.play_at(&"king_swing", _hands, 0.7)
		_take_from_the_sky()
	if ticks == IMPACT:
		_smash()
	if ticks == IMPACT + 9:
		_ring_of_bones()
	if ticks >= GONE:
		queue_free()


## The picture opens while he is up: he is too tall for it.
func _open_lens(share: float) -> void:
	if is_instance_valid(_eye):
		_eye.fov = _lens + WIDER * share


func _exit_tree() -> void:
	_open_lens(0.0)


## Who flies over the place where the hands will fall.
func _above() -> Array[Enemy]:
	return enemies(_hands, 14.0).filter(func(enemy: Enemy) -> bool:
		var off: Vector3 = (enemy.global_position - _hands) * Vector3(1.0, 0.0, 1.0)
		return enemy.is_over(_hands) and off.length() <= attack.radius)


func _send_up() -> void:
	for enemy: Enemy in _above():
		effects.soul_way(_home + Vector3.UP * 4.2 + way.rotated(Vector3.UP, ticks * 2.1) * 1.2, enemy, 1.8)


func _take_from_the_sky() -> void:
	if not is_instance_valid(player):
		return
	for enemy: Enemy in _above():
		effects.glow(HERO, enemy.heart(), 3.0, 0.35)
		player.strike_from(enemy.hurtbox, attack, way, _hands, _struck.size())
		_struck.append(enemy.hurtbox)


func _smash() -> void:
	effects.play_at(&"king_slam", _hands, 0.75)
	effects.quake(_hands, attack.radius * 0.75, &"brute_slam", GREEN)
	effects.card(HERO, &"ultimate", _hands, attack.radius * 2.1)
	effects.glow(HERO, _hands + Vector3.UP, 4.0, 0.5)
	effects.shake(0.75)
	strike(_hands, attack.radius, attack, _struck, way)


## The souls that were under the ground leave through the cracks.
func _ring_of_bones() -> void:
	for i: int in 5:
		var where: Vector3 = _hands + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 5.0 + 0.3) * attack.radius * 0.6
		effects.card(HERO, &"skill_4", effects.ground(where), 2.6)
	if is_instance_valid(player):
		effects.soul_way(_hands + Vector3.UP * 0.5, player, 1.2)
