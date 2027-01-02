class_name Enemy
extends CharacterBody3D
## Surrounds the player, waits for a slot, warns and strikes. The data says how each kind fights.

signal died(enemy: Enemy)
signal spoke(voice: String, line: StringName)

enum State { SPAWN, CHASE, WAIT, ATTACK, HURT, DEAD, ROAR, DOWN, RISE, HELD, GUARD, ROLL, GRIP, FEAST }

const GET_UP: PackedScene = preload("res://assets/models/get_up.glb")

const SPAWN_TICKS: int = 36
const HURT_TICKS: int = 20
const COLLAPSE_TICKS: int = 84
## Longest time on the floor, whatever the body does.
const DOWN_LIMIT: int = 260
const RISE_TICKS: Dictionary[StringName, int] = {&"get_up_back": 62, &"get_up_front": 56}
## From the pose of the physics to the clip.
const BLEND_TICKS: int = 22
## Where the chain leaves the player, from the enemy.
const PULL_END: float = 1.7
const SLOT_TICKS: int = 150
const REQUEST_RANGE: float = 5.5
const PATH_TICKS: int = 15
## Room between two bodies of a battle, as a share of their heights together, and how fast they make it.
const BODY_ROOM: float = 0.36
const ELBOW_SPEED: float = 5.0
const SEPARATION: float = 1.2
## Share of the warning in which a leap is still on the ground.
const CROUCH: float = 0.45

## Share of the warning after which a common blow no longer stops the attack: leave or use an ability.
const COMMITTED: float = 0.4
## The heaviest body that a blade lifts, and the longest time up there.
const LIFT_MASS: float = 1.5
const HELD_LIMIT: int = 100
## Share of the dizziness left for the leaders of the packs and for the boss.
const ELITE_STUN: float = 0.6
const BOSS_STUN: float = 0.35

## Ways of standing, moving and striking of the common skeletons (art/pack.py), and the speeds of their clips.
const WAYS: int = 3
const BLOWS: int = 4
## The liquid leaves the mouth this many ticks before it reaches somebody.
const SPEW_LEAD: int = 12
## The light of who is on guard, and how hard the blow comes back.
const GUARD_LIGHT: Color = Color(0.62, 0.86, 1.0)
const PARRY_PUSH: float = 5.5
const PARRY_STOP: int = 5
## Driven by a blow of the hero at least this fast, in metres per second, and still with this much at the wall, it strikes it.
const DRIVEN_FROM: float = 5.0
const WALL_SPEED: float = 3.0
## Open against the wall for this long. A leader gives less, and the same wall does not hold one forever.
const WALL_TICKS: int = 48
const ELITE_WALL_TICKS: int = 30
const WALL_WAIT: int = 240
const WALL_STOP: int = 3
## Rolls away from the player, more to a side than back.
const ROLL_SIDE: float = 0.9
## Neighbours closer than this around the player, in radians, make room for each other.
const ELBOW_ROOM: float = 0.75
## Ticks before another way of walking, so that the legs do not hesitate.
const STRIDE_TICKS: int = 14

@export var data: EnemyData

var state: State = State.SPAWN
var player: Player
var director: EncounterDirector
var effects: Effects
var health_mult: float = 1.0
var damage_mult: float = 1.0
## Only the wild ones of the open world have a level and a rarity. Zero: the story decides how strong it is.
var level: int = 0
var rank: int = MobRank.COMMON
## Side of the player where this enemy waits, in radians. The pack shares the circle.
var seat: float = randf() * TAU
## Called by the boss: gives only orbs.
var is_minion: bool = false
## Runes on the floor and a sound when it comes.
var is_announced: bool = true
## In the battles of the open world: 1 or 2, and only who is of another side is struck. 0 is of no side, as in the hunts.
var side: int = 0
## The enemy that this one fights. Null: the player.
var rival: Enemy
## What its blows do to another enemy.
var rival_harm: float = 1.0
## Nobody to fight: stands where it is.
var stays: bool = false
## How much of its life the player took. In a battle, only that is paid.
var hurt_by_player: int = 0

var _attack: AttackData
var _cooldowns: Dictionary[AttackData, int] = {}
var _landing: Vector3 = Vector3.ZERO
var _state_ticks: int = 0
var _slot_ticks: int = 0
var _path_offset: int = randi() % PATH_TICKS
var _path: PackedVector3Array = []
var _path_index: int = 0
var _strafe: float = 1.0 if randf() < 0.5 else -1.0
var _last_hit: Hit
var _attack_landed: bool = false
var _warning: Node3D
var _ragdoll: RagdollController
var _ragdoll_began: bool = false
var _corpse_ticks: int = 0
var _dissolve: DeathDissolve
var _hurt_ticks: int = HURT_TICKS
## A blow drives it back.
var _is_driven: bool = false
var _open_ticks: int = 0
var _wall_wait: int = 0
var _is_dizzy: bool = false
var _still_ticks: int = 0
var _rise_clip: StringName = &"get_up_back"
var _body_layer: int = collision_layer
## Which way this one has, or -1 for the bodies with a single set of clips.
var _way: int = -1
var _last_blow: int = -1
var _stride_ticks: int = 0
## Nobody marches in step.
var _tempo: float = randf_range(0.93, 1.07)
var _blind_ticks: int = 0
## A shadow over him (curse): until which tick of the engine, the share of his speed that is left, and what multiplies the damage.
var _curse_until: int = -1
var _curse_pace: float = 1.0
var _curse_harm: float = 1.0
var _blind_at: Vector3 = Vector3.ZERO
static var _born: int = randi()
var _receiver: ImpactReceiver = ImpactReceiver.new()
## Null for who only walks and strikes.
var _wits: EnemyWits
var _roll_way: Vector3 = Vector3.ZERO
var _roll_clip: StringName = &""
var _retreat_ticks: int = 0
## Ground given while he strikes, apart from the way of the attack.
var _slide: Vector3 = Vector3.ZERO
## After the bite of two: does not ask for a turn.
var _sated_ticks: int = 0
## The hold in which this one takes part, by who grabbed.
var grapple: Grapple
var _prowl_phase: float = randf() * TAU

## The crack that the abilities open and close.
var breach: Breach = Breach.new()

@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var visual: CharacterVisual = $Visual


## Call before adding to the tree.
func setup(p_player: Player, p_director: EncounterDirector, p_effects: Effects, p_health: float, p_damage: float) -> void:
	player = p_player
	director = p_director
	effects = p_effects
	health_mult = p_health
	damage_mult = p_damage


func has_rival() -> bool:
	return is_instance_valid(rival) and rival.is_alive()


## A friend of the hero: he neither strikes it nor is struck by it.
func is_friend() -> bool:
	return false


