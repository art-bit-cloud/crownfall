class_name Animal
extends Enemy
## Game of the open world. It lives around its place, eats and walks, and only then hunts, flees or charges, as its nature says.
## It goes where it looks: four legs do not walk sideways around the hero as the packs do.

signal ate(is_tear: bool)

enum Mood { CALM, HUNT, FLEE }

## Slower than this it stands; from this share of the way between walking and running, it runs.
const STANDS: float = 0.35
const RUNS: float = 0.35
const REST_TICKS: Vector2i = Vector2i(180, 460)
## Nobody walks longer than this to the same place.
const WALK_LIMIT: int = 420
const EATS: float = 0.6
## So near to its place at the meal, it has arrived.
## Wider than the 0.35 m where _walk_to stops.
const AT_MEAL: float = 0.5
const MEAL_WALK_LIMIT: int = 720
## How near to the front the hero has to be for it to strike, in radians.
const AHEAD: float = 0.5
const SLOPE_LIMIT: float = 0.45
## A mouth higher than this has nothing in the grass: the head is still on its way.
const MOUTH_LOW: float = 0.62
const CHEW: float = 0.35
## How often it gives voice with a bite.
const MURMURS: float = 0.3

var mood: Mood = Mood.CALM
## Where it lives, in the world.
var home: Vector3 = Vector3.INF
var herd: Array[Animal] = []
## What it eats, when it does not eat the grass, and its place there.
var carcass: Carcass
var seat_at_meal: int = 0

var _goal: Vector3 = Vector3.INF
var _calm_ticks: int = 0
var _break_left: int = 0
var _eats: bool = false
var _swerve: float = 0.0
## Where the clip of eating was a moment ago. Below zero, it was not eating.
var _meal_share: float = -1.0

@onready var _beast: AnimalData = data as AnimalData


func _ready() -> void:
	# It was there before the hero came.
	is_announced = false
	super()
	visual.position.y = 0.0
	visual.rotation.y = randf() * TAU
	_change_state(State.CHASE)
	if home == Vector3.INF:
		home = global_position
	_rest()


func _physics_process(delta: float) -> void:
	super(delta)
	if not HitStop.is_active() and not _is_dizzy:
		_lean_on_the_slope(delta)


func is_hunting() -> bool:
	return mood == Mood.HUNT


## Too long and too heavy at the front to lie over a blade.
func can_be_held() -> bool:
	return false


func breast() -> Vector3:
	return global_position + Vector3.UP * data.height * 0.62


## The whole herd wakes with one of them.
func rouse(tells_herd: bool = true) -> void:
	if not is_alive():
		return
	var next: Mood = Mood.FLEE if _beast.nature == AnimalData.Nature.SHY else Mood.HUNT
	if mood != next:
		mood = next
		_goal = Vector3.INF
		_swerve = randf_range(-0.5, 0.5)
		if next == Mood.HUNT:
			effects.play_at(data.sound_windup, global_position)
	if not tells_herd:
		return
	for other: Animal in herd.filter(func(one: Variant) -> bool: return is_instance_valid(one)):
		if other != self:
			other.rouse(false)


func _calm_down(stays_here: bool) -> void:
	mood = Mood.CALM
	_give_slot_back()
	_goal = Vector3.INF
	if stays_here:
		home = global_position
	_rest()


func _on_hit_taken(hit: Hit) -> void:
	super(hit)
	rouse()


func _approach(delta: float) -> void:
	var offset: Vector3 = player.global_position - global_position
	offset.y = 0.0
	var sees: bool = not player.is_dead() and not has_lost_player()
	match mood:
		Mood.CALM:
			if sees and _beast.nature != AnimalData.Nature.PROVOKED and offset.length() < _beast.notice and _can_see_player():
				rouse()
			else:
				_live(delta)
		Mood.FLEE:
			_flee(offset, delta)
		Mood.HUNT:
			if not sees or global_position.distance_to(home) > _beast.forget:
				_calm_down(false)
			else:
				_hunt(offset, delta)
	_move_legs()


func _rest() -> void:
	_calm_ticks = randi_range(REST_TICKS.x, REST_TICKS.y)
	_eats = randf() < EATS and visual.has_clip(&"graze")
	_goal = Vector3.INF
	if _eats and _has_carcass() and not _is_at_meal():
		_goal = carcass.seat(seat_at_meal)
		_calm_ticks = MEAL_WALK_LIMIT


