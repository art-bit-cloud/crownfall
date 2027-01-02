class_name Player
extends CharacterBody3D
## Movement, the combo and the skill of the class, dodge and potion. All timing in ticks of 1/60 s.

signal landed_hit(heavy: bool)
signal was_hit(heavy: bool)
signal died

enum State { MOVE, ATTACK, DODGE, KNOCKDOWN, DEAD, CAUGHT }

## Struggles of who is held, on the bones that every class shares (art/caught.py).
const CAUGHT: PackedScene = preload("res://assets/models/caught.glb")
## Nothing hurts him for this long after they let him go.
const CAUGHT_SAFE_TICKS: int = 50

const BUFFER_TICKS: int = 10
## An ability asked in the middle of something waits longer: it is a decision, not a repeated tap.
const SKILL_BUFFER_TICKS: int = 24
## An ability cuts what is left of the blow or ability before it, this long after that one did its part.
const CUT_TICKS: int = 2
## After the second blow of an ability, before walking or striking again.
const FOLLOW_REST: int = 14
## Ticks in which the run dies out in a blow, and the share of it that goes in.
const CARRY_TICKS: int = 12
const CARRY_SHARE: float = 0.75
const LIGHT_BRIDGE: float = 0.06
## A driven blow turns after its target: radians per second, the most for each side, and how many ticks before the contact it stops.
const TRACK_SPEED: float = 4.0
const TRACK_LIMIT: float = deg_to_rad(20.0)
const TRACK_ENDS: int = 3
const COMBO_MEMORY_TICKS: int = 24
## Metres that who flies counts as nearer.
const SKY_GIVES: float = 3.0
const DODGE_TICKS: int = 28
const DODGE_SAFE_TICKS: int = 18
const DODGE_COOLDOWN: int = 54
const DODGE_DISTANCE: float = 4.8
## The roll leaves fast and ends at the pace of the run. 1 would be a constant speed.
const DODGE_PUSH: float = 1.42
## From this tick the hero is on his feet: an attack may come out.
const DODGE_CHAIN: int = 23
const DODGE_LAND: int = 19
## Who rolls does not stand up straight: from the crouch of this tick he already leaves running, or brakes with a step.
const ROLL_RISE: int = 20
## Who darts leaves after the push of the first tick and arrives at the second.
const DART_FROM: int = 1
const DART_TO: int = 13
## Who melts is in the ground from the first to the second of these ticks, and stands again at the third.
const MELT_GONE: int = 5
const MELT_BACK: int = 16
const MELT_UP: int = 22
const MELT_DEPTH: float = 2.1
const MELT_COLOR: Color = Color(0.008, 0.008, 0.014, 0.94)
## Who haunts is not seen from the first to the second of these ticks, and leaves a shade at each of the others.
const HAUNT_GONE: int = 4
const HAUNT_BACK: int = 14
const HAUNT_SHADES: Array[int] = [2, 6, 9, 12]
const HURT_SAFE_TICKS: int = 20
const KNOCKDOWN_TICKS: int = 36
## How much the body gives way to a blow that does not stop it, and the height of who is struck.
const LIGHT_FLINCH: float = 0.7
const HEIGHT: float = 1.9
## And how much the whole body bends away from it, in radians. The legs and the command stay with the player.
const LIGHT_BEND: float = 0.16
## Share of the brakes that is left while falling back.
const KNOCKDOWN_GRIP: float = 0.4
const POTION_COOLDOWN: int = 1200
const POTION_HEAL: float = 0.5
## Between a potion and a spare one of the merchant.
const SPARE_GAP: int = 90
## What the hero carries to drink: life, all the abilities ready again, and harder blows for some seconds.
enum Flask { LIFE, SURGE, MIGHT }
const FLASK_COOLDOWNS: Array[int] = [POTION_COOLDOWN, 5400, 2700]
const FLASK_NAMES: Array[StringName] = [&"POTION_NAME", &"FLASK_SURGE", &"FLASK_MIGHT"]
const FLASK_TINTS: Array[Color] = [PotionBottle.RED, Color(0.03, 0.16, 0.78), Color(0.86, 0.36, 0.02)]
const FLASK_BUFF: BuffData = preload("res://data/buffs/flask_might.tres")
const MEND_STYLE: BuffStyle = preload("res://data/buffs/looks/mend.tres")
const CRIT_CHANCE: float = 0.1
const CRIT_MULT: float = 2.0
## The highest chance, whatever he wears.
const CRIT_MOST: float = 0.5
const OWN_GUARD: BuffData = preload("res://data/buffs/guard.tres")
## Drawing and sheathing the sword, and the tick when it changes place.
const DRAW_TICKS: int = 22
const DRAW_GRAB: int = 9
const SHEATHE_TICKS: int = 26
const SHEATHE_DROP: int = 15
const WALK_MASK: int = 5
const DODGE_MASK: int = 1
const COMMANDS: Array[StringName] = [&"attack", &"spin", &"skill_2", &"skill_3", &"skill_4", &"dodge", &"potion", &"lock", &"stance",
		&"next_weapon", &"next_amulet", &"next_flask"]
## One for each ability of the class, in the order of the keys Q, E, F and R.
const SKILLS: Array[StringName] = [&"spin", &"skill_2", &"skill_3", &"skill_4"]
## Holding the button that chooses goes back to the first flask.
const FIRST_AGAIN_TICKS: int = 24
## Where the body stays on the blade, in metres from the grip.
const HOLD_ALONG: float = 1.35
## The throw: the body slides to the point in these ticks, and does not stand up again on the way.
const SLIDE: float = 0.45
const SLIDE_TICKS: int = 7
const LYING: float = 0.55

## Share of the full speed while the walk key is held, and the push where running starts.
const WALK_FACTOR: float = 0.35
const WALK_LIMIT: float = 0.55
## Ground speed (m/s) that the feet have in each clip.
const WALK_CLIP_SPEED: float = 1.6
const RUN_CLIP_SPEED: float = 6.0
## Who blends_steps: at the first speed he only walks and at the second one he only runs (metres per second).
const GAITS: Vector2 = Vector2(2.2, 5.0)
## Only the picture of the end of a run. Any command interrupts it.
const STOP_TICKS: int = 22
## A sword as heavy as the hero rests on his shoulder (the clip "shoulder"). After a fight it stays in the guard for a moment and goes up.
const GUARD_TICKS: int = 34
const HOIST_TICKS: int = 42
## The body leans into a turn: radians for each radian per second, and the limit.
const LEAN: float = 0.022
const LEAN_LIMIT: float = 0.14
## Who has weight: how fast the body turns when it walks and when it runs, and how fast that turn begins (radians per second).
const HEAVY_TURN: Vector2 = Vector2(4.6, 7.2)
const HEAVY_TWIST: float = 38.0
## Who has no weight turns this much of what is left in a second, up to turn_speed.
const LIGHT_TURN: float = 16.0
## Metres per second gained and lost in a second.
const HEAVY_START: float = 26.0
const HEAVY_BRAKE: float = 38.0
## Who turns_on_foot: the share of the speed that he already has to the asked way while the body still turns to it.
const BACK_STEP: float = 0.35
## Farther to the side than this, in radians, he does not begin to look, and stops looking.
const LOOKS_FROM: float = 1.75
const LOOKS_TO: float = 2.0
## With the eyes on a locked enemy he goes to the sides and back a little slower than ahead: this share of the speed
## to the side and straight back. The feet of the clips go at STRAFE_RUN and STRAFE_WALK (ahead, side, back), in metres per second.
const STRAFE_SHARE: Vector2 = Vector2(0.85, 0.70)
const STRAFE_RUN: Vector3 = Vector3(5.4, 5.1, 4.2)
const STRAFE_WALK: Vector3 = Vector3(2.1, 1.9, 1.6)
const STRAFE_WAYS: Array[StringName] = [&"", &"_fr", &"_r", &"_br", &"_b", &"_bl", &"_l", &"_fl"]
## Degrees past the middle between two ways before the clip changes, so that it does not flicker.
const STRAFE_HOLD: float = 9.0
## Seconds from one way to another.
const STRAFE_BLEND: float = 0.18
## Seconds to turn to a blow, and the bridge between two poses.
const HEAVY_AIM: float = 0.07
const HEAVY_BRIDGE: float = 0.13
const HEAVY_DODGE_BRIDGE: float = 0.07
const ROLL_BRIDGE: float = 0.42
## The body leans to where it is being pushed: ahead at the start, back in the brake and into the curve. Radians for each metre per
## second squared, and the limits. The lean goes and comes as a weight on a spring.
const PITCH: float = 0.0045
const PITCH_LIMIT: float = 0.13
const BANK: float = 0.0040
const BANK_LIMIT: float = 0.15
const SWAY_PULL: float = 12.0
const SWAY_CALM: float = 0.75

@export var speed: float = 6.0
@export var acceleration: float = 80.0
@export var turn_speed: float = 22.0

var hero: HeroClass = Session.CLASSES[0]
## The last ability that was used, for its name and the blue bar.
var chosen_skill: int = 0
var _choosing_ticks: int = 0
## The last flask that was drunk, for the color of the light.
var _drunk: Flask = Flask.LIFE
## The slot that changes as soon as the blow ends, or -1.
var _swap_slot: int = -1
## Nobody sees the hero while it lasts, and everybody looks for it where it was seen for the last time.
var veil_ticks: int = 0
var last_seen: Vector3 = Vector3.ZERO
## In the smoke of the Ninja, while the buffs of the group are not in the game.
## How much harder the blow that leaves the veil is, and which one it is.
var _ambush: float = 1.0
var _ambush_blow: AttackData
## The ability that has its second part open, and the cooldown that waits for it.
var second_rite: Node
## Until this tick of the engine the camera looks a little up, for what comes from the sky.
var gaze_until: int = -1
## What the camera still has to walk after the hero appeared in another place.
var camera_slip: Vector3 = Vector3.ZERO
var _second_of: int = -1
var _second_wait: int = 0
var _own_scripts: Dictionary[String, GDScript] = {}
## Main sets it every tick.
var view_yaw: float = 0.0
## Enemy that holds the camera and the blows. Ask has_lock() before using it.
var locked: Enemy
var effects: Effects
var camera: Camera3D
var state: State = State.MOVE
var _drank_at: int = -SPARE_GAP
## What is left for each flask to come back, in the order of Flask.
var flask_ticks: Array[int] = [0, 0, 0]
## The one that the button drinks. The arrow down goes to the next one.
var chosen_flask: Flask = Flask.LIFE
var potion_ticks: int:
	get:
		return flask_ticks[Flask.LIFE]
	set(value):
		flask_ticks[Flask.LIFE] = value
var skill_ticks: Array[int] = [0, 0, 0, 0]
var spin_ticks: int:
	get:
		return skill_ticks[0]
	set(value):
		skill_ticks[0] = value
## Combat stance: sword in the hand. Off, it stays on the back until the player attacks.
var is_armed: bool = true
## What the person asks for.
var input: HeroInput = HeroInput.new()
## Off in the menus: the hero only breathes.
var has_controls: bool = true
## What holds the feet: 1 is free, 0 is stuck. A dodge always gets out.
var mire: float = 1.0

## Grows with each blow or ability that starts, so that the enemies see a new one.
var blow_count: int = 0

## What his items do in the fight.
var gear: GearPowers = GearPowers.new(self)
var wing_powers: WingPowers = WingPowers.new(self)

## What the abilities do for the group.
var _team: Teamwork