## Everybody whose body takes room.
func _others() -> Array[Node]:
	return get_tree().get_nodes_in_group(&"enemies") + get_tree().get_nodes_in_group(&"friends")


## Whom it fights now.
func _foe() -> Node3D:
	return rival if has_rival() else player


func _has_nobody() -> bool:
	return stays or (not has_rival() and player.is_dead())


## Another one to fight, or the player with null, and who gives the turns of that fight.
func fight(who: Enemy, turns: EncounterDirector) -> void:
	if who == rival and turns == director:
		return
	_give_slot_back()
	rival = who
	director = turns


func _ready() -> void:
	_attack = data.attacks[0]
	_body_layer = collision_layer
	_receiver.name = "ImpactReceiver"
	_receiver.setup(data.impact, data.mass)
	add_child(_receiver)
	breach.name = "Breach"
	add_child(breach)
	add_child(BreachMark.new(self))
	if data.impact.can_be_downed or data.impact.limp_from_ticks == 0:
		visual.learn(GET_UP)
	health.setup(roundi(data.max_health * health_mult))
	hurtbox.hit_taken.connect(_on_hit_taken)
	health.died.connect(_on_died)
	if data.temper != null:
		_wits = EnemyWits.new(self, data.temper)
		hurtbox.guard = _parries
	visual.position.y = -data.height
	if visual.has_clip(&"idle_0"):
		# One of each, so that a pack is always mixed.
		_born += 1
		_way = _born % WAYS
	_stand(0.0)
	if is_announced:
		effects.play_at(&"enemy_spawn", global_position)
		effects.unearth(global_position, data.height * 0.36)
	speak("ENTRANCE")
	if data.sound_step != &"":
		visual.stepped.connect(func(_is_running: bool) -> void: effects.play_at(data.sound_step, global_position, data.step_pitch))
	if level > 0 and rank > MobRank.COMMON:
		visual.outline(_rest_outline())
	elif data.is_elite:
		# The colossal ones are known by the size; the outline would hide their armor.
		if not data.is_colossal and data.has_gold_rim:
			visual.outline(Color(1.0, 0.78, 0.25))
	# The bosses have theirs on the screen.
	if not (self is King or self is GrandBoss):
		var bar: EnemyBar = EnemyBar.new(data.is_elite or rank >= MobRank.RARE)
		bar.position.y = data.height + (0.35 if data.is_elite else 0.25)
		add_child(bar)
		bar.follow(health)
		if level > 0:
			bar.tell(level, rank)


func _rest_outline() -> Color:
	if level > 0 and rank > MobRank.COMMON:
		# a light on the edges, not a paint over the body
		return MobRank.COLORS[rank].darkened(0.6)
	return Color(1.0, 0.78, 0.25) if data.is_elite and not data.is_colossal and data.has_gold_rim else Color.TRANSPARENT


func _exit_tree() -> void:
	if grapple != null:
		grapple.leave(self)
	RagdollManager.remove_corpse(self)
	if director != null:
		director.release(self)


func _physics_process(delta: float) -> void:
	if HitStop.is_active():
		return
	_state_ticks += 1
	_blind_ticks = maxi(_blind_ticks - 1, 0)
	_open_ticks = maxi(_open_ticks - 1, 0)
	_wall_wait = maxi(_wall_wait - 1, 0)
	for attack: AttackData in _cooldowns:
		_cooldowns[attack] = maxi(_cooldowns[attack] - 1, 0)
	if _wits != null and side == 0:
		_answer(_wits.think())
	match state:
		State.SPAWN:
			visual.position.y = lerpf(-data.height, 0.0, minf(float(_state_ticks) / SPAWN_TICKS, 1.0))
			if _state_ticks >= SPAWN_TICKS:
				_change_state(State.CHASE)
		State.CHASE, State.WAIT:
			_approach(delta)
		State.ATTACK:
			_attack_tick(delta)
		State.HURT:
			# The same way back to every side, unlike _brake.
			var ground: Vector3 = Vector3(velocity.x, 0.0, velocity.z).move_toward(Vector3.ZERO, Impact.SHOVE_BRAKE * delta)
			velocity = Vector3(ground.x, velocity.y, ground.z)
			if _is_dizzy:
				_sway()
			if _state_ticks >= _hurt_ticks:
				_change_state(State.CHASE)
		State.ROAR:
			_roar_tick(delta)
		State.GUARD:
			_guard_tick(delta)
		State.ROLL:
			_roll_tick()
		State.GRIP:
			grapple.tick(delta)
		State.FEAST:
			if grapple == null:
				_change_state(State.CHASE)
			else:
				grapple.feast(delta)
		State.DOWN:
			_down_tick()
			return
		State.HELD:
			# Whoever holds it says where it is.
			if _state_ticks > HELD_LIMIT:
				let_go()
			return
		State.RISE:
			_brake(delta, 30.0)
			# The clip of getting up ends in the same pose for everybody: the last part goes to the own one.
			if _way >= 0 and _state_ticks == RISE_TICKS[_rise_clip] - 14:
				_stand(0.23)
			if _state_ticks >= RISE_TICKS[_rise_clip]:
				_receiver.stand()
				_change_state(State.CHASE)
		State.DEAD:
			_dead_tick(delta)
			return
	if not is_on_floor():
		velocity += get_gravity() * delta
	velocity += _slide
	var before: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	move_and_slide()
	velocity -= _slide
	if _is_driven and state == State.HURT:
		_meet_wall(before)
	_slide = Vector3.ZERO if is_on_wall() else _slide.move_toward(Vector3.ZERO, Impact.SHOVE_BRAKE * delta)
	if side != 0:
		_elbow(delta)


func speak(moment: String) -> void:
	if data.voice != "":
		spoke.emit(data.voice, Speech.pick(data.voice, moment))


func is_alive() -> bool:
	return state != State.DEAD


func get_facing() -> Vector3:
	return -visual.global_basis.z