## Sits at the meal from the start, as the herd is found.
func dine(at: Carcass, place: int) -> void:
	carcass = at
	seat_at_meal = place
	visual.rotation.y = ViewMath.facing_yaw(at.way_from(place))
	_goal = Vector3.INF
	_eats = true
	_calm_ticks = randi_range(REST_TICKS.x, REST_TICKS.y)


func _has_carcass() -> bool:
	return is_instance_valid(carcass)


func _is_at_meal() -> bool:
	return _flat(carcass.seat(seat_at_meal) - global_position).length() < AT_MEAL


## Eats, looks around and walks a little.
func _live(delta: float) -> void:
	_calm_ticks -= 1
	if _goal == Vector3.INF:
		_brake(delta, 12.0)
		if _eats and _has_carcass():
			_face(carcass.way_from(seat_at_meal), _beast.turn * 0.6 * delta)
		if _calm_ticks <= 0:
			_eats = false
			_goal = _somewhere()
			_calm_ticks = WALK_LIMIT
		return
	var goes_to_meal: bool = _eats and _has_carcass()
	if goes_to_meal and _is_at_meal():
		_goal = Vector3.INF
		_calm_ticks = randi_range(REST_TICKS.x, REST_TICKS.y)
		return
	if _calm_ticks <= 0 or (not goes_to_meal and (is_on_wall() or _flat(_goal - global_position).length() < 0.9)):
		_rest()
		if goes_to_meal:
			# Somebody is in the way: it waits hungry.
			_eats = false
			_goal = Vector3.INF
			_calm_ticks = REST_TICKS.x
		return
	_go(carcass.around(global_position, _goal) if _has_carcass() else _goal, _beast.speed, delta)


## A place to walk to. Around a meal, on its own side of it.
func _somewhere() -> Vector3:
	if _has_carcass():
		var back: Vector3 = -carcass.way_from(seat_at_meal).rotated(Vector3.UP, randf_range(-0.9, 0.9))
		return carcass.seat(seat_at_meal) + back * randf_range(3.0, maxf(_beast.roam_radius, 3.0))
	return home + Vector3(1.0, 0.0, 0.0).rotated(Vector3.UP, randf() * TAU) * _beast.roam_radius * sqrt(randf())


## At the meal they stand shoulder to shoulder.
func _separation() -> Vector3:
	if mood == Mood.CALM and _eats and _has_carcass():
		return Vector3.ZERO
	return super()


## Away from the hero, each one a little to its own side, and around what stands in the way.
func _flee(offset: Vector3, delta: float) -> void:
	if offset.length() > _beast.forget:
		_calm_down(true)
		return
	if is_on_wall():
		_swerve = wrapf(_swerve + _strafe * 2.4 * delta, -PI, PI)
	else:
		_swerve = move_toward(_swerve, 0.0, 0.25 * delta)
	var away: Vector3 = -offset.normalized() if offset.length() > 0.1 else get_facing()
	_go(global_position + away.rotated(Vector3.UP, _swerve) * 8.0, _beast.run_speed, delta)


## Runs around the hero until its turn comes, goes straight at him, strikes and gets out.
func _hunt(offset: Vector3, delta: float) -> void:
	var distance: float = offset.length()
	var toward: Vector3 = offset / distance if distance > 0.01 else get_facing()
	if _break_left > 0:
		_break_left -= 1
		_go(global_position + (-toward).rotated(Vector3.UP, _strafe * 0.7) * 6.0, _beast.run_speed * 0.85, delta)
		return
	if _slot_ticks > 0:
		_slot_ticks -= 1
		if _slot_ticks == 0:
			director.release(self)
	elif distance < _longest_range() + 4.0 and director.request(self, data.attacks[0].cost):
		_slot_ticks = SLOT_TICKS
	if _slot_ticks > 0:
		var next: AttackData = _choose(distance)
		var is_ahead: bool = absf(angle_difference(visual.rotation.y, ViewMath.facing_yaw(toward))) < AHEAD
		if next != null and is_ahead and director.is_on_screen(self) and _can_see_player() and director.fits(self, next.cost):
			_attack = next
			director.note(next)
			_break_left = _beast.break_ticks
			_change_state(State.ATTACK)
			return
		if next != null:
			# Near enough: only turns.
			_brake(delta, 18.0)
			_face(toward, _beast.turn * 1.4 * delta)
			return
		_go(player.global_position, _beast.run_speed, delta)
		return
	var now: float = atan2(-toward.z, -toward.x)
	var around: float = now + _strafe * 0.7
	_go(player.global_position + Vector3(cos(around), 0.0, sin(around)) * data.preferred_range, _beast.run_speed * 0.7, delta)
	if is_on_wall():
		_strafe = -_strafe