var _stance_ticks: int = 0
var _caught_yaw: float = 0.0
var _state_ticks: int = 0
var _buffered: StringName = &""
var _buffer_ticks: int = 0
var _combo_index: int = 0
var _combo_memory: int = 0
var _dodge_cooldown: int = 0
var _hurt_safe: int = 0
var _attack: AttackData
var _startup: int = 0
var _active: int = 0
var _recovery: int = 0
var _chain_from: int = 0
var _reach: float = 1.0
var _blade_damage: float = 1.0
var _already_hit: Array[Hurtbox] = []
var _stopped_time: bool = false
var _direction: Vector3 = Vector3.FORWARD
var _lunge_speed: float = 0.0
var _mire_ticks: int = 0
var _was_running: bool = false
var _is_shouldered: bool = true
var _guard_ticks: int = 0
var _hoist_ticks: int = 0
var _stop_ticks: int = 0
## The head is turned to something.
var _is_looking: bool = false
## Tick in which the blow did everything it came to do.
var _done_at: int = 0
## Metres per second that the run gives to the blow.
var _carry_speed: float = 0.0
## The step of a driven blow: metres until the contact, and metres that the speed of the arrival would make in that time.
var _is_driven: bool = false
var _drive: float = 0.0
var _drive_in: float = 0.0
var _first_direction: Vector3 = Vector3.FORWARD
var _last_yaw: float = 0.0
var _is_braking_roll: bool = false
## Radians per second of the turn, for who has weight.
var _twist: float = 0.0
## What is left of it, and the tick when that was seen.
var _turn_left: float = 0.0
var _turn_left_tick: int = 0
## Where a blow began to look from, and how much of the turn is left.
var _aim_yaw: float = 0.0
var _aim_left: float = 0.0
var _last_ground: Vector3 = Vector3.ZERO
var _pitching: Vector2 = Vector2.ZERO
var _banking: Vector2 = Vector2.ZERO
var _target: Enemy
## Where a blow far from the hands happens.
var _spot: Vector3 = Vector3.ZERO
var _last_attack: AttackData
## Parts of a tick that the build recharges, the wait of its last breath, and of its explosion.
var _spare_recharge: float = 0.0
var _last_breath_wait: int = 0
var _blast_wait: int = 0
var _travel_speed: float = 0.0
## Who is on the blade, and who will take the second blow.
var _held: Enemy
var _pierced: Hurtbox
var _held_lift: float = 0.0
## Where a body that was thrown up began to fly, and to which side.
var _toss_from: Vector3 = Vector3.ZERO
var _toss_way: Vector3 = Vector3.FORWARD
var _toss_reach: float = 0.0
## Between the two ticks of a vanish: nobody sees him.
var _is_gone: bool = false
var _gone_to: Vector3
var _gone_from: Vector3 = Vector3.ZERO
## The last blow came from behind him.
var _was_struck_behind: bool = false
## Position in STRAFE_WAYS of the clip of now.
var _strafe_way: int = 0
## The way that he really goes, in radians from ahead to the right.
var _strafe_turn: float = 0.0
## Stays true when the target falls, so that the lock passes on.
var _is_locking: bool = false
var _hidden_ticks: int = 0
var _stick_rested: bool = false
## After a menu, the button that closed it must be released before it counts here.
var _is_hushed: bool = false

@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var status: StatusComponent = $StatusComponent
@onready var visual: CharacterVisual = $Visual
@onready var _ring: MeshInstance3D = $TargetRing
@onready var _marker: MeshInstance3D = $LockMarker


func _ready() -> void:
	health.changed.connect(_on_health_changed)
	_team = Teamwork.new(status)
	status.rallied.connect(_on_rallied)
	add_child(BuffLook.new(self))
	RenderingServer.frame_pre_draw.connect(_carry)
	health.setup(Session.get_max_health())
	health.died.connect(_on_died)
	hurtbox.hit_taken.connect(_on_hit_taken)
	status.ended.connect(_on_buff_ended)
	Session.stats_changed.connect(_on_stats_changed)
	Session.leveled_up.connect(_on_leveled_up)
	_on_stats_changed()
	visual.sheathe(not is_armed)
	visual.play(_clip(&"idle"))


func _physics_process(delta: float) -> void:
	_read_buffer()
	if HitStop.is_active():
		if _buffered != &"dodge" or not _can_dodge():
			return
		HitStop.clear()
	_state_ticks += 1
	_count_down()
	_update_lock()
	var direction: Vector3 = ViewMath.ground_direction(input.way() if has_controls else Vector2.ZERO, view_yaw)
	if state not in [State.DEAD, State.KNOCKDOWN, State.CAUGHT]:
		_use_buffer(direction)
	match state:
		State.MOVE:
			if input.holds(&"walk"):
				direction = direction.limit_length(WALK_FACTOR)
			direction *= mire
			if _strafes(direction):
				_strafe(direction, status.pace(), delta)
			else:
				_strafe_way = 0
				_move(direction, status.pace(), delta)
				_play_steps(_steps_of(direction))
			if direction.is_zero_approx() and has_lock():
				_turn_standing(ViewMath.facing_yaw(_way_to(locked)), delta)
		State.ATTACK:
			_attack_tick(direction, delta)
		State.DODGE:
			velocity = _direction * (_dodge_path(_state_ticks) - _dodge_path(_state_ticks - 1)) * 60.0
			if hero.melts:
				_melt_tick()
			elif hero.haunts:
				_haunt_tick()
			elif _state_ticks == (DART_TO if hero.darts else DODGE_LAND):
				effects.dust(global_position + _direction * 0.3, _direction, 8)
			if _rolls() and _state_ticks == ROLL_RISE:
				_rise_from_roll(direction)
			if _state_ticks > DODGE_TICKS:
				velocity = Vector3.ZERO if hero.melts or hero.darts or hero.haunts else _direction * speed
				var is_braking: bool = _rolls() and _is_braking_roll
				_change_state(State.MOVE)
				if is_braking:
					_stop_ticks = STOP_TICKS - (DODGE_TICKS - ROLL_RISE)
		State.KNOCKDOWN:
			_move(Vector3.ZERO, 1.0, delta * KNOCKDOWN_GRIP)
			if _state_ticks >= KNOCKDOWN_TICKS:
				_change_state(State.MOVE)
		State.CAUGHT:
			velocity = Vector3(0.0, velocity.y, 0.0)
			visual.rotation.y = rotate_toward(visual.rotation.y, _caught_yaw, 14.0 * delta)
		State.DEAD:
			_move(Vector3.ZERO, 1.0, delta)
	hurtbox.invulnerable = is_invulnerable()
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()
	visual.stands_on_ground(is_on_floor() and state in [State.MOVE, State.ATTACK, State.KNOCKDOWN] and not _is_gone)
	var ground: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	visual.coast(_direction * _blow_left() if state == State.ATTACK else ground * ground.length() / (2.0 * (HEAVY_BRAKE if hero.is_heavy else acceleration)))
	_turn_to_blow(delta)
	_lean(delta)
	_update_ring(direction)


func _rolls() -> bool:
	return not (hero.melts or hero.haunts or hero.darts or hero.step != "")


## The crouch opens into the first step of the run, or into the step that brakes. The rules of the dodge go on until its end.
func _rise_from_roll(direction: Vector3) -> void:
	_is_braking_roll = direction.is_zero_approx()
	if _is_braking_roll:
		visual.play(&"stop_shoulder" if _rests_on_shoulder() else &"stop", STOP_TICKS, ROLL_BRIDGE)
	else:
		visual.play(_clip(&"run"), 0, 0.12, status.pace() * speed / RUN_CLIP_SPEED)
	visual.rise(ROLL_BRIDGE)


func get_facing() -> Vector3:
	return -visual.global_basis.z


func hush() -> void:
	_is_hushed = true


## Changes the stance at once, without the gesture.
func set_armed(armed: bool) -> void:
	is_armed = armed
	_is_shouldered = true
	_stance_ticks = 0
	visual.sheathe(not armed)
	visual.play(_clip(&"idle"))


## The gesture of taking the weapon, for a scene that asks for it.
func draw_weapon() -> void:
	if not is_armed:
		_toggle_stance()


## Takes the body and the blows of a class.
func become(p_hero: HeroClass) -> void:
	if p_hero != hero:
		hero = p_hero
		_combo_index = 0
		skill_ticks.fill(0)
		visual.embody(hero.model)
		visual.sheathe(not is_armed)
		visual.play(_clip(&"idle"))
	visual.bridge_poses(true)
	visual.plant_feet(hero.plants_feet)
	visual.blend_steps(hero.blends_steps)
	visual.turn_on_foot(hero.turns_on_foot)
	visual.start_on_foot(hero.starts_on_foot)
	visual.lean_in_parts(hero.leans_in_parts, hero.body_style)
	visual.open_skirt(hero.body_style.skirt_room if hero.body_style != null else 0.0)
	visual.carries_blows = hero.carries_blows
	visual.steps_into_blows = hero.steps_into_blows
	for path: String in hero.skills().map(func(attack: AttackData) -> String: return attack.rite) + [hero.step]:
		if path != "":
			_own_script(path)
	_dress()
	_know_moves()


## Shows another body and armor without changing what the hero has.
func try_look(look: BodyLook, rarity: int) -> void:
	visual.take_look(look)
	visual.wear(rarity)


func has_lock() -> bool:
	return is_instance_valid(locked) and locked.is_alive()


func get_dodge_cooldown() -> int:
	return _dodge_cooldown


## The blow or ability of this moment, or null.
func current_attack() -> AttackData:
	return _attack if state == State.ATTACK else null


func is_using_skill() -> bool:
	return state == State.ATTACK and _is_skill(_attack)


## His blow stopped on a guard: the steel shakes and he slides back.
func parried(from: Vector3, push: float) -> void:
	var away: Vector3 = global_position - from
	away.y = 0.0
	velocity = away.normalized() * push + Vector3.UP * velocity.y
	Rumble.play(Rumble.Kind.PARRIED)


## Held from behind by who grabbed him: he looks to `facing` and can do nothing. False when he slipped away.
func catch_him(facing: Vector3) -> bool:
	if state == State.CAUGHT or is_invulnerable():
		return false
	_buffered = &""
	_caught_yaw = ViewMath.facing_yaw(facing)
	_change_state(State.CAUGHT)
	return true


func is_caught() -> bool:
	return state == State.CAUGHT


## The teeth: the only thing that hurts him while he is held.
func bitten(hit: Hit) -> void:
	if state != State.CAUGHT:
		return
	hurtbox.invulnerable = false
	hurtbox.take(hit)
	if state == State.CAUGHT and visual.has_clip(&"caught_bite"):
		visual.play(&"caught_bite", 0, 0.06)


func let_him_go(push: Vector3) -> void:
	if state != State.CAUGHT:
		return
	_change_state(State.MOVE)
	_hurt_safe = CAUGHT_SAFE_TICKS
	velocity = push


func is_dead() -> bool:
	return state == State.DEAD


func is_invulnerable() -> bool:
	return state == State.DEAD or state == State.KNOCKDOWN or state == State.CAUGHT or _hurt_safe > 0 \
			or (state == State.DODGE and _state_ticks <= DODGE_SAFE_TICKS) or _is_in_safe_blow() or _is_gone


## A dodge leaves a blow of the combo at any time. An ability comes out first, so it is never spent for nothing.
func _can_dodge() -> bool:
	return state not in [State.DODGE, State.DEAD, State.KNOCKDOWN, State.CAUGHT] and _dodge_cooldown == 0 and not _is_in_safe_blow() \
			and not (state == State.ATTACK and _is_skill(_attack) and not _is_blow_out())


func _is_in_safe_blow() -> bool:
	return state == State.ATTACK and _attack.is_safe and _state_ticks <= _startup + _active + 6