func _change_state(new_state: State) -> void:
	if state == State.DEAD:
		return
	if state == State.HELD:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
		reset_physics_interpolation()
	if _is_dizzy:
		_is_dizzy = false
		visual.rotation.x = 0.0
		visual.rotation.z = 0.0
	if grapple != null and new_state not in [State.GRIP, State.FEAST]:
		grapple.leave(self)
	if state == State.ATTACK or new_state in [State.HURT, State.DOWN, State.DEAD, State.HELD]:
		_give_slot_back()
		if _warning != null:
			_warning.queue_free()
			_warning = null
	if state == State.GUARD:
		_show_guard(false)
	elif state == State.ROLL:
		hurtbox.invulnerable = false
	state = new_state
	_state_ticks = 0
	_slide = Vector3.ZERO
	_is_driven = false
	match state:
		State.CHASE:
			visual.position.y = 0.0
			_stride_ticks = 0
			if _way < 0:
				visual.play(&"walk")
		State.WAIT:
			if _way < 0:
				visual.play(&"walk")
		State.ATTACK:
			_attack_landed = false
			velocity = Vector3.ZERO
			_cooldowns[_attack] = _attack.cooldown_ticks
			visual.play(_blow_clip(), _attack.total_ticks(), 0.08 if _way < 0 else 0.14)
			_warning = _warn()
			effects.play_at(data.sound_windup, global_position)
		State.GUARD:
			visual.position.y = 0.0
			velocity = Vector3.ZERO
			visual.play(_way_clip(&"guard"), data.temper.guard_ticks, 0.09)
			_show_guard(true)
		State.ROLL:
			visual.position.y = 0.0
			visual.play(_roll_clip, data.temper.roll_ticks, 0.07)
			effects.dust(global_position, -_roll_way, 6)
		State.HURT:
			visual.position.y = 0.0
			visual.play(_hurt_clip(), _hurt_ticks, 0.02 if _way < 0 else 0.05)
		State.HELD:
			visual.position.y = 0.0
			collision_layer = 0
			velocity = Vector3.ZERO
			# It goes with the blade in each picture, not one step behind.
			physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			visual.play(&"hurt" if _way < 0 else &"held", 90, 0.04)
		State.DEAD:
			if not data.is_limp or data.impact.limp_from_ticks > 0:
				visual.play(&"death", _death_ticks(), 0.05)


func _death_ticks() -> int:
	return COLLAPSE_TICKS if data.is_colossal else maxi(30, data.impact.limp_from_ticks + 12)


## Shows where the blow will land.
func _warn() -> Node3D:
	match _attack.shape:
		AttackData.Shape.LEAP:
			_landing = _where_player_is()
			return effects.spot_warning(_landing, _attack.radius, _attack.startup_ticks)
		AttackData.Shape.LANE, AttackData.Shape.LASH:
			return effects.lane_warning(self, _attack.reach, _attack.radius * 2.0, _attack.startup_ticks)
		AttackData.Shape.SHOT:
			return effects.hand_coal(visual, _attack.startup_ticks)
	return effects.ground_warning(self, _attack.radius, _attack.arc_deg, _attack.startup_ticks)


## The first attack that fits the distance, or null.
func _choose(distance: float) -> AttackData:
	if data.varies:
		return _choose_any(distance)
	for attack: AttackData in data.attacks:
		if distance >= attack.min_range and distance <= attack.max_range and _is_ready(attack):
			return attack
	return null


## Any that fits, and another one than the last when there is a choice.
func _choose_any(distance: float) -> AttackData:
	var fit: Array[AttackData] = []
	for attack: AttackData in data.attacks:
		if distance >= attack.min_range and distance <= attack.max_range and _is_ready(attack):
			fit.append(attack)
	if fit.size() > 1:
		fit.erase(_attack)
	var fresh: Array[AttackData] = fit.filter(func(attack: AttackData) -> bool: return not director.was_just_used(attack))
	if not fresh.is_empty():
		fit = fresh
	return null if fit.is_empty() else fit.pick_random()


func _is_ready(attack: AttackData) -> bool:
	return _cooldowns.get(attack, 0) == 0 and (not attack.when_angry or health.health * 2 <= health.max_health) \
			and (attack.shape != AttackData.Shape.GRAB or (side == 0 and Grapple.is_free(player)))


func _longest_range() -> float:
	var longest: float = REQUEST_RANGE
	for attack: AttackData in data.attacks:
		longest = maxf(longest, attack.max_range)
	return longest


func _can_see_player() -> bool:
	return not has_lost_player() and HitQuery.is_clear(get_world_3d().direct_space_state, global_position, _foe().global_position)


## Where this enemy believes that the player is.
func _where_player_is() -> Vector3:
	if _blind_ticks > 0:
		return _blind_at
	if has_rival():
		return rival.global_position
	return player.last_seen if player.is_unseen() else player.global_position


func has_lost_player() -> bool:
	return _blind_ticks > 0 or (not has_rival() and player.is_unseen())


## Sees nobody for that time, and only believes that they are around that place.
func blind(ticks: int, around: Vector3) -> void:
	_blind_ticks = ticks
	_blind_at = around + Vector3(cos(seat * 7.0), 0.0, sin(seat * 7.0)) * 2.0


## Slower and easier to hurt for that time. Again, it only starts over: it never adds up.
func curse(ticks: int, pace: float, harm: float) -> void:
	_curse_until = Engine.get_physics_frames() + ticks
	_curse_pace = pace
	_curse_harm = harm


func is_cursed() -> bool:
	return Engine.get_physics_frames() < _curse_until


## What multiplies the damage that he takes from the hero.
func frailty() -> float:
	return _curse_harm if is_cursed() else 1.0


## Nobody to be seen: goes to the last place and walks around it, looking to all sides.
func _search(delta: float) -> void:
	_give_slot_back()
	if state == State.WAIT:
		_change_state(State.CHASE)
	var around: float = seat + _strafe * _state_ticks * 0.006
	_walk_to(_where_player_is() + Vector3(cos(around), 0.0, sin(around)) * maxf(data.preferred_range * 0.7, 1.4), data.speed * 0.45, delta)
	var ground: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var way: Vector3 = ground.normalized() if ground.length() > 0.3 else get_facing()
	_face(way.rotated(Vector3.UP, sin(_state_ticks * 0.05 + seat) * 0.9), 4.0 * delta)
	if _way < 0:
		visual.play(&"walk" if ground.length() > 0.3 else &"idle", 0, 0.2)
	else:
		_roam()


func _roar_tick(delta: float) -> void:
	_brake(delta, 40.0)


func _give_slot_back() -> void:
	_slot_ticks = 0
	director.release(self)


