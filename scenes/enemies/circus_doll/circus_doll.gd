class_name CircusDoll
extends Enemy
## A guest of the circus. It sits among the others, and when the hero turns his back it gets up and comes. While somebody looks it is only a
## doll again, in the pose it had. It does not bear that for long, though: watched from near, or struck, it goes on in front of everybody.

const PAINT: Shader = preload("res://scenes/areas/circus/circus_doll.gdshader")
const SKIN: Texture2D = preload("res://assets/models/circus/dummy_0.jpg")
const BUMPS: Texture2D = preload("res://assets/models/circus/dummy_2.png")
## How near the hero wakes it, and how long he has to look away.
const WAKES_AT: float = 11.0
const NERVE: int = 26
const RISE_UP: int = 58
## Metres in a second behind his back, and in front of his eyes.
const CREEP: float = 5.0
const LURCH: float = 2.7
const WALK_CLIP: float = 1.2
## Seconds that it stays still while it is looked at from near, and how long it goes on after that or after a blow.
const PATIENCE: float = 2.4
const NEAR: float = 9.0
## So far behind the hero, along the look, starts his back.
const BEHIND: float = -0.7
const LOOSE: float = 5.0
## The head bends to one side before it stops pretending.
const TELL: float = 0.7
const STOPS_AT: float = 1.5
## Behind a tent for this long and far from him, it is simply in another place.
const LOST_TICKS: int = 50
const BACK: float = 9.0

static var _paint: ShaderMaterial

var is_asleep: bool = true
## Farther once another one of its pack got up (HauntWalk).
var wakes_at: float = WAKES_AT
var is_seen: bool = false
var _is_waking: bool = false
var _unseen_ticks: int = 0
var _nerve: int = NERVE + randi() % 40
var _patience: float = PATIENCE + randf() * 1.4
var _loose: float = 0.0
var _stuck_ticks: int = 0
var _head: DollHead = DollHead.new()


func _ready() -> void:
	is_announced = false
	super()
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = PAINT
		_paint.set_shader_parameter(&"skin", SKIN)
		_paint.set_shader_parameter(&"bumps", BUMPS)
		# the bones turn this head
		_paint.set_shader_parameter(&"neck", Vector3(0.0, 1000.0, 0.0))
	for mesh: MeshInstance3D in visual.meshes():
		mesh.set_surface_override_material(0, _paint)
	visual.skeleton().add_child(_head)
	sit_down()


## Among the others again, as if nothing had happened.
func sit_down() -> void:
	is_asleep = true
	_is_waking = false
	_unseen_ticks = 0
	_loose = 0.0
	state = State.SPAWN
	_state_ticks = 0
	velocity = Vector3.ZERO
	visual.position.y = 0.0
	visual.play(&"sit", 0, 0.0)
	remove_from_group(&"enemies")


func _physics_process(delta: float) -> void:
	if HitStop.is_active():
		return
	if state in [State.DEAD, State.HELD, State.DOWN, State.RISE]:
		_head.goal = 0.0
		super(delta)
		return
	is_seen = _is_looked_at()
	_unseen_ticks = 0 if is_seen else _unseen_ticks + 1
	if is_asleep:
		_sleep()
	elif _is_waking:
		_get_up_slowly()
	elif state in [State.CHASE, State.WAIT] and _keeps_still(delta):
		_hold_pose(true)
		velocity = Vector3(0.0, velocity.y, 0.0) + (Vector3.ZERO if is_on_floor() else get_gravity() * delta)
		move_and_slide()
	else:
		_hold_pose(false)
		_watch()
		super(delta)


func _sleep() -> void:
	if is_seen or player.is_dead() or player.is_unseen():
		return
	if _unseen_ticks % 6 == 0:
		_watch()
	if _unseen_ticks > _nerve and global_position.distance_to(player.global_position) < wakes_at:
		is_asleep = false
		_is_waking = true
		_state_ticks = 0
		add_to_group(&"enemies")
		visual.play(&"wake", RISE_UP, 0.0)
		effects.play_at(&"doll_stir", global_position)


## Half way up it may also be caught.
func _get_up_slowly() -> void:
	_hold_pose(is_seen)
	if is_seen:
		return
	_state_ticks += 1
	_watch()
	if _state_ticks >= RISE_UP:
		_rouse()