## Something thick on the floor holds the feet for some ticks. The strongest one counts.
func hold_feet(share: float, ticks: int) -> void:
	if state in [State.DODGE, State.DEAD] or (_mire_ticks > 0 and mire < share):
		return
	_mire_ticks = maxi(_mire_ticks, ticks) if mire == share else ticks
	mire = share


func is_stuck() -> bool:
	return is_zero_approx(mire)


func respawn(where: Vector3) -> void:
	mire = 1.0
	_mire_ticks = 0
	state = State.MOVE
	_state_ticks = 0
	_buffered = &""
	_target = null
	_lock(null)
	flask_ticks.fill(0)
	skill_ticks.fill(0)
	gear.forget()
	wing_powers.forget()
	velocity = Vector3.ZERO
	global_position = where
	reset_physics_interpolation()
	health.setup(Session.get_max_health())
	status.clear()
	_is_shouldered = true
	visual.play(_clip(&"idle"))
	_hurt_safe = 60


## On the feet again where he fell, with this share of the health. The abilities still wait what they had to wait.
func rise_again(part: float) -> void:
	if not is_dead():
		return
	var waits: Array[int] = skill_ticks.duplicate()
	var flasks: Array[int] = flask_ticks.duplicate()
	respawn(global_position)
	skill_ticks.assign(waits)
	flask_ticks.assign(flasks)
	health.health = maxi(roundi(health.max_health * part), 1)
	health.changed.emit(health.health, health.max_health)


func _change_state(new_state: State) -> void:
	_leave_shoulder()
	# Who haunts keeps the steel on the shoulder the whole way.
	_is_shouldered = hero.haunts and (new_state == State.DODGE or (state == State.DODGE and new_state == State.MOVE))
	_was_running = false
	_stop_ticks = 0
	visual.draw_trails(false)
	_show_again()
	if _held != null:
		if is_instance_valid(_held):
			_held.let_go()
		_held = null
	_pierced = null
	state = new_state
	_state_ticks = 0
	# Who falls or is held does not do later what was asked before.
	if state in [State.KNOCKDOWN, State.CAUGHT, State.DEAD]:
		_buffered = &""
	if state != State.MOVE:
		visual.stop_drinking()
	collision_mask = DODGE_MASK if state == State.DODGE else WALK_MASK
	_twist = 0.0
	if state != State.ATTACK:
		_aim_left = 0.0
	match state:
		State.DODGE:
			_state_ticks = 1
			_dodge_cooldown = DODGE_COOLDOWN
			gear.dodged()
			visual.play(&"dodge", DODGE_TICKS, HEAVY_DODGE_BRIDGE if hero.is_heavy else LIGHT_BRIDGE)
			effects.play(&"dodge")
			if hero.melts:
				visual.flash(MELT_COLOR, MELT_GONE + 1, true)
				effects.shadow_run(self, float(MELT_BACK) / Engine.physics_ticks_per_second)
				effects.card(hero.id, &"dodge", global_position + Vector3.UP, 2.7)
				effects.card(hero.id, &"aura", global_position, 2.3, 0.0, self, float(MELT_UP) / Engine.physics_ticks_per_second)
			elif hero.step != "":
				var step: Node = _own_script(hero.step).new()
				effects.add_child(step)
				step.call(&"begin", self, _direction)
			elif hero.haunts:
				effects.haunt(self, _direction, float(HAUNT_BACK) / Engine.physics_ticks_per_second, hero.trail_color)
			elif hero.darts:
				effects.gust(self, _direction, float(DART_TO) / Engine.physics_ticks_per_second)
			else:
				effects.dust(global_position, -_direction, 10)
				effects.card(hero.id, &"dodge", global_position + Vector3.UP * 0.9, 1.8)
		State.ATTACK:
			_state_ticks = 1
			_arm_now()
		State.KNOCKDOWN:
			visual.play(_hurt_clip(), KNOCKDOWN_TICKS, 0.04)
		State.CAUGHT:
			visual.learn(CAUGHT)
			visual.play(&"caught", 0, 0.1)
		State.DEAD:
			if hero.hurt_path != "" and not _was_struck_behind and visual.has_clip(&"death_back"):
				visual.play(&"death_back", 52, 0.06)
			else:
				visual.play(&"death", 45, 0.05)
			effects.play(&"player_death")
			effects.card(hero.id, &"death", global_position + Vector3.UP, 2.5)


## The hand moves first and the sword changes place when it gets there.
func _toggle_stance() -> void:
	is_armed = not is_armed
	_leave_shoulder()
	_stance_ticks = DRAW_TICKS if is_armed else SHEATHE_TICKS
	visual.play(&"draw" if is_armed else &"sheathe", _stance_ticks, 0.08)
	if not hero.id in [&"fighter", &"algoz"]:
		effects.play(&"sword_draw" if is_armed else &"sword_sheathe")


## An attack never waits for the sword.
func _arm_now() -> void:
	is_armed = true
	_stance_ticks = 0
	visual.sheathe(false)


func _leave_shoulder() -> void:
	_is_shouldered = false
	_guard_ticks = GUARD_TICKS
	_hoist_ticks = HOIST_TICKS


func _rests_on_shoulder() -> bool:
	return is_armed and visual.has_clip(&"shoulder")


## Standing. Only what is seen: a blow leaves from any of these poses at once.
func _stand_still() -> void:
	if not _rests_on_shoulder() or _is_shouldered:
		visual.play(_clip(&"idle"), 0, 0.18)
	elif _guard_ticks > 0:
		_guard_ticks -= 1
		visual.play(&"idle", 0, 0.18)
	else:
		if _hoist_ticks == HOIST_TICKS:
			visual.play(&"hoist", HOIST_TICKS, 0.15)
		_hoist_ticks -= 1
		_is_shouldered = _hoist_ticks <= 0


func _clip(clip: StringName) -> StringName:
	if is_armed:
		return &"shoulder" if clip == &"idle" and _is_shouldered and visual.has_clip(&"shoulder") else clip
	return {&"idle": &"relax", &"walk": &"walk_relax", &"run": &"run_relax"}[clip]


func _count_down() -> void:
	gear.tick()
	wing_powers.tick()
	if _stance_ticks > 0:
		_stance_ticks -= 1
		if _stance_ticks == (DRAW_TICKS - DRAW_GRAB if is_armed else SHEATHE_TICKS - SHEATHE_DROP):
			visual.sheathe(not is_armed)
	for i: int in flask_ticks.size():
		flask_ticks[i] = maxi(flask_ticks[i] - 1, 0)
	var recharge: int = status.recharge()
	_spare_recharge += Session.build.recharge() + wing_powers.haste()
	if _spare_recharge >= 1.0:
		_spare_recharge -= 1.0
		recharge += 1
	_last_breath_wait = maxi(_last_breath_wait - 1, 0)
	_blast_wait = maxi(_blast_wait - 1, 0)
	for i: int in skill_ticks.size():
		# The haste of the group does not reach the strongest ability.
		skill_ticks[i] = maxi(skill_ticks[i] - (recharge if i < SKILLS.size() - 1 else 1), 0)
	if _second_of >= 0:
		_second_wait = maxi(_second_wait - 1, 0)
	if veil_ticks > 0:
		veil_ticks -= 1
	_dodge_cooldown = maxi(_dodge_cooldown - 1, 0)
	_hurt_safe = maxi(_hurt_safe - 1, 0)
	_mire_ticks = maxi(_mire_ticks - 1, 0)
	if _mire_ticks == 0 or state == State.DODGE:
		mire = 1.0
	if not _waits_for_blow():
		_buffer_ticks = maxi(_buffer_ticks - 1, 0)
	if _buffer_ticks == 0:
		_buffered = &""
	if state != State.ATTACK:
		_combo_memory = maxi(_combo_memory - 1, 0)
		if _combo_memory == 0:
			_combo_index = 0


## The ability that was asked during a blow or a dodge stays until it lets go. So does the dodge asked during an ability.
func _waits_for_blow() -> bool:
	if _buffered == &"dodge":
		return state == State.ATTACK and _is_skill(_attack) and not _attack.is_safe
	return SKILLS.has(_buffered) and state in [State.ATTACK, State.DODGE]


## The ability came out: from here on it may be cut without losing anything.
func _is_blow_out() -> bool:
	return _state_ticks > _done_at and not _is_gone and _held == null and _pierced == null


func _can_cut() -> bool:
	if state == State.DODGE:
		return _state_ticks > (DODGE_CHAIN if hero.melts or hero.step != "" else DODGE_LAND)
	return state == State.ATTACK and _is_blow_out() and _state_ticks > _done_at + CUT_TICKS


## One slot, last command wins, but a tap of attack does not take the place of an ability. Holding attack repeats it.
## A command that is far from ready does not take the slot, so mashing it never stops the attack.
func _read_buffer() -> void:
	if not has_controls:
		return
	if _is_hushed:
		for action: StringName in COMMANDS:
			if input.holds(action):
				return
		_is_hushed = false
	for action: StringName in COMMANDS.slice(0, 6):
		var skill: int = SKILLS.find(action)
		if skill >= hero.skills().size():
			continue
		var wait: int = skill_ticks[skill] if skill >= 0 else (_dodge_cooldown if action == &"dodge" else 0)
		if action == &"attack" and (SKILLS.has(_buffered) or _buffered == &"dodge"):
			continue
		var asked: bool = input.asks(action)
		if asked and wait <= BUFFER_TICKS:
			_buffered = action
			_buffer_ticks = (SKILL_BUFFER_TICKS if skill >= 0 else BUFFER_TICKS) + 1
	if _buffered == &"" and input.holds(&"attack"):
		_buffered = &"attack"
		_buffer_ticks = 2
	if input.asks(&"lock"):
		_toggle_lock()
	if input.asks(&"potion"):
		_drink()
	if input.asks(&"stance") and state == State.MOVE and _stance_ticks == 0:
		_toggle_stance()
	_read_quick()


## The arrows of the controller: another weapon, amulet or flask. With the button of the zoom held they are of the camera.
func _read_quick() -> void:
	if not input.holds(&"pad_shift"):
		if input.asks(&"next_flask"):
			chosen_flask = ((chosen_flask + 1) % Flask.size()) as Flask
			_choosing_ticks = 0
			effects.play(&"ui_move")
		elif input.holds(&"next_flask"):
			_choosing_ticks += 1
			if _choosing_ticks == FIRST_AGAIN_TICKS:
				chosen_flask = Flask.LIFE
		if input.asks(&"next_weapon"):
			_swap_slot = ItemData.Slot.WEAPON
		elif input.asks(&"next_amulet"):
			_swap_slot = ItemData.Slot.AMULET
	if _swap_slot >= 0 and state != State.ATTACK:
		if not Session.inventory.belt_of(_swap_slot).is_empty():
			effects.play(&"equip")
			Session.swap(_swap_slot)
		_swap_slot = -1


func _use_buffer(direction: Vector3) -> void:
	var can_act: bool = state == State.MOVE or (state == State.ATTACK and _can_chain()) \
			or (state == State.DODGE and _state_ticks > DODGE_CHAIN)
	match _buffered:
		&"dodge":
			if not _can_dodge():
				return
			if not direction.is_zero_approx():
				_direction = direction.normalized()
			else:
				_direction = -_way_to(locked) if has_lock() else get_facing()
			_face(_direction)
			_change_state(State.DODGE)
		&"spin", &"skill_2", &"skill_3", &"skill_4":
			var index: int = SKILLS.find(_buffered)
			if not (can_act or _can_cut()) or skill_ticks[index] > 0:
				return
			var skill: AttackData = hero.skills()[index]
			if _second_of == index:
				skill = skill.second
				close_second()
			else:
				skill_ticks[index] = skill.cooldown_ticks
			_start_attack(skill, direction)
			chosen_skill = index
		&"attack":
			if not can_act:
				return
			_start_attack(hero.combo[_combo_index], direction)
			_combo_index = (_combo_index + 1) % hero.combo.size()
		_:
			return
	_buffered = &""