func _approach(delta: float) -> void:
	var foe: Vector3 = _foe().global_position
	var offset: Vector3 = foe - global_position
	offset.y = 0.0
	var distance: float = offset.length()
	var toward: Vector3 = offset / distance if distance > 0.01 else Vector3.FORWARD
	if has_lost_player() and not _has_nobody():
		_search(delta)
		return
	if _has_nobody():
		_give_slot_back()
		_brake(delta, 20.0)
		_stand(0.25)
		return
	_sated_ticks = maxi(_sated_ticks - 1, 0)
	if _slot_ticks > 0:
		_slot_ticks -= 1
		if _slot_ticks == 0:
			director.release(self)
	elif _sated_ticks == 0 and distance < _longest_range() and (not data.is_ranged or _choose(distance) != null) and director.request(self, data.attacks[0].cost, _wits != null and _wits.is_punishing):
		_slot_ticks = SLOT_TICKS
	if _slot_ticks > 0:
		var next: AttackData = _choose(distance)
		if next != null and director.is_on_screen(self) and _can_see_player() and director.fits(self, next.cost):
			_attack = next
			director.note(next)
			_face(toward, TAU)
			_change_state(State.ATTACK)
			return
		_walk_to(foe, data.speed * (data.temper.hurry if _wits != null else 1.0), delta)
		_face(toward, 10.0 * delta)
		_roam()
		return
	var is_waiting: bool = distance < data.preferred_range + 1.2
	if is_waiting != (state == State.WAIT):
		_change_state(State.WAIT if is_waiting else State.CHASE)
	# Whoever shoots does not run away: with the player near, it stays and faces him.
	if data.is_ranged and distance < data.preferred_range - 1.2 and _can_see_player():
		_brake(delta, 24.0)
		_stand(0.2)
		_face(toward, 8.0 * delta)
		return
	if data.is_ranged and _way < 0:
		visual.play(&"walk")
	# Goes around the player to its own side, then keeps circling slowly, so nobody stands still.
	seat += _strafe * 0.3 * delta
	var ring: float = data.preferred_range
	if _wits != null:
		_make_room(delta)
		_retreat_ticks = maxi(_retreat_ticks - 1, 0)
		_prowl_phase += delta * 1.7
		ring += 1.2 if _retreat_ticks > 0 else sin(_prowl_phase) * data.temper.prowl
	var now: float = atan2(-toward.z, -toward.x)
	var next: float = now + clampf(angle_difference(now, seat), -0.8, 0.8)
	_walk_to(foe + Vector3(cos(next), 0.0, sin(next)) * ring, data.speed * (0.7 if is_waiting and _retreat_ticks == 0 else 1.0), delta)
	_face(toward, 8.0 * delta)
	_roam()
	if is_waiting and is_on_wall():
		_strafe = -_strafe


func _stand(blend: float) -> void:
	if _way < 0:
		visual.play(&"idle")
	else:
		visual.roam(StringName("idle_%d" % _way), _tempo, blend, randf())


## The legs follow the real speed: ahead, backwards or to the side, always looking at the player.
func _roam() -> void:
	if _way < 0:
		return
	_stride_ticks -= 1
	var ground: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var speed: float = ground.length()
	var ahead: float = ground.dot(get_facing())
	var aside: float = ground.dot(get_facing().cross(Vector3.UP))
	var clip: String = visual.current_clip()
	if _stride_ticks <= 0 or not clip.ends_with("_%d" % _way) or clip.begins_with("attack") or clip.begins_with("hurt"):
		var next: String = "idle_" if speed < 0.35 else "walk_" if absf(ahead) > absf(aside) * 0.9 else "right_" if aside > 0.0 else "left_"
		next += str(_way)
		if next != clip:
			_stride_ticks = STRIDE_TICKS
			clip = next
	var pace: float = _tempo
	if clip.begins_with("walk_"):
		pace = clampf(speed / data.clip_walk_speed, 0.45, 1.35) * (-1.0 if ahead < 0.0 else 1.0)
	elif not clip.begins_with("idle_"):
		pace = clampf(speed / data.clip_side_speed, 0.5, 1.4)
	visual.roam(StringName(clip), pace, 0.2)


## Another blow each time. The rules are the same for all of them.
func _blow_clip() -> StringName:
	if _way < 0 or visual.has_clip(_attack.animation):
		return _attack.animation
	var own: StringName = StringName("%s_%d" % [_attack.animation, _way])
	if visual.has_clip(own):
		return own
	_last_blow = randi() % BLOWS if _last_blow < 0 else (_last_blow + 1 + randi() % (BLOWS - 1)) % BLOWS
	return StringName("%s_%d_%d" % [_attack.animation, _last_blow, _way])


func _hurt_clip() -> StringName:
	return &"hurt" if _way < 0 else StringName("hurt_%d_%d" % [randi() % 2, _way])


func _walk_to(goal: Vector3, speed: float, delta: float) -> void:
	if is_cursed():
		speed *= _curse_pace
	if (Engine.get_physics_frames() + _path_offset) % PATH_TICKS == 0 or _path.is_empty():
		# in a battle, who scrapes along a trunk does not fit through the straight way
		if not (side != 0 and is_on_wall()) and HitQuery.is_clear(get_world_3d().direct_space_state, global_position, goal):
			_path = PackedVector3Array([goal])
			_path_index = 0
		# without a turn the old way goes on from where it was
		elif Ways.has_turn() or _path.is_empty():
			_path = Ways.find(get_world_3d().navigation_map, global_position, goal)
			# where nobody made a map of the ground, straight ahead
			if _path.is_empty() or _path[0].distance_to(global_position) > 5.0:
				_path = PackedVector3Array([goal])
			_path_index = 0
	var direction: Vector3 = Vector3.ZERO
	while _path_index < _path.size():
		direction = _path[_path_index] - global_position
		direction.y = 0.0
		if direction.length() > 0.35:
			break
		_path_index += 1
		direction = Vector3.ZERO
	var desired: Vector3 = direction.normalized() * speed + _separation() * 3.0
	desired = desired.limit_length(speed * 1.2)
	var ground: Vector3 = Vector3(velocity.x, 0.0, velocity.z).move_toward(desired, 24.0 * delta)
	velocity = Vector3(ground.x, velocity.y, ground.z)


func _separation() -> Vector3:
	var push: Vector3 = Vector3.ZERO
	for node: Node in _others():
		if node == self:
			continue
		var away: Vector3 = global_position - (node as Enemy).global_position
		away.y = 0.0
		var distance: float = away.length()
		if distance < 0.01:
			push += Vector3(_strafe, 0.0, 0.3)
		elif distance < SEPARATION:
			push += away / distance * (1.0 - distance / SEPARATION)
	return push


## In a battle many want the same place: the bodies push each other aside, also in the middle of a blow.
func _elbow(delta: float) -> void:
	var push: Vector3 = Vector3.ZERO
	for node: Node in _others():
		var other: Enemy = node as Enemy
		if other == self or other.side == 0:
			continue
		var away: Vector3 = global_position - other.global_position
		away.y = 0.0
		var distance: float = away.length()
		var room: float = (data.height + other.data.height) * BODY_ROOM
		if distance < room:
			push += (away / distance if distance > 0.01 else Vector3(_strafe, 0.0, 0.0)) * (1.0 - distance / room)
	if not push.is_zero_approx():
		move_and_collide(push.limit_length(1.0) * ELBOW_SPEED * delta)