func _go(goal: Vector3, speed: float, delta: float) -> void:
	_walk_to(goal, speed, delta)
	var ground: Vector3 = _flat(velocity)
	if ground.length() < 0.2:
		return
	_face(ground.normalized(), _beast.turn * delta)
	# It runs where it looks, and slower while it turns.
	var ahead: float = maxf(get_facing().dot(ground.normalized()), 0.25)
	var way: Vector3 = _flat(get_facing()).normalized() * ground.length() * ahead
	velocity = Vector3(way.x, velocity.y, way.z)


## The legs follow the real speed, so that the feet stay on the ground.
func _move_legs() -> void:
	if state not in [State.CHASE, State.WAIT]:
		_meal_share = -1.0
		return
	var speed: float = _flat(velocity).length()
	if speed < STANDS:
		var eats: bool = _eats and mood == Mood.CALM and _goal == Vector3.INF
		# It begins with the head going down or already there.
		visual.roam(&"graze" if eats else &"idle", _tempo, 0.35, randf() * (0.55 if eats else 1.0))
		_eat(eats)
		return
	_meal_share = -1.0
	if speed < lerpf(_beast.speed, _beast.run_speed, RUNS):
		visual.roam(&"walk", clampf(speed / data.clip_walk_speed, 0.5, 1.7), 0.25)
	else:
		visual.roam(&"run", clampf(speed / _beast.clip_run_speed, 0.6, 1.9), 0.2)


## Each bite and each turn of the jaw, in the moment in which the clip shows them.
func _eat(is_eating: bool) -> void:
	if not is_eating:
		_meal_share = -1.0
		return
	var before: float = _meal_share
	_meal_share = visual.clip_share()
	if before < 0.0:
		return
	if _passed(_beast.tears, before, _meal_share):
		_take_a_bite(true)
	elif _passed(_beast.chews, before, _meal_share):
		_take_a_bite(false)


static func _passed(moments: PackedFloat32Array, before: float, now: float) -> bool:
	for moment: float in moments:
		if (before < moment and moment <= now) if now >= before else (moment > before or moment <= now):
			return true
	return false


func _take_a_bite(is_tear: bool) -> void:
	var mouth: Vector3 = visual.bone_place(&"head", _beast.muzzle)
	var eye: Camera3D = get_viewport().get_camera_3d()
	# Measured in the body, which leans with the slope.
	if (is_tear and visual.to_local(mouth).y > MOUTH_LOW) or eye == null or eye.global_position.distance_to(mouth) > Sounds.NATURE_REACH:
		return
	ate.emit(is_tear)
	effects.feed(_beast.meal, mouth, get_facing(), 1.0 if is_tear else CHEW)
	effects.murmur(_beast.sound_tear if is_tear else _beast.sound_chew, mouth, _beast.meal_pitch)
	if is_tear and _beast.sound_murmur != &"" and randf() < MURMURS:
		effects.murmur(_beast.sound_murmur, mouth)


## A charge lowers the head first, and runs only when it counts.
func _attack_tick(delta: float) -> void:
	super(delta)
	if state == State.ATTACK and _attack.shape == AttackData.Shape.LANE:
		if _state_ticks == _attack.startup_ticks + 1:
			visual.roam(&"run", clampf(_attack.reach * 60.0 / _attack.active_ticks / _beast.clip_run_speed, 0.8, 1.7), 0.08, 0.0)
		elif _state_ticks == _attack.startup_ticks + _attack.active_ticks + 1:
			visual.play(&"idle", 0, 0.3)


## Four feet follow the ground: the body goes up and down with it.
func _lean_on_the_slope(delta: float) -> void:
	var wants: float = 0.0
	if is_on_floor():
		var normal: Vector3 = get_floor_normal()
		var ahead: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, visual.rotation.y)
		wants = clampf(-atan2(normal.dot(ahead), normal.y), -SLOPE_LIMIT, SLOPE_LIMIT)
	visual.rotation.x = lerpf(visual.rotation.x, wants, minf(8.0 * delta, 1.0))


func _flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0.0, way.z)


func _strikes_walls() -> bool:
	return false