func _can_chain() -> bool:
	if _attack.follow != null:
		return _is_blow_out() and _state_ticks > _done_at + FOLLOW_REST
	return _chain_from >= 0 and _state_ticks > _startup + _active + _chain_from


func is_using(attack: AttackData) -> bool:
	return _attack == attack


func _is_skill(attack: AttackData) -> bool:
	return hero.skill_index(attack) >= 0 or hero.skills().any(func(skill: AttackData) -> bool: return skill.second == attack) or (_attack != null and attack == _attack.follow)


func is_unseen() -> bool:
	return veil_ticks > 0


## Out of sight of every enemy until the time is over or the first blow, which is this much harder.
func take_veil(ticks: int, ambush: float) -> void:
	veil_ticks = ticks
	_ambush = ambush
	last_seen = global_position


## The key of this ability does its second part from now on.
func open_second(attack: AttackData) -> void:
	_second_of = hero.skill_index(attack)
	_second_wait = skill_ticks[_second_of]
	skill_ticks[_second_of] = 0


func close_second() -> void:
	if _second_of >= 0:
		skill_ticks[_second_of] = _second_wait
	_second_of = -1


func _start_attack(attack: AttackData, direction: Vector3) -> void:
	_attack = attack
	blow_count += 1
	_ambush_blow = attack if is_unseen() else null
	veil_ticks = 0
	var pace: float = 1.0
	_reach = 1.0
	_blade_damage = 1.0
	var is_skill: bool = _is_skill(attack)
	if not is_skill:
		var weapon: ItemData = Session.inventory.equipped[ItemData.Slot.WEAPON].data
		pace = weapon.get_speed()
		_reach = weapon.get_reach()
		_blade_damage = weapon.get_damage()
	_startup = roundi(attack.startup_ticks / pace)
	_active = roundi(attack.active_ticks / pace)
	_recovery = roundi(attack.recovery_ticks / pace)
	_chain_from = roundi(attack.chain_from / pace)
	if is_skill and attack.chain_from < 0:
		_chain_from = _recovery / 2
	_done_at = _startup + _active
	_already_hit.clear()
	_team.begin()
	gear.began(attack)
	_stopped_time = false
	_combo_memory = COMBO_MEMORY_TICKS
	_target = _find_target(direction, maxf(attack.aim_range, AimAssist.RANGE), attack.reaches_sky)
	var target_distance: float = -1.0
	if _target != null:
		var offset: Vector3 = _target.global_position - global_position
		offset.y = 0.0
		target_distance = offset.length()
		_direction = offset / target_distance if target_distance > 0.01 else get_facing()
	else:
		var wanted: Vector3 = _way_to(locked) if has_lock() and direction.is_zero_approx() else direction
		_direction = wanted.normalized() if not wanted.is_zero_approx() else get_facing()
	_lunge_speed = 0.0 if is_skill or attack.aim_range > 0.0 else AimAssist.lunge_distance(target_distance) * 60.0 / _startup
	_is_driven = hero.has_driven_blows and not is_skill and attack.aim_range <= 0.0 and _target != null
	_first_direction = _direction
	_drive = AimAssist.lunge_distance(target_distance) if _is_driven else 0.0
	_drive_in = minf(clampf(velocity.dot(_direction), 0.0, speed) * _startup / 60.0, 3.0 * _drive)
	# The run goes into the blow, but not through whoever is in front.
	_carry_speed = clampf(velocity.dot(_direction), 0.0, speed) * CARRY_SHARE if not is_skill and _target == null and hero.is_heavy else 0.0
	_travel_speed = 0.0
	if attack.travel > 0.0:
		# To the target, or half of the way when there is nobody.
		var way: float = clampf(target_distance - attack.stand_off - maxf((_target.hurtbox.body_radius if _target != null else 0.0) - 0.4, 0.0), 0.0, attack.travel) if target_distance >= 0.0 else attack.travel * 0.5
		if attack.stand_off < 0.0:
			way = attack.travel
		_travel_speed = way * 60.0 / maxi(_startup - attack.travel_from, 1)
	var before: float = visual.rotation.y
	_face(_direction)
	var from_shoulder: StringName = StringName("%s_shoulder" % attack.animation)
	var clip: StringName = from_shoulder if _is_shouldered and _rests_on_shoulder() and visual.has_clip(from_shoulder) else attack.animation
	_change_state(State.ATTACK)
	if hero.is_heavy:
		_aim_yaw = angle_difference(visual.rotation.y, before)
		_aim_left = 1.0
		visual.rotation.y = before
	visual.play(clip, _startup + _active + _recovery, HEAVY_BRIDGE if hero.is_heavy else LIGHT_BRIDGE, 1.0, attack.contact, maxi(_startup - 1, 2))
	if is_skill and not attack.is_quiet:
		effects.card(hero.id, &"aura", global_position, 2.4 if not attack.is_safe else 4.0, 0.0, self, (_startup + _active) / 60.0)


func _attack_tick(direction: Vector3, delta: float) -> void:
	if _attack.vanish_from > 0:
		_vanish_tick()
	if _is_gone:
		velocity = Vector3.ZERO
	elif _attack == hero.skill:
		_move(direction, hero.skill_pace, delta, false)
	elif _attack.step_back > 0.0 and _held == null and _state_ticks > _attack.back_from and _state_ticks <= _attack.back_until:
		var back: Vector3 = _direction * -_attack.step_back * 60.0 / (_attack.back_until - _attack.back_from)
		velocity = Vector3(back.x, velocity.y, back.z)
	elif _travel_speed > 0.0 and _state_ticks > _attack.travel_from and _state_ticks <= _startup:
		velocity = Vector3(_direction.x * _travel_speed, velocity.y, _direction.z * _travel_speed)
	elif _state_ticks <= _startup:
		if _is_driven:
			_track_target(delta)
		var ahead: float = (_drive_way(_state_ticks) - _drive_way(_state_ticks - 1)) * 60.0 if _is_driven else maxf(_lunge_speed, _carry_speed * (1.0 - float(_state_ticks) / CARRY_TICKS))
		velocity = Vector3(_direction.x * ahead, velocity.y, _direction.z * ahead)
	else:
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)
	var sound: StringName = &"spin" if _attack == hero.skill and _attack.vanish_from == 0 else (&"swing_heavy" if _attack.hit_stop > 2 else &"swing")
	if _state_ticks == maxi(_startup + 1 - Sounds.lead_ticks(sound), 1):
		effects.play(sound)
	visual.draw_trails(_state_ticks > _startup - 3 and _state_ticks <= _startup + _active + 3)
	if _state_ticks == _startup + 1:
		_choose_spot()
		_draw_trail()
		_show_picture()
		gear.came_out(_attack, _direction)
		_send_souls()
		if _attack.rite != "" and _attack.rite_from == 0:
			_call_rite()
		if _attack.calls_thunder:
			effects.thunder(_spot, hero.trail_color)
	if _attack.rite != "" and _attack.rite_from > 0 and _state_ticks == _attack.rite_from + 1:
		_call_rite()
	if _attack.rite == "" and _state_ticks > _startup and _state_ticks <= _startup + _active and (_attack.shots == 0 or _is_skill(_attack)):
		_strike()
	if _attack.follow != null:
		_follow_tick()
	var is_over: bool = _state_ticks >= _startup + _active + _recovery
	if is_over or (_can_chain() and not direction.is_zero_approx()):
		_change_state(State.MOVE)


## Metres done until that tick of a driven blow. It begins with the speed of the arrival and ends still.
func _drive_way(tick: int) -> float:
	var s: float = float(tick) / _startup
	return _drive * s * s * (3.0 - 2.0 * s) + _drive_in * s * (1.0 - s) * (1.0 - s)


## Metres that the body still goes in this blow.
func _blow_left() -> float:
	var speed_now: float = Vector2(velocity.x, velocity.z).length()
	if _state_ticks >= _startup:
		return speed_now * speed_now / (2.0 * acceleration)
	if _is_driven:
		return _drive - _drive_way(_state_ticks)
	if _travel_speed > 0.0:
		return _travel_speed * (_startup - maxi(_state_ticks, _attack.travel_from)) / 60.0
	var left: float = 0.0
	var last: float = 0.0
	for tick: int in range(_state_ticks + 1, _startup + 1):
		last = maxf(_lunge_speed, _carry_speed * (1.0 - float(tick) / CARRY_TICKS))
		left += last / 60.0
	return left + last * last / (2.0 * acceleration)


func _track_target(delta: float) -> void:
	if _state_ticks > _startup - TRACK_ENDS or not is_instance_valid(_target) or not _target.is_alive():
		return
	var to: Vector3 = Vector3(_target.global_position.x - global_position.x, 0.0, _target.global_position.z - global_position.z)
	if to.length() < 0.1:
		return
	var turned: float = _first_direction.signed_angle_to(_direction, Vector3.UP)
	var wanted: float = clampf(_first_direction.signed_angle_to(to, Vector3.UP), -TRACK_LIMIT, TRACK_LIMIT)
	_direction = _first_direction.rotated(Vector3.UP, move_toward(turned, wanted, TRACK_SPEED * delta))
	if _aim_left <= 0.0:
		_face(_direction)


## The body sinks in its own shadow, the shadow runs, and he stands up at the end of the way.
func _melt_tick() -> void:
	if _state_ticks == MELT_BACK:
		visual.flash(MELT_COLOR, MELT_UP - MELT_BACK + 2, true)
		effects.card(hero.id, &"dodge", global_position + Vector3.UP, 2.4)
		effects.shadow_puff(global_position, 8)
	visual.visible = _state_ticks <= MELT_GONE or _state_ticks > MELT_BACK
	var deep: float = smoothstep(0.0, MELT_GONE, _state_ticks) - smoothstep(MELT_BACK, MELT_UP, _state_ticks)
	visual.position.y = -MELT_DEPTH * deep


## The body goes ahead unseen. The shades that stay run through the clip of the dodge, so each one is a moment of it.
func _haunt_tick() -> void:
	if HAUNT_SHADES.has(_state_ticks):
		effects.shade(visual, hero.trail_color, 0.5, 0.05)
	if _state_ticks == HAUNT_BACK:
		visual.flash(MELT_COLOR, 7, true)
		effects.shadow_puff(global_position, 9)
		effects.glow(hero.id, global_position + Vector3.UP, 0.8, 0.2)
	visual.visible = _state_ticks < HAUNT_GONE or _state_ticks >= HAUNT_BACK


## Gone, he crosses to the other side of the target. The camera goes along, so the way is smooth.
func _vanish_tick() -> void:
	if _state_ticks == _attack.vanish_from:
		_is_gone = true
		_gone_from = global_position
		collision_mask = DODGE_MASK
		visual.visible = false
		_leave_shadow()
	if not _is_gone:
		return
	var share: float = clampf(float(_state_ticks - _attack.vanish_from) / maxi((_attack.enters_in if _attack.enters_in > 0 else _attack.vanish_until - _attack.vanish_from) - 1, 1), 0.0, 1.0)
	# Who is already there does not follow the body any more.
	var goal: Vector3 = _gone_to if _attack.enters_in > 0 and _state_ticks > _attack.vanish_from + _attack.enters_in else _way_out()
	_gone_to = goal
	global_position = _gone_from.lerp(goal, smoothstep(0.0, 1.0, share))
	if _state_ticks < _attack.vanish_until:
		return
	var body: Vector3 = _toss_from + _toss_way * _toss_reach if _held != null else _target.global_position if is_instance_valid(_target) else goal + _direction
	var back: Vector3 = Vector3(body.x - global_position.x, 0.0, body.z - global_position.z)
	if back.length() > 0.05:
		_direction = back.normalized()
	_face(_direction)
	_last_yaw = visual.rotation.y
	_show_again()
	_leave_shadow()