func _attack_tick(delta: float) -> void:
	var attack: AttackData = _attack
	_move_in_attack(attack, delta)
	if _state_ticks <= attack.startup_ticks * attack.aim_share:
		var offset: Vector3 = _where_player_is() - global_position
		_face(Vector3(offset.x, 0.0, offset.z).normalized(), 5.0 * delta)
	if _state_ticks == attack.startup_ticks + 1 - Sounds.lead_ticks(data.sound_swing):
		effects.play_at(data.sound_swing, global_position)
	if attack.spews and _state_ticks == attack.startup_ticks - SPEW_LEAD:
		_spew(attack)
	if _state_ticks == attack.startup_ticks + 1:
		if attack.shape == AttackData.Shape.SHOT:
			_throw(attack)
		elif attack.shape == AttackData.Shape.LEAP or attack.radius >= 4.0 or attack.quakes:
			effects.quake(global_position, attack.radius, data.sound_slam)
	if _state_ticks > attack.startup_ticks and _state_ticks <= attack.startup_ticks + attack.active_ticks:
		if attack.shape == AttackData.Shape.GRAB:
			if Grapple.try_hold(self, attack):
				return
		elif attack.shape != AttackData.Shape.SHOT:
			_strike(attack)
	elif _state_ticks == attack.startup_ticks + attack.active_ticks + 1:
		_give_slot_back()
	if _state_ticks >= attack.total_ticks():
		if _wits != null:
			_retreat_ticks = data.temper.retreat_ticks
			_wits.calm()
		_change_state(State.CHASE)


func _spew(attack: AttackData) -> void:
	effects.spew(self, attack.radius, attack.active_ticks + SPEW_LEAD)


func _move_in_attack(attack: AttackData, delta: float) -> void:
	var crouch: int = roundi(attack.startup_ticks * CROUCH)
	if attack.shape == AttackData.Shape.LEAP and _state_ticks > crouch and _state_ticks <= attack.startup_ticks:
		var way: Vector3 = (_landing - global_position) * 60.0 / (attack.startup_ticks - _state_ticks + 1)
		velocity = Vector3(way.x, velocity.y, way.z)
	elif attack.shape == AttackData.Shape.LANE and _state_ticks > attack.startup_ticks and _state_ticks <= attack.startup_ticks + attack.active_ticks:
		var run: Vector3 = get_facing() * attack.reach * 60.0 / attack.active_ticks
		velocity = Vector3(run.x, velocity.y, run.z)
	elif not attack.path.is_empty():
		_follow(attack.path, get_facing())
	else:
		_brake(delta, 60.0)


## The way that the movement of the clip does, so that the feet do not slide.
func _follow(path: PackedFloat32Array, way: Vector3) -> void:
	var now: int = mini(_state_ticks, path.size() - 1)
	var pace: float = (path[now] - path[maxi(now - 1, 0)]) * 60.0
	velocity = Vector3(way.x * pace, velocity.y, way.z * pace)


func _throw(attack: AttackData) -> void:
	if _warning != null:
		_warning.queue_free()
		_warning = null
	var from: Vector3 = global_position + get_facing() * 0.6 + Vector3.UP * 1.3
	var shot: EmberShot = EmberShot.new()
	# It goes where the enemy looks, so a dodge at the end of the warning works.
	var way: Vector3 = get_facing()
	var far: Vector3 = _where_player_is() - global_position
	way.y = far.y / maxf(Vector2(far.x, far.z).length(), 2.0)
	shot.setup(player, effects, way, attack, roundi(attack.damage * damage_mult))
	shot.source = self if side != 0 else null
	shot.rival = rival if has_rival() else null
	shot.position = from
	effects.add_child(shot)


func _strike(attack: AttackData) -> void:
	if _attack_landed:
		return
	if attack.shape == AttackData.Shape.LASH:
		_pull(attack)
		return
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var mask: int = (0 if is_friend() else HitQuery.PLAYER_HURTBOX_MASK) | (HitQuery.ENEMY_HURTBOX_MASK | HitQuery.FRIEND_HURTBOX_MASK if side != 0 else 0)
	for target: Hurtbox in HitQuery.find(space, global_position, get_facing(), attack.radius, attack.arc_deg, mask):
		var other: Enemy = target.owner as Enemy
		if other != null and (other.side == 0 or other.side == side):
			continue
		var hit: Hit = Hit.new(roundi(attack.damage * (damage_mult if other == null else rival_harm)), get_facing(), attack.knockback, attack.heavy)
		hit.source = self if side != 0 else null
		hit.is_common = not (data.is_elite or data.is_colossal or self is King)
		_attack_landed = target.take(hit) or _attack_landed


## Whoever is on the lane is hit and dragged to the feet of the enemy.
func _pull(attack: AttackData) -> void:
	var offset: Vector3 = player.global_position - global_position
	offset.y = 0.0
	var ahead: float = offset.dot(get_facing())
	var aside: float = (offset - get_facing() * ahead).length()
	if ahead < 0.0 or ahead > attack.reach or aside > attack.radius + player.hurtbox.body_radius or not _can_see_player():
		return
	# The speed that the fallen player loses exactly at the end of the way.
	var pull: float = sqrt(2.0 * player.acceleration * Player.KNOCKDOWN_GRIP * maxf(offset.length() - PULL_END, 0.0))
	_attack_landed = player.hurtbox.take(Hit.new(roundi(attack.damage * damage_mult), -offset.normalized(), pull, attack.heavy))


func _brake(delta: float, amount: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, amount * delta)
	velocity.z = move_toward(velocity.z, 0.0, amount * delta)


func _face(direction: Vector3, max_step: float) -> void:
	if not direction.is_zero_approx():
		visual.rotation.y = rotate_toward(visual.rotation.y, ViewMath.facing_yaw(direction), max_step)