func _rouse() -> void:
	is_asleep = false
	_is_waking = false
	add_to_group(&"enemies")
	_hold_pose(false)
	_change_state(State.CHASE)


## True while it pretends.
func _keeps_still(delta: float) -> bool:
	if _loose > 0.0:
		_loose -= delta
		return false
	_head.tilt = 0.0
	if not is_seen:
		return false
	if global_position.distance_to(player.global_position) < NEAR and not player.is_dead():
		_patience -= delta
		if _patience < TELL:
			_head.tilt = 0.55 * (1.0 - _patience / TELL)
		if _patience <= 0.0:
			_break_loose()
	return true


func _break_loose() -> void:
	_loose = LOOSE
	_patience = PATIENCE + randf() * 1.4
	effects.play_at(&"doll_stir", global_position, 1.2)


func _hold_pose(on: bool) -> void:
	visual.pause(on)


## Only what he really looks at: not what is behind a tent, and not what comes between the camera and his back. That one, the player sees.
func _is_looked_at() -> bool:
	var eye: Camera3D = get_viewport().get_camera_3d()
	if eye == null:
		return false
	var chest: Vector3 = global_position + Vector3.UP * 1.1
	if not eye.is_position_in_frustum(chest) and not eye.is_position_in_frustum(global_position + Vector3.UP * 1.7):
		return false
	var ahead: Vector3 = -eye.global_basis.z
	if (chest - player.global_position).dot(Vector3(ahead.x, 0.0, ahead.z).normalized()) < BEHIND:
		return false
	return HitQuery.is_clear(get_world_3d().direct_space_state, eye.global_position - Vector3.UP, chest - Vector3.UP)


func _watch() -> void:
	var way: Vector3 = player.global_position - global_position
	_head.goal = wrapf(ViewMath.facing_yaw(Vector3(way.x, 0.0, way.z).normalized()) - visual.rotation.y, -PI, PI) if Vector2(way.x, way.z).length() > 0.2 else 0.0


func _stand(blend: float) -> void:
	visual.play(&"idle", 0, blend)


## Nobody is warned by his own eyes, so it comes one or two at a time and is heard before the blow.
func _approach(delta: float) -> void:
	var offset: Vector3 = player.global_position - global_position
	offset.y = 0.0
	var distance: float = offset.length()
	if _has_nobody():
		_give_slot_back()
		_brake(delta, 20.0)
		_stand(0.25)
		return
	if has_lost_player():
		_search(delta)
		return
	var toward: Vector3 = offset / maxf(distance, 0.01)
	var next: AttackData = _choose(distance)
	if next != null and _can_see_player() and director.used() + next.cost <= EncounterDirector.CAPACITY:
		_attack = next
		director.note(next)
		director.claim(self, next.cost)
		_face(toward, TAU)
		_change_state(State.ATTACK)
		return
	var is_hidden: bool = _unseen_ticks > 0
	if distance > STOPS_AT:
		_walk_to(player.global_position, CREEP if is_hidden else LURCH, delta)
	else:
		_brake(delta, 24.0)
	_face(toward, (12.0 if is_hidden else 5.0) * delta)
	var pace: float = Vector2(velocity.x, velocity.z).length()
	if pace > 0.4:
		visual.play(&"walk", 0, 0.2, clampf(pace / WALK_CLIP, 0.7, 2.6))
	else:
		_stand(0.25)
	_stuck_ticks = _stuck_ticks + 1 if is_on_wall() and is_hidden else 0
	if _stuck_ticks > LOST_TICKS and distance > BACK * 0.8:
		_stuck_ticks = 0
		_be_elsewhere()


func _be_elsewhere() -> void:
	var eye: Camera3D = get_viewport().get_camera_3d()
	if eye == null:
		return
	var back: Vector3 = Vector3(eye.global_basis.z.x, 0.0, eye.global_basis.z.z).normalized()
	var place: Vector3 = player.global_position + back * BACK
	if HitQuery.is_clear(get_world_3d().direct_space_state, player.global_position, place):
		# not every place is as flat as the street of the circus
		global_position = effects.ground(place) + Vector3.UP * 0.02
		reset_physics_interpolation()


## Struck, it stops pretending at once.
func _on_hit_taken(hit: Hit) -> void:
	if is_asleep or _is_waking:
		_rouse()
	_hold_pose(false)
	_loose = LOOSE
	super(hit)