func _show_again() -> void:
	if (hero.melts or hero.haunts or hero.step != "") and state == State.DODGE:
		visual.visible = true
		visual.position.y = 0.0
	if not _is_gone:
		return
	_is_gone = false
	visual.visible = true
	collision_mask = WALK_MASK


func _leave_shadow() -> void:
	effects.play(&"dodge")
	effects.card(hero.id, &"dodge", global_position + Vector3.UP, 2.6)
	effects.shadow_puff(global_position, 10)


## The place on the other side, the near side when a wall or a hole is there, or where he already is.
func _way_out() -> Vector3:
	var way: Vector3 = _toss_way if _held != null else _direction
	if _held == null and (not is_instance_valid(_target) or not _target.is_alive()):
		var ahead: Vector3 = _gone_from + way * _attack.crosses_empty
		return ahead if _can_stand(ahead) else _gone_from
	var body: Vector3 = _toss_from + way * _toss_reach if _held != null else _target.global_position
	body.y = _gone_from.y if _held != null else body.y
	var wide: float = 0.0 if _held != null else maxf(_target.hurtbox.body_radius - 0.4, 0.0)
	var past: Vector3 = body + way * (_attack.crosses + wide * signf(_attack.crosses))
	if _can_stand(past):
		return past
	var before: Vector3 = body - way * (absf(_attack.crosses) + wide)
	return before if _can_stand(before) else _gone_from


func _can_stand(where: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	if not HitQuery.is_clear(space, _gone_from, where) or test_move(Transform3D(global_basis, where + Vector3.UP * 0.12), Vector3.ZERO):
		return false
	return not space.intersect_ray(PhysicsRayQueryParameters3D.create(where + Vector3.UP, where + Vector3.DOWN * 0.8, HitQuery.WORLD_MASK)).is_empty()


## True when the hero can stand there and no wall is between it and the other place.
func fits_from(place: Vector3, where: Vector3) -> bool:
	_gone_from = place
	return _can_stand(where)


## Out of one place and into another in the same moment. The camera goes after it instead of jumping too.
func appear_at(where: Vector3, direction: Vector3) -> void:
	camera_slip += global_position - where
	global_position = where
	velocity = Vector3.ZERO
	turn_at_once(direction)
	reset_physics_interpolation()
	visual.reset_physics_interpolation()


## Ticks of the blow of now until it counts.
func blow_ticks() -> int:
	return _startup


## The blow of now starts to count only in that tick of the ability.
func hold_blow(ticks: int) -> void:
	_startup = _attack.rite_from + ticks
	_done_at = _startup + _active


func turn_at_once(direction: Vector3) -> void:
	_direction = direction
	_aim_left = 0.0
	_face(direction)


## Up and over, as a thrown stone, until the second blow.
func _carry_in_the_air() -> void:
	var share: float = clampf((_state_ticks - _startup + Engine.get_physics_interpolation_fraction() - 1.0) / _attack.follow_held_ticks, 0.0, 1.0)
	var up: float = _attack.toss_height * 4.0 * share * (1.0 - share) + 0.35 * share
	_held_lift = smoothstep(0.0, 0.6, share) * 0.8
	_held.carry(_toss_from + _toss_way * _toss_reach * share + Vector3.UP * up, -_toss_way, _held_lift)


## Also right before each picture, when the clip has already moved the blade.
func _carry() -> void:
	if _held == null or not is_instance_valid(_held) or not _held.is_alive():
		return
	if _attack.toss_reach > 0.0:
		_carry_in_the_air()
		return
	var way: Vector3 = visual.blade_way()
	_held_lift = maxf(LYING if _state_ticks > _startup + _attack.follow_held_ticks - SLIDE_TICKS else 0.0, clampf(asin(clampf(way.y, -1.0, 1.0)) / (PI * 0.5), 0.0, 1.0))
	var slid: float = clampf(float(_state_ticks - _startup - _attack.follow_held_ticks + SLIDE_TICKS) / SLIDE_TICKS, 0.0, 1.0)
	_held.carry(visual.blade_point(HOLD_ALONG + SLIDE * slid), -_direction, _held_lift)


## The body on the blade goes with it, until the second blow throws it.
func _follow_tick() -> void:
	_carry()
	var after: int = _attack.follow_held_ticks if _held != null else _attack.follow_ticks
	if _pierced == null or _state_ticks != _startup + 1 + after:
		return
	var target: Hurtbox = _pierced
	var thrown: Enemy = _held
	_pierced = null
	_held = null
	_done_at = _state_ticks
	if not is_instance_valid(target):
		return
	_stopped_time = false
	_spot = global_position
	visual.draw_trails(true)
	effects.play(&"swing_heavy")
	_land(target, _attack.follow, _direction, 1.0, 0)
	if thrown != null:
		gear.threw(thrown)


func _pierce(target: Hurtbox) -> void:
	var enemy: Enemy = target.owner as Enemy
	if enemy == null or not enemy.is_alive():
		return
	_pierced = target
	if not enemy.can_be_held():
		return
	_toss_from = enemy.visual.bone_point(&"spine")
	_toss_way = _direction
	_toss_reach = _attack.toss_reach
	while _toss_reach > 0.5 and not HitQuery.is_clear(get_world_3d().direct_space_state, global_position, global_position + _direction * (_toss_reach + 1.6)):
		_toss_reach -= 0.5
	enemy.hold()
	_held = enemy
	_held_lift = 0.0
	_recovery = _attack.held_recovery_ticks
	visual.swap(_attack.held_animation, _startup + _active + _recovery - _state_ticks)


## The target may have walked since the blow began.
func _choose_spot() -> void:
	_spot = global_position + _direction * _attack.ahead
	if not _attack.at_target:
		return
	_spot += _direction * minf(_attack.aim_range, 4.0)
	if is_instance_valid(_target) and _target.is_alive() and far_to(_target) <= _attack.aim_range + 1.0:
		_spot = _target.global_position


## The picture of the class, in the tick in which the blow starts to count.
func _show_picture() -> void:
	if _attack.fx_cast == &"":
		return
	var yaw: float = ViewMath.facing_yaw(_direction)
	var where: Vector3 = global_position + _direction * 1.5 + Vector3.UP * 1.15
	match _attack.fx_place:
		AttackData.Place.HANDS:
			where = visual.striking_point(_attack.animation, _direction)
		AttackData.Place.LEFT_HAND:
			where = visual.bone_point(&"hand_l") + _direction * 0.25
		AttackData.Place.SELF_FLOOR:
			where = effects.ground(_spot)
		AttackData.Place.TARGET:
			where = _spot + Vector3.UP * 1.1
		AttackData.Place.TARGET_FLOOR:
			# What rises from the ground is shown there, also under who flies.
			where = effects.ground(_spot, 40.0 if _attack.rite != "" else 4.0) if _attack.at_target else effects.ground(global_position + _direction * 1.9)
	effects.card(hero.id, _attack.fx_cast, where, _attack.fx_size, yaw if where.y - global_position.y < 0.5 else 0.0)
	if _attack.hit_stop > 2:
		effects.glow(hero.id, where + Vector3.UP * 0.8, 1.0, 0.25)
	if _attack.at_target and _attack.knockback < 0.0:
		effects.soul_way(where, self, 1.2)


## Souls leave the point of the staff. One goes to the target, the others to whoever is near.
func _send_souls() -> void:
	if _attack.shots == 0:
		return
	var point: Node3D = visual.tip()
	var from: Vector3 = point.global_position if point != null else global_position + Vector3.UP * 1.6
	var targets: Array[Enemy] = _around(_attack.reach)
	if is_instance_valid(_target) and _target.is_alive():
		targets.erase(_target)
		targets.push_front(_target)
	for i: int in _attack.shots:
		var soul: SoulShot = SoulShot.new()
		var side: float = 0.0 if _attack.shots == 1 else lerpf(-0.8, 0.8, float(i) / (_attack.shots - 1))
		var way: Vector3 = _direction.rotated(Vector3.UP, side) + Vector3.UP * (0.25 if _attack.shots > 1 else 0.0)
		if _attack == hero.skill:
			way = Vector3.FORWARD.rotated(Vector3.UP, TAU * i / _attack.shots) + Vector3.UP * 0.8
		var goal: Enemy = targets[i % targets.size()] if not targets.is_empty() else null
		if goal != null and _attack.shots == 1:
			way = goal.global_position + Vector3.UP * minf(goal.data.height * 0.55, 1.8) - from
		soul.setup(_attack, hero.id, effects, way, goal, _soul_strike)
		soul.position = from
		effects.add_child(soul)


func _around(reach: float) -> Array[Enemy]:
	var near: Array[Enemy] = []
	for enemy: Enemy in _lockable(false):
		if enemy.global_position.distance_to(global_position) <= reach:
			near.append(enemy)
	near.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position))
	return near


## A soul is weaker inside an ability, because the circle has already hit.
func _soul_strike(target: Hurtbox, attack: AttackData, way: Vector3) -> void:
	var share: float = 0.35 if attack == hero.skill else 1.0 / attack.shots if attack.shots > 1 else 1.0
	_land(target, attack, way, share if attack == hero.skill or attack.shots == 1 else share * 1.4, 0)


func _draw_trail() -> void:
	# The blade already leaves its own light behind.
	var power: float = 0.45 if visual.has_trails() else 1.0
	var might: StatusComponent.Slot = status.slot_of(BuffData.Kind.MIGHT)
	if might != null and might.buff.look != null:
		power *= might.buff.look.trail_light
	match _attack.trail:
		AttackData.Trail.SLASH:
			effects.slash(global_position, _direction, _attack.radius * _reach, _attack.arc_deg, hero.combo.find(_attack) % 2 == 1, _attack.hit_stop > 2, hero.trail_color, power)
		AttackData.Trail.PUNCH:
			effects.punch(global_position + _direction * 1.05 + Vector3.UP * 1.35, _direction, _attack.hit_stop > 2, hero.trail_color)
		AttackData.Trail.QUAKE:
			effects.quake(_spot if _attack.ahead > 0.0 else global_position + _direction * 0.55, _attack.radius, &"brute_slam", hero.trail_color)
			if _attack.scar > 0.0:
				var broken: Vector3 = global_position + _direction * 0.55
				effects.scars.break_at(broken, _attack.scar, _attack.scar_ticks / 60.0)
				if _attack.scar_gives != null:
					WarGround.open(effects, effects.ground(broken), _attack.scar * 1.15, _attack.scar_ticks, _attack.scar_gives, status)
		AttackData.Trail.CRASH:
			effects.crash(global_position + _direction * 2.1, _direction)
		AttackData.Trail.CROSS:
			for turned: bool in [false, true]:
				effects.slash(global_position, _direction, _attack.radius * _reach, _attack.arc_deg, turned, false, hero.trail_color, power * 0.7)
		AttackData.Trail.REAP:
			effects.reap(global_position, _direction, _attack.radius * _reach, _attack.arc_deg, hero.combo.find(_attack) % 2 == 1, hero.trail_color)
		AttackData.Trail.FELL:
			effects.fell(global_position, _direction, _attack.radius * _reach, hero.trail_color)
		AttackData.Trail.RAZOR:
			var is_left: bool = hero.combo.find(_attack) % 2 == 1
			effects.razor(global_position, _direction, _attack.radius * _reach, _attack.arc_deg + 30.0, is_left, 0.42 if is_left else -0.42, hero.trail_color)
		AttackData.Trail.RAZOR_CROSS:
			for turned: bool in [false, true]:
				effects.razor(global_position, _direction, _attack.radius * _reach, _attack.arc_deg + 20.0, turned, 0.62 if turned else -0.62, hero.trail_color)
		AttackData.Trail.BOLT:
			var point: Node3D = visual.tip()
			effects.bolt(point.global_position if point != null else global_position + Vector3.UP * 1.4, _direction, 0.6, hero.trail_color)