func _on_hit_taken(hit: Hit) -> void:
	_last_hit = hit
	if hit.source == null:
		hurt_by_player += mini(hit.damage, health.health)
	# many of them strike each other all the time: only the blows of the hero light the whole body
	if hit.source == null:
		visual.flash(Color(1.0, 1.0, 1.0, 0.2))
		effects.damage_number(global_position + Vector3.UP * (data.height + 0.1), hit.damage, hit.critical)
	effects.hit_burst(global_position + Vector3.UP * 1.1, hit.direction, hit.critical, data.is_armored)
	if hit.critical and data.is_armored:
		effects.play_at(data.sound_hurt, global_position)
	# Even who does not stop bends with the blow, to the side it came from, and gives in where it was struck.
	var way: Vector3 = hit.way(global_position)
	if state == State.DOWN and _ragdoll != null:
		_ragdoll.push(RagdollController.struck_bone(visual.skeleton(), hit.point(_ragdoll.center() - Vector3.UP * 0.2, 0.5)), Impact.throw_of(hit, global_position, data.mass, data.impact) * 0.6)
	else:
		visual.jolt(hit.direction, Impact.lean_of(hit.knockback, data.mass, hit.critical) * 0.7)
		visual.flinch(hit.point(global_position, data.height), way, clampf((0.35 + hit.poise() * 0.016) * (1.0 - data.impact.impact_resistance) / sqrt(data.mass), 0.12, 1.0))
	if hit.damage >= health.health or state in [State.SPAWN, State.ROAR]:
		return
	if state == State.HELD:
		if not knock_down(hit):
			let_go()
		return
	var reaction: ImpactReceiver.Reaction = ImpactReceiver.Reaction.BEND
	if state != State.DOWN and state != State.RISE:
		reaction = _receiver.take(hit, global_position)
	if reaction == ImpactReceiver.Reaction.DOWN and knock_down(hit):
		return
	if state in [State.DOWN, State.RISE]:
		return
	if state == State.GRIP and (hit.attack == null or hit.attack.stun_ticks == 0):
		# A friend of the held one frees him.
		_hurt_ticks = data.impact.broken_ticks
		_change_state(State.HURT)
		return
	if hit.attack != null and hit.attack.stun_ticks > 0:
		stun(hit.attack.stun_ticks, not hit.attack.is_starless)
		_shove(hit)
		return
	var breaks: bool = reaction != ImpactReceiver.Reaction.BEND and not (self is King)
	if not breaks:
		# many of them would hold one forever
		if hit.source != null:
			return
		if data.stagger == EnemyData.Stagger.NEVER or (data.stagger == EnemyData.Stagger.SKILL and not hit.skill):
			_give_ground(hit)
			return
		if _is_committed() and not hit.skill:
			_give_ground(hit)
			return
	if _wits != null and side == 0 and not breaks and _open_ticks == 0 and _wits.learns(hit):
		_face(-hit.direction, TAU)
		_change_state(State.GUARD)
		return
	effects.play_at(data.sound_hurt, global_position)
	_face(-hit.direction, TAU)
	_hurt_ticks = maxi(data.impact.broken_ticks if breaks else HURT_TICKS, _open_ticks)
	_change_state(State.HURT)
	_shove(hit)


## Who does not stop still goes back. In a blow it is half of the way and the warning goes with him; a leap or a run already has its place.
func _give_ground(hit: Hit) -> void:
	if not hit.shoves:
		return
	if state in [State.CHASE, State.WAIT]:
		_shove(hit)
	elif state == State.ATTACK and _attack.shape in [AttackData.Shape.ARC, AttackData.Shape.SHOT]:
		_slide = Vector3(hit.direction.x, 0.0, hit.direction.z).normalized() * Impact.shove_of(hit, data.mass) * 0.7


func _shove(hit: Hit) -> void:
	var speed: float = Impact.shove_of(hit, data.mass)
	velocity = Vector3(hit.direction.x, 0.0, hit.direction.z).normalized() * speed
	_is_driven = hit.source == null and speed >= DRIVEN_FROM and _strikes_walls()
	if hit.shoves and speed > 8.0:
		effects.dust(global_position, hit.direction, 8)


## The bosses have their own moments of being open.
func _strikes_walls() -> bool:
	return side == 0 and not self is King


func _meet_wall(speed: Vector3) -> void:
	if _wall_wait > 0:
		return
	for i: int in get_slide_collision_count():
		var touch: KinematicCollision3D = get_slide_collision(i)
		var out: Vector3 = touch.get_normal()
		if touch.get_collider() is CharacterBody3D or absf(out.y) > 0.5 or speed.dot(-out) < WALL_SPEED:
			continue
		_strike_wall(Vector3(out.x, 0.0, out.z).normalized(), speed.dot(-out))
		return


## Its back finds the wall: dust, and it stays open for a moment.
func _strike_wall(out: Vector3, speed: float) -> void:
	_wall_wait = WALL_WAIT
	_open_ticks = ELITE_WALL_TICKS if data.is_elite else WALL_TICKS
	if not _is_dizzy and _hurt_ticks - _state_ticks < _open_ticks:
		_hurt_ticks = _open_ticks
		_change_state(State.HURT)
	velocity = Vector3(0.0, velocity.y, 0.0)
	visual.jolt(out, 0.22 / maxf(sqrt(data.mass), 0.6))
	HitStop.request(WALL_STOP)
	effects.wall_crash(global_position - out * BODY_ROOM + Vector3.UP * data.height * 0.6, out, speed, data.mass)
	Rumble.play(Rumble.Kind.WALL)


func _answer(answer: EnemyWits.Answer) -> void:
	# Who already strikes goes on: the warning on the floor never lies.
	if answer == EnemyWits.Answer.NOTHING or _open_ticks > 0 or state not in [State.CHASE, State.WAIT, State.HURT] or _is_dizzy:
		return
	if answer == EnemyWits.Answer.GUARD:
		if state != State.HURT:
			_face(_toward_player(), TAU)
			_change_state(State.GUARD)
	else:
		_roll_away()


func _toward_player() -> Vector3:
	var offset: Vector3 = _foe().global_position - global_position
	offset.y = 0.0
	return offset.normalized() if offset.length() > 0.01 else get_facing()


func _show_guard(is_up: bool) -> void:
	if is_up:
		_wits.guarded()
		visual.outline(GUARD_LIGHT)
	else:
		visual.outline(_rest_outline())


## Follows the player slowly, so that going around it works.
func _guard_tick(delta: float) -> void:
	_brake(delta, 30.0)
	_face(_toward_player(), 1.6 * delta)
	if _state_ticks >= data.temper.guard_ticks:
		_change_state(State.CHASE)


## Called by the hurtbox before a blow counts. True when the guard stops it.
func _parries(hit: Hit) -> bool:
	if state != State.GUARD or hit.skill or hit.heavy or hit.source != null:
		return false
	var from: Vector3 = Vector3(-hit.direction.x, 0.0, -hit.direction.z).normalized()
	if get_facing().dot(from) < cos(deg_to_rad(data.temper.guard_arc_deg * 0.5)):
		return false
	var where: Vector3 = global_position + get_facing() * 0.55 + Vector3.UP * data.height * 0.68
	effects.hit_burst(where, from, true, true)
	effects.play_at(&"hit_armor", where, 1.25)
	effects.shake(0.25)
	HitStop.request(PARRY_STOP)
	player.parried(global_position, PARRY_PUSH)
	_face(_toward_player(), TAU)
	if data.temper.counter == null:
		_change_state(State.CHASE)
		return true
	director.claim(self, data.temper.counter.cost)
	_attack = data.temper.counter
	_change_state(State.ATTACK)
	return true