func _strike() -> void:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var found: Array[Hurtbox] = HitQuery.find(space, _spot, _direction,
			_attack.radius * _reach, _attack.arc_deg, HitQuery.ENEMY_HURTBOX_MASK)
	for target: Hurtbox in found:
		if _already_hit.has(target) or (_attack.most_targets > 0 and _already_hit.size() >= _attack.most_targets):
			continue
		_already_hit.append(target)
		var push: Vector3 = target.global_position - global_position
		push.y = 0.0
		_land(target, _attack, push.normalized() if push.length() > 0.05 else _direction, 1.0, _already_hit.size() - 1)
		if _attack.follow != null:
			_pierce(target)


func _call_rite() -> void:
	var rite: Rite = _own_script(_attack.rite).new()
	effects.add_child(rite)
	rite.begin(self, _attack, _spot, _direction)


## What only this class has. It stays loaded, so that the game does not stop when it is used for the first time.
func _own_script(path: String) -> GDScript:
	if not _own_scripts.has(path):
		_own_scripts[path] = load(path) as GDScript
	return _own_scripts[path]


## A blow that a rite lands by itself, from its own place.
func strike_from(target: Hurtbox, attack: AttackData, push: Vector3, from: Vector3, order: int) -> void:
	var before: Vector3 = _spot
	_spot = from
	_stopped_time = _stopped_time and order > 0
	_land(target, attack, push, 1.0, order)
	_spot = before


## One blow on one body: damage, pause, shake, picture and sound, each of them once in an attack.
func _land(target: Hurtbox, attack: AttackData, push: Vector3, share: float, order: int) -> void:
	if attack != _last_attack or attack.shots > 0:
		_last_attack = attack
		if attack.shots > 0:
			_stopped_time = false
	if target != null:
		var struck: Enemy = target.owner as Enemy
		var critical: bool = gear.is_certain(struck, attack) or randf() < minf(CRIT_CHANCE + Session.build.crit() + gear.crit(struck), CRIT_MOST)
		var amount: float = Session.get_attack() * (attack.damage + gear.more_damage(attack)) * _blade_damage * share * (CRIT_MULT if critical else 1.0)
		amount *= gear.power(attack)
		amount *= 1.0 + wing_powers.might()
		if attack == _ambush_blow:
			amount *= _ambush
		var is_in_the_back: bool = hero.back_mult > 1.0 and struck != null and _is_behind(struck)
		if is_in_the_back:
			amount *= hero.back_mult
		if struck != null and struck.level > 0:
			amount *= Formulas.level_edge(Session.level, struck.level)
		var breach: Breach = struck.breach if struck != null else null
		amount *= _team.power(breach, attack)
		var closes: bool = _team.closing(breach, attack) > 1.0
		amount *= Session.build.power(float(health.health) / health.max_health,
				float(struck.health.health) / struck.health.max_health if struck != null else 1.0, closes)
		if struck != null:
			amount *= struck.frailty()
		if attack.follow != null and struck != null and struck.can_be_held():
			# Nobody dies on the point: the throw decides it.
			amount = minf(amount, struck.health.health - 1)
		var is_metal: bool = struck != null and struck.data.is_armored
		var hit: Hit = Hit.new(roundi(amount), push, attack.knockback, false, critical, _is_skill(attack))
		hit.shoves = hero.combo.has(attack)
		if not target.take(hit.strike_from(attack, _spot, share)):
			return
		var killed: bool = struck != null and not struck.is_alive()
		_team.open_ticks = gear.breach_ticks()
		_team.landed(breach, attack, not killed)
		gear.landed(struck, attack, critical, closes, order)
		if struck != null:
			wing_powers.landed(killed)
		if killed:
			_reap_build(critical)
		if closes and Session.build.has_last(Build.Path.RUPTURE):
			_blast(target.global_position, struck)
		var impact: Impact = Impact.of(attack, struck.data.mass if struck != null else 1.0, critical, killed)
		var where: Vector3 = target.global_position + Vector3.UP * 1.1
		if attack.fx_hit != &"" and order < 4:
			effects.card(hero.id, attack.fx_hit, where - push * 0.25, attack.fx_hit_size, randf() * TAU)
		if attack.trail in [AttackData.Trail.REAP, AttackData.Trail.FELL] and order < 4:
			effects.cleave(where, 3.0 if attack.hit_stop > 4 else 2.4, PI * 0.5 if attack.trail == AttackData.Trail.FELL else (0.35 if hero.combo.find(attack) % 2 == 1 else -0.35), hero.trail_color)
		elif attack.trail in [AttackData.Trail.RAZOR, AttackData.Trail.RAZOR_CROSS] and order < 3:
			var lean: float = 0.6 if hero.combo.find(attack) % 2 == 1 else -0.6
			effects.cleave(where, 1.7, lean, hero.trail_color)
			if attack.trail == AttackData.Trail.RAZOR_CROSS:
				effects.cleave(where, 2.1, -lean, hero.trail_color)
		if is_in_the_back and order < 4:
			effects.back_blow(where, hero.trail_color, attack == _ambush_blow)
		if critical:
			effects.card(hero.id, &"debuff", effects.ground(target.global_position) if hero.id in [&"warrior", &"fighter", &"algoz"] else where, 1.9)
			effects.glow(hero.id, where, 1.4, 0.2)
		if killed and order < 3:
			effects.card(hero.id, &"death", where, 2.3)
		_feel(impact)
		if not _stopped_time:
			_stopped_time = true
			effects.play(&"hit_armor" if is_metal else &"hit")
			if critical or attack.hit_stop > 2:
				effects.play(&"hit_heavy")
			landed_hit.emit(critical or attack.hit_stop > 2)
			Rumble.play(Rumble.Kind.HEAVY if critical or attack.hit_stop > 2 else Rumble.Kind.LIGHT)


## A breach that an item opens. False when the enemy does not accept one now.
func open_breach(enemy: Enemy) -> bool:
	_team.open_ticks = gear.breach_ticks()
	return _team.open(enemy.breach)


## Who the blow of now looks for, or null.
func aimed_at() -> Enemy:
	return _target if is_instance_valid(_target) and _target.is_alive() else null


## Before this blow comes out.
func is_preparing(attack: AttackData) -> bool:
	return state == State.ATTACK and _attack == attack and _state_ticks <= _startup


## What the build gives for a death.
func _reap_build(critical: bool) -> void:
	if Session.build.has_first(Build.Path.BLOOD) and not is_dead() and health.health < health.max_health:
		heal(Build.KILL_HEAL)
	if critical and Session.build.has_last(Build.Path.EXECUTIONER):
		# the strongest ability keeps its own time
		for i: int in skill_ticks.size() - 1:
			skill_ticks[i] = floori(skill_ticks[i] * Build.CRIT_KILL_RECHARGE)


## An explosion of the build. At most two in each second, and it never begins another.
func _blast(where: Vector3, but: Enemy = null) -> void:
	if _blast_wait > 0:
		return
	_blast_wait = 30
	effects.quake(effects.ground(where), Build.BLAST_REACH, &"hit_heavy")
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy == but or not enemy.is_alive() or enemy.global_position.distance_to(where) > Build.BLAST_REACH:
			continue
		var way: Vector3 = enemy.global_position - where
		way = Vector3(way.x, 0.0, way.z).normalized() if Vector2(way.x, way.z).length() > 0.05 else Vector3.FORWARD
		var edge: float = Formulas.level_edge(Session.level, enemy.level) if enemy.level > 0 else 1.0
		enemy.hurtbox.take(Hit.new(roundi(Session.get_attack() * Build.BLAST * edge), way, 3.0))


func _on_buff_ended(buff: BuffData, is_broken: bool) -> void:
	if is_broken and buff.kind == BuffData.Kind.GUARD and Session.build.has_last(Build.Path.WALL) and not is_dead():
		_blast.call_deferred(global_position)


## The blow came from the back third of where the enemy looks.
func _is_behind(enemy: Enemy) -> bool:
	var from: Vector3 = _spot - enemy.global_position
	from.y = 0.0
	return from.length() > 0.1 and enemy.get_facing().angle_to(from) > deg_to_rad(120.0)


## The pause and the shake belong to the screen of whoever plays.
func _feel(impact: Impact) -> void:
	HitStop.request(impact.stop_ticks)
	effects.shake(impact.shake)


## Meters done by the roll at the end of a tick.
func _dodge_path(tick: int) -> float:
	if hero.melts:
		return DODGE_DISTANCE * smoothstep(MELT_GONE - 2, DODGE_SAFE_TICKS, tick)
	if hero.haunts:
		return DODGE_DISTANCE * smoothstep(0.0, HAUNT_BACK + 2, tick)
	if hero.darts:
		return DODGE_DISTANCE * (1.0 - pow(1.0 - clampf(float(tick - DART_FROM) / (DART_TO - DART_FROM), 0.0, 1.0), 1.7))
	var share: float = float(tick) / DODGE_TICKS
	return DODGE_DISTANCE * share * (DODGE_PUSH + (1.0 - DODGE_PUSH) * share)


func _way_to(enemy: Enemy) -> Vector3:
	var way: Vector3 = enemy.global_position - global_position
	way.y = 0.0
	return way.normalized() if way.length() > 0.05 else get_facing()


func _toggle_lock() -> void:
	if has_lock():
		_lock(null)
		effects.play(&"lock_off")
	elif not is_dead():
		_lock_someone()
		if locked != null:
			effects.play(&"lock_on")


func _lock(enemy: Enemy) -> void:
	locked = enemy
	_is_locking = enemy != null
	_hidden_ticks = 0


## Who is on the screen comes first. Among them, the strong one that is near, or the nearest.
func _lock_someone() -> void:
	var enemies: Array[Enemy] = _lockable(true)
	if enemies.is_empty():
		enemies = _lockable(false)
	var strong: Array[bool] = []
	for enemy: Enemy in enemies:
		strong.append(enemy.data.stagger != EnemyData.Stagger.ALWAYS)
	var best: int = TargetLock.pick(_offsets(enemies), strong)
	_lock(enemies[best] if best >= 0 else null)
	_stick_rested = false


func _lockable(on_screen: bool) -> Array[Enemy]:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var enemies: Array[Enemy] = []
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if on_screen and camera != null and not camera.is_position_in_frustum(enemy.global_position + Vector3.UP):
			continue
		if HitQuery.is_clear(space, global_position, enemy.global_position):
			enemies.append(enemy)
	return enemies


func _offsets(enemies: Array[Enemy]) -> Array[Vector3]:
	var offsets: Array[Vector3] = []
	for enemy: Enemy in enemies:
		offsets.append(enemy.global_position - global_position)
	return offsets


## Passes to the next enemy when the target falls and lets go of who is far or hidden.
func _update_lock() -> void:
	if not _is_locking:
		return
	if is_dead():
		_lock(null)
	elif not has_lock():
		_lock_someone()
	else:
		var is_seen: bool = HitQuery.is_clear(get_world_3d().direct_space_state, global_position, locked.global_position)
		_hidden_ticks = 0 if is_seen else _hidden_ticks + 1
		if _hidden_ticks > TargetLock.HIDDEN_TICKS or locked.global_position.distance_to(global_position) > TargetLock.LOSE_RANGE:
			_lock(null)
		else:
			_switch_lock()


## A flick of the right stick, or the mouse wheel, changes the target.
func _switch_lock() -> void:
	var push: float = input.side_push()
	var side: int = int(input.asks(&"lock_right")) - int(input.asks(&"lock_left"))
	if absf(push) < 0.3:
		_stick_rested = true
	elif absf(push) > 0.7 and _stick_rested:
		_stick_rested = false
		side = signi(roundi(push))
	if side == 0:
		return
	var enemies: Array[Enemy] = _lockable(false)
	if not enemies.has(locked):
		enemies.append(locked)
	var next: int = TargetLock.beside(_offsets(enemies), enemies.find(locked), side)
	if next >= 0:
		_lock(enemies[next])
		effects.play(&"lock_on")


## The height of who flies does not count, and it counts as nearer: it goes round and never waits within reach.
func far_to(enemy: Enemy) -> float:
	var way: Vector3 = enemy.global_position - global_position
	if enemy.is_over(global_position):
		return maxf(Vector2(way.x, way.z).length() - SKY_GIVES, 0.0)
	return way.length()


## Who flies near enough to be looked for in the sky, or null.
func sky_foe() -> Enemy:
	if has_lock():
		return locked if locked.is_over(global_position) else null
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy != null and enemy.is_over(global_position) and far_to(enemy) <= TargetLock.RANGE:
			return enemy
	return null


## A blow of the ground does not look for who flies.
func _find_target(direction: Vector3, reach: float = AimAssist.RANGE, in_sky: bool = true) -> Enemy:
	if has_lock() and far_to(locked) <= reach and (in_sky or not locked.is_over(global_position)):
		return locked
	var wanted: Vector3 = _way_to(locked) if has_lock() and direction.is_zero_approx() else direction
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var enemies: Array[Enemy] = []
	var offsets: Array[Vector3] = []
	var seen: Array[bool] = []
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		var offset: Vector3 = enemy.global_position - global_position
		if enemy.is_over(global_position):
			if not in_sky:
				continue
			offset = _way_to(enemy) * maxf(far_to(enemy), 0.1)
		if offset.length() > reach or not HitQuery.is_clear(space, global_position, enemy.global_position):
			continue
		enemies.append(enemy)
		offsets.append(offset)
		seen.append(camera == null or camera.is_position_in_frustum(enemy.global_position + Vector3.UP))
	# Without a direction, whoever is on screen comes first.
	if wanted.is_zero_approx() and seen.has(true):
		for i: int in range(enemies.size() - 1, -1, -1):
			if not seen[i]:
				enemies.remove_at(i)
				offsets.remove_at(i)
	var current: int = enemies.find(_target) if is_instance_valid(_target) else -1
	var best: int = AimAssist.pick(wanted, offsets, current, reach)
	return enemies[best] if best >= 0 else null


func _update_ring(direction: Vector3) -> void:
	if Engine.get_physics_frames() % 4 == 0 and state == State.MOVE:
		_target = _find_target(direction)
	var has_target: bool = is_instance_valid(_target) and _target.is_alive() and state != State.DEAD and _target != locked
	_ring.visible = has_target and _target.state != Enemy.State.HELD
	if has_target:
		_ring.global_position = _target.global_position + Vector3.UP * 0.04
	_marker.visible = has_lock() and state != State.DEAD
	if _marker.visible:
		_marker.global_position = locked.global_position + Vector3.UP * locked.data.height * 0.62


## A light push on the stick, or the walk key, walks. The steps follow the speed on the ground.
func _play_steps(push: float) -> void:
	_stop_ticks = maxi(_stop_ticks - 1, 0)
	if is_zero_approx(push):
		if _stance_ticks > 0:
			return
		if _was_running:
			_stop_ticks = STOP_TICKS
			var stop: StringName = &"stop_shoulder" if _rests_on_shoulder() else &"stop"
			visual.play(stop if is_armed else &"stop_relax", STOP_TICKS, HEAVY_BRIDGE if hero.is_heavy else 0.07)
		elif _stop_ticks == 0:
			_stand_still()
		_was_running = false
	elif hero.blends_steps:
		_stride_ahead(push * speed * status.pace())
	elif push <= WALK_LIMIT:
		visual.play(_clip(&"walk"), 0, 0.15, push * speed * status.pace() / WALK_CLIP_SPEED)
	else:
		visual.play(_clip(&"run"), 0, 0.12, push * speed * status.pace() / RUN_CLIP_SPEED)
	# A tap is not a run: only who got to running has something to brake.
	_was_running = push > WALK_LIMIT if not hero.blends_steps else _run_share(push * speed * status.pace()) > 0.5
	if push > 0.0:
		_stop_ticks = 0
		# walking and running carry it there too
		_is_shouldered = true


func _stride_ahead(pace: float) -> void:
	var runs: float = _run_share(pace)
	var walk: StringName = _clip(&"walk")
	var run: StringName = _clip(&"run")
	visual.stride({walk: 1.0 - runs, run: runs} as Dictionary[StringName, float],
			{walk: WALK_CLIP_SPEED, run: RUN_CLIP_SPEED} as Dictionary[StringName, float], pace)
	visual.steer_steps(Vector3(velocity.x, 0.0, velocity.z), pace, _twist)


## From 0, only walking, to 1, only running.
func _run_share(pace: float) -> float:
	return clampf(inverse_lerp(GAITS.x, GAITS.y, pace), 0.0, 1.0)


## What the feet do: they follow the ground, and when the body turns almost on the spot they step around.
func _steps_of(direction: Vector3) -> float:
	var push: float = direction.length()
	if not hero.is_heavy or is_zero_approx(push):
		return push
	var pace: float = Vector2(velocity.x, velocity.z).length() / speed
	return clampf(maxf(pace, absf(_twist) * 0.045), minf(push, WALK_FACTOR * 0.6), push)


func _lean(delta: float) -> void:
	var turning: float = angle_difference(_last_yaw, visual.rotation.y) / delta
	_last_yaw = visual.rotation.y
	var share: float = clampf(Vector2(velocity.x, velocity.z).length() / speed, 0.0, 1.0) if state == State.MOVE else 0.0
	var wanted: float = clampf(turning * LEAN * share, -LEAN_LIMIT, LEAN_LIMIT)
	var ground: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	if hero.is_heavy:
		# What pushes him is measured in the world: only turning the body is not a start nor a stop.
		var feels: float = 1.0 if state == State.MOVE else (0.5 if state == State.ATTACK and not _is_gone else 0.0)
		var push: Vector3 = (ground - _last_ground) / delta * feels
		_pitching = TurnLead.spring(_pitching, clampf(-push.dot(get_facing()) * PITCH, -PITCH_LIMIT, PITCH_LIMIT * 0.8), SWAY_PULL, SWAY_CALM, delta)
		_banking = TurnLead.spring(_banking, clampf(-push.dot(visual.global_basis.x) * BANK, -BANK_LIMIT, BANK_LIMIT), SWAY_PULL, SWAY_CALM, delta)
		visual.lean(Vector2(_pitching.x, _banking.x), share, state == State.MOVE and ground.length() < 0.3 and is_on_floor())
	else:
		_banking.x = lerpf(_banking.x, wanted, 1.0 - exp(-10.0 * delta))
		var push: float = -((ground - _last_ground) / delta).dot(get_facing()) if hero.leans_in_parts and state == State.MOVE else 0.0
		_pitching = TurnLead.spring(_pitching, clampf(push * PITCH, -PITCH_LIMIT, PITCH_LIMIT * 0.8), SWAY_PULL, SWAY_CALM, delta)
		visual.lean(Vector2(_pitching.x, _banking.x), share, state == State.MOVE and ground.length() < 0.3 and is_on_floor())
	_last_ground = ground
	if state != State.MOVE or _turn_left_tick != Engine.get_physics_frames():
		_turn_left = 0.0
	visual.lead_turn(_turn_left)
	if hero.turns_on_foot:
		visual.look_aside(_look_from_here())


func _move(direction: Vector3, factor: float, delta: float, turn: bool = true) -> void:
	if hero.is_heavy and turn and not direction.is_zero_approx():
		_move_heavy(direction, factor, delta)
		return
	_twist = 0.0
	var ground: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	ground = ground.move_toward(direction * speed * factor, (HEAVY_BRAKE if hero.is_heavy else acceleration) * delta)
	velocity = Vector3(ground.x, velocity.y, ground.z)
	if turn and not direction.is_zero_approx():
		var left: float = angle_difference(visual.rotation.y, ViewMath.facing_yaw(direction))
		var step: float = signf(left) * minf(minf(turn_speed, absf(left) * LIGHT_TURN + 1.0) * delta, absf(left))
		visual.rotation.y += step
		if hero.turns_on_foot:
			_twist = step / delta
		_note_turn(left)


## With the eyes on a locked enemy: the head and the chest go first, and the feet step around.
func _turn_standing(yaw: float, delta: float) -> void:
	var left: float = angle_difference(visual.rotation.y, yaw)
	var step: float = clampf(left, -turn_speed * 0.4 * delta, turn_speed * 0.4 * delta)
	visual.rotation.y += step
	if hero.turns_on_foot and absf(left) > 0.02:
		_note_turn(left - step)
		visual.step_around(left - step, turn_speed * 0.4)


## Who stands without a lock looks at the enemy that is near, or else to where the camera looks. What is behind him he does not see.
func _look_from_here() -> float:
	if state != State.MOVE or not has_controls or has_lock() or Vector2(velocity.x, velocity.z).length() > 0.3:
		_is_looking = false
		return 0.0
	var yaw: float = view_yaw
	if is_instance_valid(_target) and _target.is_alive():
		yaw = ViewMath.facing_yaw(_way_to(_target))
	var turn: float = angle_difference(visual.rotation.y, yaw)
	_is_looking = absf(turn) < (LOOKS_TO if _is_looking else LOOKS_FROM)
	return turn if _is_looking else 0.0


func _note_turn(left: float) -> void:
	_turn_left = left
	_turn_left_tick = Engine.get_physics_frames()


## The feet push where the body looks: to go back he brakes, turns over the planted foot and starts again.
func _move_heavy(direction: Vector3, factor: float, delta: float) -> void:
	var push: float = direction.length()
	var left: float = angle_difference(visual.rotation.y, ViewMath.facing_yaw(direction))
	var fastest: float = lerpf(HEAVY_TURN.x, HEAVY_TURN.y, smoothstep(WALK_FACTOR, 1.0, push))
	# The turn begins and ends softly.
	var wanted: float = signf(left) * minf(fastest, sqrt(2.0 * HEAVY_TWIST * absf(left)))
	_twist = move_toward(_twist, wanted, HEAVY_TWIST * delta)
	var step: float = _twist * delta
	if absf(step) >= absf(left) and signf(step) == signf(left):
		step = left
		_twist = 0.0
	visual.rotation.y += step
	left -= step
	_note_turn(left)
	var way: Vector3 = get_facing().rotated(Vector3.UP, left * 0.5) if absf(left) < 2.6 else get_facing()
	var faces: float = smoothstep(-0.25, 0.85, cos(left))
	var goal: Vector3 = way * push * speed * factor * faces
	if hero.turns_on_foot:
		goal += direction * speed * factor * BACK_STEP * (1.0 - faces)
	var ground: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var is_braking: bool = goal.length_squared() < ground.length_squared() or goal.dot(ground) < 0.0
	ground = ground.move_toward(goal, (HEAVY_BRAKE if is_braking else HEAVY_START) * delta)
	velocity = Vector3(ground.x, velocity.y, ground.z)