## To the freer side, a little back. Nothing hurts it in the first half.
func _roll_away() -> void:
	if data.temper.roll_path.is_empty():
		return
	var toward: Vector3 = _toward_player()
	var side: Vector3 = toward.cross(Vector3.UP)
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for sign_of: float in ([1.0, -1.0] if randf() < 0.5 else [-1.0, 1.0]):
		var way: Vector3 = (side * sign_of * ROLL_SIDE - toward * 0.6).normalized()
		var goal: Vector3 = global_position + way * data.temper.roll_path[-1]
		if not HitQuery.is_clear(space, global_position, goal) or not _has_floor(space, goal):
			continue
		_roll_way = way
		_roll_clip = _way_clip(&"roll")
		_wits.rolled()
		_change_state(State.ROLL)
		return


func _has_floor(space: PhysicsDirectSpaceState3D, where: Vector3) -> bool:
	return not space.intersect_ray(PhysicsRayQueryParameters3D.create(where + Vector3.UP, where + Vector3.DOWN * 1.2, HitQuery.WORLD_MASK)).is_empty()


func _roll_tick() -> void:
	var ticks: int = data.temper.roll_ticks
	hurtbox.invulnerable = _state_ticks > 2 and _state_ticks <= 2 + data.temper.roll_safe_ticks
	_face(_roll_way, 0.5)
	_follow(data.temper.roll_path, _roll_way)
	if _state_ticks >= ticks:
		_face(_toward_player(), 0.8)
		_change_state(State.CHASE)


## Each one looks for its own side of the player, so that the pack closes around him.
func _make_room(delta: float) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var other: Enemy = node as Enemy
		if other == self or other._wits == null or other.data.is_ranged != data.is_ranged or other.rival != rival:
			continue
		var gap: float = angle_difference(other.seat, seat)
		if absf(gap) < ELBOW_ROOM:
			seat += (signf(gap) if gap != 0.0 else _strafe) * (ELBOW_ROOM - absf(gap)) * 1.8 * delta


func _way_clip(clip: StringName) -> StringName:
	return clip if _way < 0 or visual.has_clip(clip) else StringName("%s_%d" % [clip, _way])


## Dizzy: stops whatever it was doing and only sways.
func stun(ticks: int, has_stars: bool = true) -> void:
	var share: float = BOSS_STUN if self is King else ELITE_STUN if data.is_elite else 1.0
	effects.play_at(data.sound_hurt, global_position)
	_hurt_ticks = roundi(ticks * share)
	_change_state(State.HURT)
	_is_dizzy = true
	visual.play(_hurt_clip(), HURT_TICKS + 6, 0.02 if _way < 0 else 0.05)
	if has_stars:
		effects.dizzy(self, data.height - 0.02, _hurt_ticks / 60.0)


func _sway() -> void:
	if _state_ticks == HURT_TICKS + 6:
		if _way < 0:
			visual.play(&"idle", 0, 0.25, 0.6)
		else:
			visual.roam(StringName("idle_%d" % _way), 0.6, 0.25, 0.0)
	var fades: float = clampf((_hurt_ticks - _state_ticks) / 14.0, 0.0, 1.0) * clampf(_state_ticks / 14.0, 0.0, 1.0)
	visual.rotation.x = (0.13 + sin(_state_ticks * 0.075) * 0.05) * -fades
	visual.rotation.z = sin(_state_ticks * 0.11) * 0.10 * fades


## The middle of the body, also while it lies loose on the ground.
func breast() -> Vector3:
	var loose: PhysicalBone3D = _ragdoll.body(&"spine") if visual.is_limp() and is_instance_valid(_ragdoll) else null
	return loose.global_position if loose != null else visual.bone_point(&"spine")


## Light and on its feet: a blade can take it from the ground.
## Flying too high for a sword held by who stands there.
func is_over(_from: Vector3) -> bool:
	return false


## The middle of the body, where what is thrown goes.
func heart() -> Vector3:
	return global_position + Vector3.UP * minf(data.height * 0.55, 1.8)


func can_be_held() -> bool:
	return is_alive() and data.mass <= LIFT_MASS and not data.is_elite and not data.is_colossal and state not in [State.SPAWN, State.DOWN, State.RISE, State.HELD]


func hold() -> void:
	_change_state(State.HELD)


## belly: where the steel goes through. lift: 0 with the feet down, 1 lying over the blade.
func carry(belly: Vector3, toward: Vector3, lift: float) -> void:
	if state != State.HELD:
		return
	visual.rotation = Vector3(lift * 1.15, ViewMath.facing_yaw(toward), sin(_state_ticks * 0.5) * 0.05)
	global_position += belly - visual.bone_point(&"spine")


## Falls from the blade without being thrown.
func let_go() -> void:
	if state != State.HELD:
		return
	collision_layer = _body_layer
	visual.rotation = Vector3(0.0, visual.rotation.y, 0.0)
	_change_state(State.CHASE)


## Goes limp and falls, alive. False when it has no way to get up again or when there is no place for one more limp body.
func knock_down(hit: Hit) -> bool:
	# whoever does not know how to get up does not fall
	if not visual.has_clip(&"get_up_front"):
		return false
	_ragdoll = RagdollController.make(visual, data.mass, true)
	if _ragdoll == null:
		return false
	effects.play_at(data.sound_hurt, global_position)
	_change_state(State.DOWN)
	_still_ticks = 0
	collision_layer = 0
	velocity = Vector3.ZERO
	# The body goes with the physics and this node only follows it.
	var place: Transform3D = visual.global_transform
	visual.top_level = true
	visual.global_transform = place
	_fling(hit)
	return true


func _fling(hit: Hit) -> void:
	_ragdoll.landed.connect(func(where: Vector3, speed: float) -> void: effects.body_fall(where, speed, data.mass))
	if side == 0 and hit.source == null:
		_ragdoll.hit_wall.connect(func(where: Vector3, out: Vector3, lost: float) -> void:
			effects.wall_crash(where, out, lost, data.mass)
			Rumble.play(Rumble.Kind.WALL))
	var speed: Vector3 = Impact.throw_of(hit, global_position, data.mass, data.impact)
	var struck: StringName = RagdollController.struck_bone(visual.skeleton(), hit.point(global_position, data.height))
	_ragdoll.throw(speed, Impact.turn_of(hit, global_position, data.mass, data.impact), struck, speed * 0.5)


func _down_tick() -> void:
	var here: Vector3 = effects.ground(_ragdoll.center())
	global_position = here
	_still_ticks = _still_ticks + 1 if _ragdoll.is_still else 0
	if (_still_ticks > data.impact.recovery_ticks or _state_ticks > DOWN_LIMIT) and (side != 0 or not player.is_dead()):
		_get_up()