func _hurt_clip() -> StringName:
	_know_moves()
	if hero.hurt_path == "":
		return &"hurt"
	return &"hurt_back" if _was_struck_behind else &"hurt_front"


## Taught before the fight. Another body of the same class, from a skin, learns it again.
func _know_moves() -> void:
	if hero.hurt_path != "" and not visual.has_clip(&"hurt_front"):
		visual.learn(load(hero.hurt_path) as PackedScene, ["hips", "grip_r"])
	if hero.strafe_path != "" and not visual.has_clip(&"run_r"):
		visual.learn(load(hero.strafe_path) as PackedScene, ["hips", "grip_r"])


func _strafes(direction: Vector3) -> bool:
	return hero.strafe_path != "" and is_armed and has_lock() and not direction.is_zero_approx()


## The eyes and the chest stay on the enemy and the feet go where they are told.
func _strafe(direction: Vector3, factor: float, delta: float) -> void:
	_know_moves()
	var push: float = direction.length()
	var ahead: Vector3 = _way_to(locked)
	var left: float = angle_difference(visual.rotation.y, ViewMath.facing_yaw(ahead))
	var wanted: float = signf(left) * minf(HEAVY_TURN.y, sqrt(2.0 * HEAVY_TWIST * absf(left)))
	_twist = move_toward(_twist, wanted, HEAVY_TWIST * delta)
	var step: float = _twist * delta
	if absf(step) >= absf(left) and signf(step) == signf(left):
		step = left
		_twist = 0.0
	visual.rotation.y += step
	_note_turn(left - step)
	var go: Vector3 = direction / push
	var goal: Vector3 = go * push * speed * factor * _strafe_share(go.dot(ahead))
	var ground: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var is_braking: bool = goal.length_squared() < ground.length_squared() or goal.dot(ground) < 0.0
	ground = ground.move_toward(goal, (HEAVY_BRAKE if is_braking else HEAVY_START) * delta)
	velocity = Vector3(ground.x, velocity.y, ground.z)
	_step_aside(push)


## Of the speed ahead. cosine: 1 to the enemy, -1 away from it.
func _strafe_share(cosine: float) -> float:
	return lerpf(STRAFE_SHARE.x, 1.0 if cosine > 0.0 else STRAFE_SHARE.y, absf(cosine))


## The clip of the way that the body really goes, seen from where it looks.
func _step_aside(push: float) -> void:
	var ground: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var pace: float = ground.length()
	var facing: Vector3 = get_facing()
	if pace > 0.4:
		# from ahead to the right
		var turned: float = rad_to_deg(atan2(-facing.cross(ground).y, facing.dot(ground)))
		if absf(wrapf(turned - _strafe_way * 45.0, -180.0, 180.0)) > 22.5 + STRAFE_HOLD:
			_strafe_way = posmod(roundi(turned / 45.0), 8)
		_strafe_turn = deg_to_rad(turned)
	if hero.blends_steps:
		_stride_aside(pace)
		_was_running = _run_share(pace) > 0.5
		_stop_ticks = 0
		_is_shouldered = false
		return
	var is_walking: bool = push <= WALK_LIMIT
	var clip: StringName = StringName((&"walk" if is_walking else &"run") + STRAFE_WAYS[_strafe_way])
	var paces: Vector3 = STRAFE_WALK if is_walking else STRAFE_RUN
	var cosine: float = cos(_strafe_way * PI / 4.0)
	var native: float = lerpf(paces.y, paces.x if cosine > 0.0 else paces.z, absf(cosine))
	if _strafe_way == 0:
		native = WALK_CLIP_SPEED if is_walking else RUN_CLIP_SPEED
	visual.play(clip, 0, STRAFE_BLEND, maxf(pace, native * 0.45) / native)
	_was_running = not is_walking
	_stop_ticks = 0
	_is_shouldered = false


## The two clips on both sides of the way that he goes, each one walking and running.
func _stride_aside(pace: float) -> void:
	var goal: Dictionary[StringName, float] = {}
	var speeds: Dictionary[StringName, float] = {}
	var runs: float = _run_share(pace / _strafe_share(cos(_strafe_turn)))
	var eighths: float = fposmod(_strafe_turn / (PI / 4.0), 8.0)
	var slowest: float = 0.0
	for side: int in 2:
		var way: int = (int(eighths) + side) % 8
		var cosine: float = cos(way * PI / 4.0)
		var part: float = fposmod(eighths, 1.0) if side == 1 else 1.0 - fposmod(eighths, 1.0)
		for is_run: bool in [false, true]:
			var clip: StringName = StringName((&"run" if is_run else &"walk") + STRAFE_WAYS[way])
			var paces: Vector3 = STRAFE_RUN if is_run else STRAFE_WALK
			var native: float = lerpf(paces.y, paces.x if cosine > 0.0 else paces.z, absf(cosine))
			if way == 0:
				native = RUN_CLIP_SPEED if is_run else WALK_CLIP_SPEED
			goal[clip] = part * (runs if is_run else 1.0 - runs)
			speeds[clip] = native
			slowest += goal[clip] * native * 0.45
	visual.stride(goal, speeds, maxf(pace, slowest))
	visual.steer_straight()


## The rules aim at once; the body gets there in the first ticks of the blow.
func _turn_to_blow(delta: float) -> void:
	if _aim_left <= 0.0:
		return
	_aim_left = maxf(_aim_left - delta / HEAVY_AIM, 0.0)
	visual.rotation.y = ViewMath.facing_yaw(_direction) + _aim_yaw * smoothstep(0.0, 1.0, _aim_left)


func _face(direction: Vector3) -> void:
	visual.rotation.y = ViewMath.facing_yaw(direction)


## Full health needs no life, and abilities that are ready need no recharge.
func _would_help(flask: Flask) -> bool:
	match flask:
		Flask.LIFE:
			return health.health < health.max_health
		Flask.SURGE:
			return skill_ticks.max() > 0
	return not status.is_resting(BuffData.Kind.MIGHT)


func has_just_drunk(ticks: int) -> bool:
	for i: int in flask_ticks.size():
		if flask_ticks[i] > FLASK_COOLDOWNS[i] - ticks:
			return true
	return false


func _drink() -> void:
	# one of the merchant is only opened after the gulp of the one before, so that two taps do not waste it
	var opens_spare: bool = chosen_flask == Flask.LIFE and potion_ticks > 0 and Session.spare_potions > 0 \
			and Engine.get_physics_frames() - _drank_at >= SPARE_GAP
	if (flask_ticks[chosen_flask] > 0 and not opens_spare) or is_dead() or not _would_help(chosen_flask):
		effects.play(&"ui_denied")
		return
	_drunk = chosen_flask
	if opens_spare:
		Session.spare_potions -= 1
		Session.save_now()
	else:
		flask_ticks[chosen_flask] = FLASK_COOLDOWNS[chosen_flask]
	match chosen_flask:
		Flask.LIFE:
			_drank_at = Engine.get_physics_frames()
			heal(POTION_HEAL)
			gear.drank()
		Flask.SURGE:
			skill_ticks.fill(0)
		Flask.MIGHT:
			status.take(FLASK_BUFF, status)
	effects.play(&"potion")
	var pose: DrinkPose = visual.drink_pose()
	if state != State.MOVE or pose == null:
		_glow_of_potion()
		return
	if not pose.gulped.is_connected(_glow_of_potion):
		pose.gulped.connect(_glow_of_potion)
		pose.thrown.connect(func(from: Transform3D, way: Vector3) -> void: ThrownBottle.throw(effects, from, way + velocity * 0.12))
	pose.start(FLASK_TINTS[_drunk])


## The life enters, with the look of the healing of the group. The points came when the button was pressed.
func _glow_of_potion() -> void:
	var tint: Color = MEND_STYLE.shadow_tint if hero.melts else MEND_STYLE.tint
	if _drunk != Flask.LIFE:
		tint = FLASK_TINTS[_drunk].lightened(0.35)
	LightThreads.draw_in(effects, self, 4, 0.08, 0.24, tint, 1.0)
	MendLook.bloom(effects, self, tint, MEND_STYLE.birth_light * 0.6)
	effects.lamp(global_position + Vector3.UP * 1.5, tint, MEND_STYLE.lamp * 0.6, 4.5, 0.6)


func heal(fraction: float) -> void:
	var amount: int = roundi(health.max_health * fraction)
	health.heal(amount)
	effects.heal_number(global_position + Vector3.UP * 2.2, amount)


## The build softens the blow, raises a guard before it, and once in a while does not let it kill.
func _soften(hit: Hit) -> void:
	hit.damage = roundi(hit.damage * (1.0 - wing_powers.guard()))
	if Session.build.has_first(Build.Path.WALL):
		hit.damage = roundi(hit.damage * (1.0 - Build.SOFTER))
	if Session.build.has_last(Build.Path.WALL) and not status.has(BuffData.Kind.GUARD):
		status.take(OWN_GUARD, status)
	var guard: StatusComponent.Slot = status.slot_of(BuffData.Kind.GUARD)
	var held: int = health.health + (guard.points if guard != null else 0)
	if hit.damage >= held and _last_breath_wait == 0 and Session.build.has_last(Build.Path.BLOOD):
		_last_breath_wait = Build.LAST_WAIT
		hit.damage = 0
		heal(Build.LAST_HEAL)
		effects.lamp(global_position + Vector3.UP * 1.5, Build.COLORS[Build.Path.BLOOD], 6.0, 6.0, 0.7)


func _on_hit_taken(hit: Hit) -> void:
	var stands: bool = hit.heavy and gear.stands(hit)
	var is_answered: bool = gear.softens(hit)
	_soften(hit)
	_hurt_safe = GearPowers.SLAM_SAFE_TICKS if is_answered else HURT_SAFE_TICKS
	hurtbox.invulnerable = true
	if not is_answered:
		visual.flash(Color(1.0, 0.25, 0.1, 0.7), 8)
	effects.play(&"player_hurt", 6.0 if hit.burns else 0.0)
	was_hit.emit(hit.heavy)
	_was_struck_behind = get_facing().dot(hit.direction) > 0.25
	if hit.heavy and not stands:
		_change_state(State.KNOCKDOWN)
		velocity = hit.direction * hit.knockback
		Rumble.play(Rumble.Kind.KNOCKED)
	else:
		# a light blow does not stop him, but the body feels it
		visual.flinch(hit.point(global_position, HEIGHT), hit.direction, LIGHT_FLINCH)
		visual.jolt(hit.direction, LIGHT_BEND)
		Rumble.play(Rumble.Kind.HURT)


func _on_died() -> void:
	_change_state(State.DEAD)
	Rumble.play(Rumble.Kind.FALL)
	died.emit()


func _on_health_changed(now: int, maximum: int) -> void:
	if effects != null:
		effects.set_heartbeat(now > 0 and now * 4 < maximum)


## Two heroes closed a breach together.
func _on_rallied(share: float) -> void:
	for i: int in skill_ticks.size():
		skill_ticks[i] = floori(skill_ticks[i] * (1.0 - share))


func _on_stats_changed() -> void:
	health.set_max(Session.get_max_health())
	become(Session.hero)


func _dress() -> void:
	if effects != null:
		effects.prepare(hero.id)
	show_sheet(Session.sheet(hero))


## Puts on what the sheet says. The body of the class comes from become().
func show_sheet(sheet: HeroSheet) -> void:
	visual.show_sheet(sheet, hero)


func _on_leveled_up(_level: int) -> void:
	if is_dead():
		return
	health.setup(Session.get_max_health())
	effects.level_up(self)
	effects.card(hero.id, &"buff", global_position + Vector3.UP, 2.6, 0.0, self, 1.6)