## The clip starts where the body lies: same hips, same way of the head.
func _get_up() -> void:
	var skeleton: Skeleton3D = visual.skeleton()
	var hips: Basis = _ragdoll.body(&"hips").global_basis
	var is_on_back: bool = -hips.z.y > 0.0
	_rise_clip = &"get_up_back" if is_on_back else &"get_up_front"
	var head: Vector3 = _ragdoll.body(&"head").global_position - _ragdoll.center()
	head.y = 0.0
	var facing: Vector3 = (-head if is_on_back else head).normalized() if head.length() > 0.05 else get_facing()
	var hips_index: int = skeleton.find_bone(&"hips")
	var place: Transform3D = skeleton.global_transform
	var pose: Dictionary[int, Transform3D] = _ragdoll.pose()
	var center: Vector3 = _ragdoll.center()
	_ragdoll.rest()
	_ragdoll = null
	visual.top_level = false
	visual.position = Vector3.ZERO
	visual.rotation = Vector3(0.0, ViewMath.facing_yaw(facing), 0.0)
	var start: Vector3 = Basis(Vector3.UP, visual.rotation.y) * visual.first_hips(_rise_clip)
	global_position = effects.ground(center - Vector3(start.x, 0.0, start.z))
	velocity = Vector3.ZERO
	var root: Transform3D = skeleton.get_bone_global_pose(skeleton.get_bone_parent(hips_index))
	visual.wake(pose, BLEND_TICKS)
	pose[hips_index] = (skeleton.global_transform.affine_inverse() * place * root * pose[hips_index]).orthonormalized()
	collision_layer = _body_layer
	reset_physics_interpolation()
	_change_state(State.RISE)
	visual.play(_rise_clip, RISE_TICKS[_rise_clip], 0.0)


func _is_committed() -> bool:
	return state == State.ATTACK and _state_ticks > _attack.startup_ticks * COMMITTED \
			and _state_ticks <= _attack.startup_ticks + _attack.active_ticks


## Falls without a blow, when the boss dies.
func perish() -> void:
	if is_alive():
		_last_hit = Hit.new(0, -get_facing(), 2.0)
		health.damage(health.max_health)


func _dead_tick(delta: float) -> void:
	var limp_tick: int = maxi(data.impact.limp_from_ticks, 2)
	if not _ragdoll_began and data.is_limp and _state_ticks == limp_tick:
		var turn: RagdollManager.Turn = RagdollManager.turn_of(self)
		if turn == RagdollManager.Turn.WAIT:
			_state_ticks -= 1
			return
		_fall_limp(turn == RagdollManager.Turn.GO)
	if _ragdoll_began:
		_lie()
	elif data.impact.limp_from_ticks > 0 and _state_ticks < data.impact.limp_from_ticks:
		_brake(delta, 6.0)
		velocity += get_gravity() * delta
		move_and_slide()
	elif data.is_colossal:
		_collapse(delta)
	elif _state_ticks > 2:
		_drop(delta)


## The clip or the pause of the blow is over: the physics takes the body in the pose it has now.
func _fall_limp(has_place: bool = true) -> void:
	var matters: bool = data.is_elite or data.is_colossal or self is King
	_ragdoll = RagdollController.make(visual, data.mass, matters) if has_place or matters else null
	if _ragdoll == null:
		if data.impact.limp_from_ticks == 0:
			var goes_back: bool = _last_hit.way(global_position).dot(get_facing()) < 0.0
			visual.play(&"fall_back" if goes_back else &"fall_front", randi_range(33, 46), 0.06)
			visual.rotation.y += randf_range(-0.6, 0.6)
			velocity = Impact.throw_of(_last_hit, global_position, data.mass, data.impact).limit_length(4.0)
			RagdollManager.add_corpse(self)
		return
	visual.outline(Color.TRANSPARENT)
	_ragdoll_began = true
	_ragdoll.is_corpse = true
	_fling(_last_hit)
	RagdollManager.add_corpse(self)


## A dead body stays for a while and goes away in flakes. Nothing else waits for it.
func _lie() -> void:
	_corpse_ticks += 1
	var feel: GameFeel = GameFeel.now()
	var left: float = (_corpse_ticks / 60.0 - feel.corpse_seconds) / feel.dissolve_seconds
	if left < 0.0:
		return
	if _dissolve == null:
		_dissolve = DeathDissolve.new(visual)
	_dissolve.at(left)
	if left >= 1.0:
		queue_free()


func hurry_away() -> void:
	_corpse_ticks = maxi(_corpse_ticks, roundi(GameFeel.now().corpse_seconds * 60.0))


func _on_died() -> void:
	var was_down: bool = state == State.DOWN
	_change_state(State.DEAD)
	# The blow that kills may be the one that closes it.
	breach.forget.call_deferred()
	remove_from_group(&"enemies")
	remove_from_group(&"friends")
	collision_layer = 0
	hurtbox.set_deferred(&"monitorable", false)
	effects.play_at(data.sound_death, global_position)
	if _last_hit.source == null and (_last_hit.skill or data.is_elite) and get_tree().get_first_node_in_group(&"enemies") == null:
		effects.slow_time()
	if was_down and _ragdoll != null:
		visual.outline(Color.TRANSPARENT)
		_ragdoll_began = true
		_ragdoll.is_corpse = true
		_ragdoll.matters = false
		RagdollManager.add_corpse(self)
	var push: float = 5.0 + Impact.push_of(absf(_last_hit.knockback), data.mass) * 0.7
	velocity = _last_hit.direction * (1.5 if data.impact.limp_from_ticks > 0 else push) + Vector3.UP * (0.0 if data.impact.limp_from_ticks > 0 else randf_range(5.0, 7.0))
	if not data.is_colossal:
		speak("DEATH")
	died.emit(self)


## Kneels, falls ahead and only then sinks.
func _collapse(delta: float) -> void:
	_brake(delta, 6.0)
	velocity += get_gravity() * delta
	move_and_slide()
	if _state_ticks == COLLAPSE_TICKS * 3 / 4:
		effects.quake(global_position + get_facing() * data.height * 0.4, 2.0, data.sound_slam)
	if _state_ticks > COLLAPSE_TICKS + 40:
		visual.position.y -= 0.9 * delta
	if _state_ticks >= COLLAPSE_TICKS + 90:
		queue_free()


## Without a place among the limp bodies: slides back with the blow while the clip of the death lays it down.
func _drop(delta: float) -> void:
	velocity += get_gravity() * delta
	if is_on_floor():
		_brake(delta, 9.0)
	move_and_slide()
	_lie()
