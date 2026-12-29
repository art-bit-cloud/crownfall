class_name Vharog
extends Enemy
## Vharog, Senhor do Pântano. One controller, one health and one prize for two bodies: a thin noble with a lance and, from half of
## the health on, the king of the frogs with a mace. The clips stand still and the physics moves the body (art/vharog).

signal changed_body

## What he does between blows.
enum Act { NONE, NOTICE, TURN, FLINCH }

const FOLEY: GDScript = preload("res://assets/vharog_audio/vharog_foley.gd")
const LIGHTS: Dictionary[bool, Texture2D] = {
	false: preload("res://assets/models/vharog/noble_lights.png"), true: preload("res://assets/models/vharog/king_lights.png"),
}
const WEAPONS: Dictionary[bool, PackedScene] = {
	false: preload("res://assets/models/vharog/lance.glb"), true: preload("res://assets/models/vharog/mace.glb"),
}
const SKIN: Shader = preload("res://scenes/enemies/vharog/vharog_skin.gdshader")
## Ends of the weapons along the handle, from the grip.
const TIP: float = 1.90
const BUTT: float = -1.25
const MACE_HEAD: float = 1.38

const NOTICE_RANGE: float = 11.0
const NOTICE_TICKS: int = 36
## The guard is seen before the first blow.
const FIRST_REST_TICKS: int = 50
const REST_TICKS: Dictionary[bool, int] = {false: 46, true: 54}
## The head goes this far by itself; from there on the feet turn the body.
const GAZE: float = deg_to_rad(35.0)
const NEAR: float = 2.4
const FAR: float = 3.6
const TOO_NEAR: float = 1.9
const RUN_FROM: float = 6.0
const TURN_RATE: Dictionary[bool, float] = {false: 2.8, true: 1.1}
## Ticks to stop: metres per second lost in each second.
const HALT: Dictionary[bool, float] = {false: 10.0, true: 6.0}
## Pushing a wall for longer than this, he gives up on that way.
const PUSH_TICKS: int = 8

const BURST_TICKS: int = 93
const RISE_CLIP_TICKS: int = 99
const SETTLE_TICKS: int = 27
const KING_RADIUS: float = 0.95
const KING_HEIGHT: float = 3.1

const PARRY_FRONT: float = 0.5
const TIDE_SHARE: float = 0.20
const TIDE_ZONES: int = 5
const TIDE_AWAY: float = 6.4
const TIDE_RADIUS: float = 2.5
const TIDE_TICKS: int = 480
const SPEW_PULSE: int = 15
const LUNGE_WIDTH: float = 0.6
const WRATH_AHEAD: float = 2.35
const CROWN_LEAD: int = 47
const GONE_TICKS: int = 420

@export var king_data: EnemyData
@export var riposte: AttackData
@export var tide: AttackData

var is_king: bool = false
var is_awake: bool = false
## Who he may choose. With only one player it is that one.
var foes: Array[Player] = []
## Tells the wet parts of the floor.
var is_wet: Callable = func(_where: Vector3) -> bool: return true
var stage: VharogStage = VharogStage.new()
var limbs: VharogLimbs
var foley: Node3D
var act: Act = Act.NONE
var rests: int = FIRST_REST_TICKS

var _act_ticks: int = 0
var _act_length: int = 1
var _turn_from: float = 0.0
var _turn_by: float = 0.0
var _wants_change: bool = false
var _did_tide: bool = false
var _answers: bool = false
var _struck: Array[Hurtbox] = []
var _marks: Array[Node3D] = []
var _recent: Array[AttackData] = []
var _place: Vector3 = Vector3.ZERO
var _was: Vector3 = Vector3.ZERO
var _real_speed: float = 0.0
var _blocked: int = 0
var _pushing: int = 0
var _side: float = 1.0
var _side_ticks: int = 0
var _pace: String = "guard"
var _seen_clip: String = ""
var _seen_frame: float = 0.0
var _tongue: VharogTongue = VharogTongue.new()
var _caught: Player
var _caught_ticks: int = 0
var _jet: VharogStream = VharogStream.new()
var _bag: Node3D
var _seed_drop: Node3D
var _skins: Array[ShaderMaterial] = []
var _glow: float = 0.0
var _blink_ticks: int = 200
var _flinch_wait: int = 0
var _tide_spots: Array[Vector3] = []
var _warm: int = 4

@onready var _noble_visual: CharacterVisual = $Visual
@onready var _king_visual: CharacterVisual = $KingVisual


func _ready() -> void:
	# The clips have names of their own, so the common ones are never asked.
	_way = 0
	super()
	foes = Duo.heroes(player)
	stage.name = "VharogStage"
	stage.setup(effects)
	effects.add_child(stage)
	foley = Node3D.new()
	foley.set_script(FOLEY)
	add_child(foley)
	(hurtbox as VharogHurtbox).guard = _guard
	health.changed.connect(_on_health_changed)
	_dress(_king_visual, true)
	_dress(_noble_visual, false)
	stage.add_child(_tongue)
	stage.remove_child(_tongue)
	add_child(_tongue)
	_tongue.from = func() -> Vector3: return visual.bone_point(&"jaw") + get_facing() * 0.22
	add_child(_jet)
	visual.position.y = 0.0
	state = State.CHASE
	_state_ticks = 0
	_was = global_position
	_loop("idle", 0.0)
	# Both bodies are drawn once before the fight, so the change does not stop the game.
	_king_visual.position.y = -20.0


func _exit_tree() -> void:
	super()
	if is_instance_valid(stage):
		stage.queue_free()


## The skin with its lights, the weapon and the feet of one body.
func _dress(body: CharacterVisual, king: bool) -> void:
	var player_node: AnimationPlayer = body.find_children("*", "AnimationPlayer", true, false)[0]
	for clip: String in VharogClips.ALL[&"king" if king else &"noble"]:
		if VharogClips.ALL[&"king" if king else &"noble"][clip]["loop"]:
			player_node.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	for mesh: MeshInstance3D in body.meshes():
		for surface: int in mesh.mesh.get_surface_count():
			var paint: BaseMaterial3D = mesh.mesh.surface_get_material(surface) as BaseMaterial3D
			if paint == null or paint.albedo_texture == null:
				continue
			var skin: ShaderMaterial = ShaderMaterial.new()
			skin.shader = SKIN
			skin.set_shader_parameter(&"albedo_map", paint.albedo_texture)
			skin.set_shader_parameter(&"rough_map", paint.roughness_texture)
			skin.set_shader_parameter(&"normal_map", paint.normal_texture)
			skin.set_shader_parameter(&"lights_map", LIGHTS[king])
			skin.set_shader_parameter(&"wet", 0.7 if king else 0.25)
			skin.next_pass = Ink.LINE
			mesh.set_surface_override_material(surface, skin)
			_skins.append(skin)
	var weapon: Node3D = WEAPONS[king].instantiate()
	body.attach("prop", weapon)
	weapon.transform = Transform3D(body.skeleton().get_bone_global_rest(body.skeleton().find_bone("prop")).basis.inverse(), Vector3.ZERO)
	if king:
		var chain: VharogChain = VharogChain.new()
		weapon.add_child(chain)
		chain.dress(weapon)
	var feet: VharogLimbs = VharogLimbs.new()
	body.skeleton().add_child(feet)
	feet.patience = 0.16 if king else 0.10
	feet.step_seconds = 0.34 if king else 0.22
	feet.step_height = 0.11 if king else 0.06
	feet.stepped.connect(func(_which: int, where: Vector3) -> void: _sole(where))
	body.set_meta(&"limbs", feet)
	if not king:
		limbs = feet


func form() -> StringName:
	return &"king" if is_king else &"noble"


func clip_info(clip: String) -> Dictionary:
	return VharogClips.ALL[form()].get(clip, {})


# --- the clock ---------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if HitStop.is_active():
		return
	if _warm > 0:
		_warm -= 1
		if _warm == 0 and not is_king:
			_king_visual.hide()
			_king_visual.position.y = 0.0
	if _wants_change and is_alive():
		_wants_change = false
		_change_state(State.ROAR)
	elif _answers and state == State.ATTACK:
		_answers = false
		_attack = riposte
		_change_state(State.ATTACK)
	super(delta)
	if is_queued_for_deletion():
		return
	var moved: Vector3 = global_position - _was
	_was = global_position
	_real_speed = lerpf(_real_speed, Vector2(moved.x, moved.z).length() / delta, 0.35)
	_watch_feet()
	_watch_face(delta)
	_watch_tongue()


func _change_state(new_state: State) -> void:
	if state == State.DEAD:
		return
	_end_blow()
	act = Act.NONE
	super(new_state)
	match new_state:
		State.ATTACK:
			_struck.clear()
			_once(_attack.animation, _attack.total_ticks(), 0.13)
		State.HURT:
			_glow = 0.0
			_once(&"broken", _hurt_ticks, 0.10)
		State.DEAD:
			_once(&"fall", 0, 0.12)
		State.ROAR:
			stage.clean()
			_once(&"burst", BURST_TICKS, 0.14)
		State.CHASE:
			_loop("guard" if not is_king else "idle", 0.22)


## Names that the common code would play at once, without a blend, are left empty: this class plays its own.
func _blow_clip() -> StringName:
	return &""


func _hurt_clip() -> StringName:
	return &""


func _stand(blend: float) -> void:
	if visual.has_clip(&"idle"):
		_loop("idle", blend)


func _roam() -> void:
	pass


## Nothing turns him at once, not even a heavy blow from behind.
func _face(direction: Vector3, max_step: float) -> void:
	super(direction, minf(max_step, 0.09))


## The dizziness of the common enemies sways a loop that he does not have: his posture breaks.
func stun(ticks: int, _has_stars: bool = true) -> void:
	if state in [State.ROAR, State.DEAD]:
		return
	_hurt_ticks = maxi(roundi(ticks * BOSS_STUN), 70)
	effects.play_at(data.sound_hurt, global_position)
	_change_state(State.HURT)
	effects.dizzy(self, data.height - 0.02, _hurt_ticks / 60.0)


func _loop(clip: String, blend: float, pace: float = 1.0) -> void:
	_pace = clip
	if visual.current_clip() == clip:
		visual.roam(StringName(clip), pace, blend)
		return
	# From one stride to the other the legs go on from the same share; from a pose they begin where the front foot stands.
	var share: float = -1.0 if _is_stride(visual.current_clip()) and _is_stride(clip) else 0.0
	visual.roam(StringName(clip), pace, blend, share)


func _is_stride(clip: String) -> bool:
	return clip in ["walk", "back", "left", "right", "run"]


func _once(clip: StringName, ticks: int, blend: float) -> void:
	_pace = clip
	var length: int = clip_info(clip)["ticks"]
	visual.roam(clip, float(length) / ticks if ticks > 0 else 1.0, blend, 0.0)
	_seen_clip = ""


# --- between blows -----------------------------------------------------------

func _approach(delta: float) -> void:
	_flinch_wait = maxi(_flinch_wait - 1, 0)
	if act != Act.NONE:
		_act_tick(delta)
		return
	if player == null or player.is_dead() or Engine.get_physics_frames() % 30 == 0:
		_choose_foe()
	if player == null or player.is_dead():
		_brake(delta, HALT[is_king])
		_loop("idle", 0.35)
		return
	var offset: Vector3 = player.global_position - global_position
	offset.y = 0.0
	var distance: float = offset.length()
	var toward: Vector3 = offset / distance if distance > 0.01 else get_facing()
	var angle: float = get_facing().signed_angle_to(toward, Vector3.UP)
	if not is_awake:
		_brake(delta, HALT[is_king])
		_loop("idle", 0.3)
		if distance < NOTICE_RANGE and _can_see_player():
			is_awake = true
			rests = FIRST_REST_TICKS
			_begin_act(Act.NOTICE, NOTICE_TICKS)
			_once(&"notice", NOTICE_TICKS, 0.12)
			foley.call(&"tocar", &"placas_em_guarda", global_position + Vector3.UP * 1.6)
		return
	rests -= 1
	if is_king and not _did_tide and health.health <= health.max_health * TIDE_SHARE and is_on_floor():
		_did_tide = true
		_strike_with(tide)
		return
	if rests <= 0 and absf(angle) < 0.5:
		var next: AttackData = _pick(distance)
		if next != null:
			_strike_with(next)
			return
	if absf(angle) > (GAZE if _real_speed < 0.5 else 1.6):
		if _real_speed > 0.5:
			_brake(delta, HALT[is_king])
			_stride_on(delta)
		else:
			_turn(clampf(angle, -PI * 0.5, PI * 0.5))
		return
	if is_king:
		_march(distance, toward, delta)
	else:
		_dance(distance, toward, delta)


func _strike_with(attack: AttackData) -> void:
	_choose_foe()
	_attack = attack
	_recent.append(attack)
	if _recent.size() > 2:
		_recent.pop_front()
	rests = REST_TICKS[is_king]
	director.claim(self, attack.cost)
	_change_state(State.ATTACK)


## The nearest one that is alive. He keeps the same one until the blow is over.
func _choose_foe() -> void:
	var best: float = INF
	for foe: Player in foes:
		if not is_instance_valid(foe) or foe.is_dead():
			continue
		var away: float = foe.global_position.distance_to(global_position) - (1.0 if foe == player else 0.0)
		if away < best:
			best = away
			player = foe


func _pick(distance: float) -> AttackData:
	var fitting: Array[AttackData] = []
	for attack: AttackData in data.attacks:
		var repeats: bool = _recent.size() == 2 and _recent[0] == attack and _recent[1] == attack
		if distance >= attack.min_range and distance <= attack.max_range and _cooldowns.get(attack, 0) == 0 and not repeats:
			fitting.append(attack)
	if fitting.is_empty() or not _can_see_player():
		return null
	return fitting[randi() % fitting.size()]


## The noble: closes in, goes around at the distance of the lance and gives ground. The legs never cross.
func _dance(distance: float, toward: Vector3, delta: float) -> void:
	_face(toward, TURN_RATE[false] * delta)
	_side_ticks -= 1
	if _side_ticks <= 0:
		_side_ticks = randi_range(110, 230)
		_side = -_side
	var clip: String = _pace if _is_stride(_pace) else "right"
	var way: Vector3 = Vector3.ZERO
	if distance > (RUN_FROM if _pace != "run" else FAR + 0.6):
		clip = "run"
		way = toward
	elif distance > (FAR if _pace != "walk" else FAR - 0.5):
		clip = "walk"
		way = toward
	elif distance < (TOO_NEAR if _pace != "back" else NEAR + 0.2):
		clip = "back"
		way = -toward
	else:
		clip = "right" if _side > 0.0 else "left"
		way = toward.cross(Vector3.UP) * _side
	_go(clip, way, delta)


## The king walks straight, slowly. For what is far there is the leap.
func _march(distance: float, toward: Vector3, delta: float) -> void:
	if _is_stride(_pace):
		_face(toward, TURN_RATE[true] * delta)
	if distance > (2.9 if _is_stride(_pace) else 3.4):
		_go("walk", toward, delta)
	elif distance < 1.5:
		_go("back", -toward, delta)
	elif _is_stride(_pace) and _real_speed > 0.15:
		_brake(delta, HALT[true])
		_stride_on(delta)
	else:
		_brake(delta, HALT[true])
		_loop("idle", 0.3)


## Moves and matches the legs to the real speed. Against a wall the legs stop too.
func _go(clip: String, way: Vector3, delta: float) -> void:
	var speed: float = clip_info(clip)["speed"]
	if _blocked > 0:
		# He waits on guard with the wall at his back and then goes to another side.
		_blocked -= 1
		_brake(delta, HALT[is_king])
		_loop("guard", 0.22)
		return
	var goal: Vector3 = _path_way(way) * speed
	var ground: Vector3 = Vector3(velocity.x, 0.0, velocity.z).move_toward(goal, (9.0 if not is_king else 4.0) * delta)
	velocity = Vector3(ground.x, velocity.y, ground.z)
	_pushing = _pushing + 1 if is_on_wall() and _real_speed < speed * 0.5 else 0
	if _pushing > PUSH_TICKS:
		_pushing = 0
		_blocked = 40
		_side = -_side
		_side_ticks = 160
		return
	_loop(clip, 0.2, clampf(_real_speed / speed, 0.8, 1.2) if _real_speed > speed * 0.5 else 0.8)


## Around the walls, when there is a map of the floor.
func _path_way(way: Vector3) -> Vector3:
	if way.dot((player.global_position - global_position).normalized()) < 0.7 or _can_see_player():
		return way
	var path: PackedVector3Array = NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, player.global_position, true)
	for point: Vector3 in path:
		var step: Vector3 = Vector3(point.x - global_position.x, 0.0, point.z - global_position.z)
		if step.length() > 0.4:
			return step.normalized()
	return way


## The step that began goes on until the body has stopped.
func _stride_on(_delta: float) -> void:
	if _is_stride(_pace) and _real_speed > 0.25:
		_loop(_pace, 0.2, clampf(_real_speed / float(clip_info(_pace)["speed"]), 0.5, 1.2))
	else:
		_loop("guard" if not is_king else "idle", 0.2)


func _begin_act(what: Act, ticks: int) -> void:
	act = what
	_act_ticks = 0
	_act_length = ticks


## Up to a quarter of a turn with two supports. The body follows the same curve that the clip was made with.
func _turn(by: float) -> void:
	var clip: StringName = &"turn_l" if by > 0.0 else &"turn_r"
	_begin_act(Act.TURN, clip_info(clip)["ticks"])
	_turn_from = visual.rotation.y
	_turn_by = by
	velocity.x = 0.0
	velocity.z = 0.0
	_once(clip, 0, 0.12)
	foley.call(&"tocar", &"giro_no_lodo", global_position, -4.0 if not is_king else 0.0)


func _act_tick(delta: float) -> void:
	_act_ticks += 1
	_brake(delta, HALT[is_king])
	match act:
		Act.TURN:
			var ends: Array = clip_info(visual.current_clip()).get("turn", [3, _act_length - 3])
			visual.rotation.y = _turn_from + _turn_by * smoothstep(float(ends[0]), float(ends[1]), float(_act_ticks))
		Act.NOTICE:
			if _act_ticks > 14:
				_face(_toward(), 2.4 * delta)
	if _act_ticks >= _act_length:
		act = Act.NONE
		_loop("guard" if not is_king else "idle", 0.15)


func _toward() -> Vector3:
	var offset: Vector3 = player.global_position - global_position
	offset.y = 0.0
	return offset.normalized()


# --- blows -------------------------------------------------------------------

func _warn() -> Node3D:
	_place = global_position
	match _attack.animation:
		&"leap":
			var offset: Vector3 = player.global_position - global_position
			offset.y = 0.0
			_landing = global_position + offset.limit_length(_attack.reach)
			if not HitQuery.is_clear(get_world_3d().direct_space_state, global_position, _landing):
				_landing = global_position
			_landing = effects.ground(_landing + Vector3.UP * 0.4)
			return effects.spot_warning(_landing, _attack.radius, _attack.startup_ticks)
		&"lunge":
			return effects.lane_warning(self, _attack.reach + TIP, LUNGE_WIDTH * 2.0, _attack.startup_ticks)
		&"lash":
			return effects.lane_warning(self, _attack.reach, _attack.radius * 2.0, _attack.startup_ticks)
		&"wrath":
			var mark: Node3D = effects.ground_warning(self, _attack.radius, 360.0, _attack.startup_ticks)
			mark.position += Vector3.FORWARD * WRATH_AHEAD
			return mark
		&"tide":
			_tide_spots.clear()
			for i: int in TIDE_ZONES:
				var spot: Vector3 = global_position + get_facing().rotated(Vector3.UP, TAU * (i + 0.5) / TIDE_ZONES) * TIDE_AWAY
				if HitQuery.is_clear(get_world_3d().direct_space_state, global_position, spot):
					_tide_spots.append(effects.ground(spot + Vector3.UP * 0.4))
					_marks.append(effects.spot_warning(_tide_spots[-1], TIDE_RADIUS, _attack.startup_ticks))
			return null
		&"seed", &"parry":
			# The drop has its own mark, where it will fall. The guard hurts nobody.
			return null
	return effects.ground_warning(self, _attack.radius, _attack.arc_deg, _attack.startup_ticks)


func _attack_tick(delta: float) -> void:
	var attack: AttackData = _attack
	var t: int = _state_ticks
	var first: int = attack.startup_ticks + 1
	_move_in_attack(attack, delta)
	if t <= attack.startup_ticks * attack.aim_share:
		_face(_toward(), TURN_RATE[is_king] * 1.4 * delta)
	if t == first - Sounds.lead_ticks(data.sound_swing) and attack.animation in [&"thrust", &"lunge", &"riposte", &"wrath", &"lash", &"seed"]:
		effects.play_at(data.sound_swing, global_position)
	_moment(t, first)
	if t >= first and t < first + attack.active_ticks:
		_hurt_around(attack, t - first)
	elif t == first + attack.active_ticks:
		_give_slot_back()
	if t >= attack.total_ticks():
		rests = maxi(rests, REST_TICKS[is_king])
		_change_state(State.CHASE)


## What is seen and heard in each blow, by its tick.
func _moment(t: int, first: int) -> void:
	var ahead: Vector3 = get_facing()
	match _attack.animation:
		&"thrust":
			if t == first - 4:
				stage.along(&"agulha", global_position, ahead, _attack.radius, 3.2)
		&"lunge":
			if t == first:
				stage.along(&"investida", global_position, ahead, _attack.reach + TIP, 4.1)
				effects.dust(global_position, -ahead, 14)
		&"seed":
			if t == 6:
				_seed_drop = VharogSeed.drop(0.11)
				_seed_drop.scale = Vector3.ONE * 0.05
				var holder: Node3D = Node3D.new()
				holder.add_child(_seed_drop)
				visual.attach("prop", holder)
				holder.position = visual.skeleton().get_bone_global_rest(visual.skeleton().find_bone("prop")).basis.inverse() * Vector3.FORWARD * (TIP + 0.02)
				_seed_drop.create_tween().tween_property(_seed_drop, ^"scale", Vector3.ONE, 0.6)
			if t in [22, 28, 34]:
				effects.dust(effects.ground(_weapon_point(TIP) + Vector3.UP * 0.5), Vector3.UP, 4)
			if t == first:
				_let_drop_go()
				_throw_seed()
		&"leap":
			if t == 6:
				foley.call(&"tocar", &"flexao_do_rei", global_position)
			if t == 39:
				effects.dust(global_position, Vector3.UP, 16)
			if t == first:
				stage.cards.show_card(&"vharog", &"salto", global_position, _attack.radius * 2.55)
				effects.quake(global_position, _attack.radius, data.sound_slam, Color(0.36, 0.42, 0.24))
				_sole(limbs.soles[0])
				_sole(limbs.soles[1])
		&"spew":
			if t == 8:
				_fill_bag(true)
			if t == first:
				_jet.open(visual.bone_point(&"jaw").y - global_position.y - 0.1)
				_fill_bag(false)
			if t >= first and t < first + _attack.active_ticks and (t - first) % 20 == 0:
				stage.along(&"jato", global_position, ahead, _attack.radius, _attack.radius)
			if t == first + _attack.active_ticks:
				_jet.close()
				stage.pool(global_position + ahead * 3.1, 1.4, 300, _pulse_damage(20.0))
		&"wrath":
			if t == first:
				var where: Vector3 = _wrath_place()
				stage.cards.show_card(&"vharog", &"maca", where, _attack.radius * 2.5)
				effects.quake(where, _attack.radius, data.sound_slam, Color(0.36, 0.42, 0.24))
			if t == first + 34:
				effects.dust(_wrath_place(), Vector3.UP, 12)
		&"tide":
			if t == 6:
				foley.call(&"tocar", &"aviso_da_mare", global_position)
				_fill_bag(true)
			if t == first:
				_fill_bag(false)
				effects.quake(global_position + ahead * 0.5, 1.8, data.sound_slam, Color(0.36, 0.42, 0.24))
				for spot: Vector3 in _tide_spots:
					stage.pool(spot, TIDE_RADIUS, TIDE_TICKS, _pulse_damage(26.0), &"mare")
		&"lash":
			if t == 6:
				_fill_bag(true)
			if t == first - 1:
				_fill_bag(false)


func _pulse_damage(base: float) -> int:
	return roundi(base * damage_mult)


func _wrath_place() -> Vector3:
	return effects.ground(global_position + get_facing() * WRATH_AHEAD + Vector3.UP * 0.5)


## The blows of the ticks that count. Each one is hurt once, whoever they are and however many.
func _hurt_around(attack: AttackData, tick: int) -> void:
	var ahead: Vector3 = get_facing()
	match attack.animation:
		&"thrust", &"riposte":
			for victim: Hurtbox in _find(global_position, attack.radius, attack.arc_deg):
				_wound(victim, ahead)
		&"lunge":
			var gone: float = (global_position - _place).dot(ahead)
			for victim: Hurtbox in _find(global_position, TIP + 2.0, 360.0):
				var along: float = (victim.global_position - _place).dot(ahead)
				if along > gone - 0.4 and along - victim.body_radius < minf(gone + TIP, attack.reach + TIP) and _aside(victim) < LUNGE_WIDTH + victim.body_radius:
					_wound(victim, ahead)
		&"leap":
			for victim: Hurtbox in _find(global_position, attack.radius, 360.0):
				_wound(victim, _away_from(global_position, victim))
		&"wrath":
			var where: Vector3 = _wrath_place()
			for victim: Hurtbox in _find(where, attack.radius, 360.0):
				_wound(victim, _away_from(global_position, victim))
		&"spew":
			if tick % SPEW_PULSE == 0:
				_struck.clear()
				for victim: Hurtbox in _find(global_position, attack.radius, attack.arc_deg):
					_wound(victim, ahead)
		&"lash":
			_lash(attack, tick)


func _find(where: Vector3, reach: float, arc: float) -> Array[Hurtbox]:
	return HitQuery.find(get_world_3d().direct_space_state, where, get_facing(), reach, arc, HitQuery.PLAYER_HURTBOX_MASK)


func _aside(victim: Hurtbox) -> float:
	var offset: Vector3 = victim.global_position - _place
	offset.y = 0.0
	return (offset - get_facing() * offset.dot(get_facing())).length()


func _away_from(where: Vector3, victim: Hurtbox) -> Vector3:
	var way: Vector3 = victim.global_position - where
	way.y = 0.0
	return way.normalized() if way.length() > 0.1 else get_facing()


func _wound(victim: Hurtbox, way: Vector3) -> bool:
	if _struck.has(victim) or not victim.take(Hit.new(roundi(_attack.damage * damage_mult), way, _attack.knockback, _attack.heavy)):
		return false
	_struck.append(victim)
	_attack_landed = true
	return true


## The tongue goes out in the first ticks and catches one. It never goes through a wall.
func _lash(attack: AttackData, tick: int) -> void:
	if _caught != null:
		return
	var ahead: Vector3 = get_facing()
	var reach: float = attack.reach * minf((tick + 1) / 5.0, 1.0)
	var free: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.2, global_position + Vector3.UP * 1.2 + ahead * reach, HitQuery.WORLD_MASK))
	if not free.is_empty():
		reach = (free["position"] as Vector3).distance_to(global_position + Vector3.UP * 1.2)
	_tongue.point = global_position + ahead * reach + Vector3.UP * 1.15
	_tongue.out = 1.0
	_place = global_position
	var best: Hurtbox = null
	for victim: Hurtbox in _find(global_position, reach, 360.0):
		var along: float = (victim.global_position - global_position).dot(ahead)
		if along > 0.2 and _aside(victim) < attack.radius + victim.body_radius and (best == null or along < (best.global_position - global_position).dot(ahead)):
			best = victim
	if best == null:
		return
	var way: Vector3 = _away_from(global_position, best)
	var far: float = Vector2(best.global_position.x - global_position.x, best.global_position.z - global_position.z).length()
	var who: Player = best.owner as Player
	# The speed that the fallen one loses exactly at the edge of the belly.
	var grip: float = who.acceleration * Player.KNOCKDOWN_GRIP if who != null else 20.0
	var hit: Hit = Hit.new(roundi(attack.damage * damage_mult), -way, sqrt(2.0 * grip * maxf(far - PULL_END, 0.0)), true)
	if not best.take(hit):
		return
	_struck.append(best)
	_attack_landed = true
	_caught = who
	_caught_ticks = 0
	stage.cards.show_card(&"vharog", &"lingua", best.global_position + Vector3.UP * 1.1, 1.4)


func _watch_tongue() -> void:
	if _caught != null:
		_caught_ticks += 1
		var reaches: bool = is_instance_valid(_caught) and HitQuery.is_clear(get_world_3d().direct_space_state, global_position, _caught.global_position)
		var near: bool = reaches and Vector2(_caught.global_position.x - global_position.x, _caught.global_position.z - global_position.z).length() < PULL_END + 0.25
		if state != State.ATTACK or not reaches or near or _caught_ticks > 40:
			_let_go_of()
		else:
			_tongue.point = _caught.global_position + Vector3.UP * 1.05
			_tongue.out = 1.0
	elif _tongue.out > 0.0 and not (state == State.ATTACK and _attack.shape == AttackData.Shape.LASH and _state_ticks <= _attack.startup_ticks + _attack.active_ticks):
		_tongue.out = maxf(_tongue.out - 0.14, 0.0)


## Whoever was being pulled stops there.
func _let_go_of() -> void:
	if _caught != null and is_instance_valid(_caught) and state != State.ATTACK and not _caught.is_dead():
		_caught.velocity.x = 0.0
		_caught.velocity.z = 0.0
	_caught = null


func _throw_seed() -> void:
	var offset: Vector3 = _toward()
	var far: float = clampf(Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z).length(), 2.4, _attack.reach)
	# It goes where the lance points, not where the player ran to.
	var way: Vector3 = get_facing()
	if way.angle_to(offset) < 0.12:
		way = offset
	var to: Vector3 = effects.ground(global_position + way * far + Vector3.UP * 0.6)
	var seed_: VharogSeed = VharogSeed.new()
	seed_.setup(stage, effects, _weapon_point(TIP), to, _attack, roundi(_attack.damage * damage_mult), _pulse_damage(20.0))
	stage.add_child(seed_)
	var mark: Node3D = effects.spot_warning(to, _attack.radius, seed_.ticks())
	seed_.tree_exiting.connect(func() -> void:
		if is_instance_valid(mark):
			mark.queue_free())


func _weapon_point(along: float) -> Vector3:
	var skeleton: Skeleton3D = visual.skeleton()
	var bone: int = skeleton.find_bone(&"prop")
	var way: Vector3 = skeleton.get_bone_global_rest(bone).basis.inverse() * Vector3.FORWARD
	return skeleton.global_transform * (skeleton.get_bone_global_pose(bone) * (way * along))


func _move_in_attack(attack: AttackData, delta: float) -> void:
	var t: int = _state_ticks
	if attack.shape == AttackData.Shape.LEAP:
		var leaves: int = clip_info("leap")["air"][0]
		if t > leaves and t <= attack.startup_ticks:
			var way: Vector3 = (_landing - global_position) * 60.0 / (attack.startup_ticks - t + 1)
			velocity = Vector3(way.x, velocity.y, way.z)
		else:
			_brake(delta, 120.0)
	elif attack.shape == AttackData.Shape.LANE and t > attack.startup_ticks and t <= attack.startup_ticks + attack.active_ticks:
		var run: Vector3 = get_facing() * attack.reach * 60.0 / attack.active_ticks
		velocity = Vector3(run.x, velocity.y, run.z)
	else:
		_brake(delta, 120.0 if t > attack.startup_ticks else 14.0)


## Only from the front, only in the ticks of the guard. The answer comes in the next tick, out of the callback of the blow.
func _guard(hit: Hit) -> bool:
	if state != State.ATTACK or _attack.animation != &"parry" or _state_ticks <= _attack.startup_ticks or _state_ticks > _attack.startup_ticks + _attack.active_ticks:
		return false
	var from: Vector3 = Vector3(-hit.direction.x, 0.0, -hit.direction.z).normalized()
	if from.dot(get_facing()) < PARRY_FRONT:
		return false
	if not _answers:
		_answers = true
		var where: Vector3 = _weapon_point(0.4)
		stage.cards.show_card(&"vharog", &"aparar", where, 1.65)
		foley.call(&"tocar", &"aparar", where)
		HitStop.request(4)
	return true


## Everything that belongs to the blow of now: marks, tongue, jet, drop and the light of the bag.
func _end_blow() -> void:
	for mark: Node3D in _marks:
		if is_instance_valid(mark):
			mark.queue_free()
	_marks.clear()
	_jet.close()
	_let_drop_go()
	_fill_bag(false)
	_answers = false
	if _caught != null:
		var was: State = state
		state = State.HURT
		_let_go_of()
		state = was


func _let_drop_go() -> void:
	if is_instance_valid(_seed_drop):
		_seed_drop.get_parent().get_parent().queue_free()
	_seed_drop = null


func _fill_bag(on: bool) -> void:
	if is_instance_valid(_bag):
		_bag.queue_free()
	_bag = null
	if on:
		_bag = Node3D.new()
		visual.attach("throat", _bag)
		stage.loop(&"papo", _bag.global_position + get_facing() * 0.2, 1.4, _bag)


# --- the change --------------------------------------------------------------

func _on_health_changed(now: int, maximum: int) -> void:
	if not is_king and now > 0 and now * 2 <= maximum and state != State.ROAR:
		_wants_change = true


func _roar_tick(delta: float) -> void:
	_brake(delta, 12.0)
	var t: int = _state_ticks
	var pulls: int = VharogClips.ALL[&"king"]["rise"]["pull"]
	if t == 20:
		effects.dust(effects.ground(_weapon_point(BUTT) + Vector3.UP * 0.5), Vector3.UP, 12)
	elif t == int(VharogClips.ALL[&"noble"]["burst"]["flash"]):
		var clasp: Vector3 = visual.bone_point(&"chest") + get_facing() * 0.25 + Vector3.UP * 0.12
		stage.cards.show_card(&"vharog", &"ruptura", clasp, 5.6)
		effects.shake(0.25)
		effects.play_at(&"king_enrage", global_position)
	elif t == BURST_TICKS:
		_become_king()
	elif t == BURST_TICKS + pulls:
		effects.dust(global_position + get_facing() * 1.1, Vector3.UP, 18)
		effects.play_at(&"king_roar", global_position)
		effects.shake(0.2)
	elif t == BURST_TICKS + RISE_CLIP_TICKS:
		_loop("guard", 0.25)
	elif t >= BURST_TICKS + RISE_CLIP_TICKS + SETTLE_TICKS:
		rests = 8
		_change_state(State.CHASE)


## The body, the size and the blows change. The health, the target, the place and the side he looks to stay.
func _become_king() -> void:
	is_king = true
	data = king_data
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = KING_RADIUS
	body.height = KING_HEIGHT
	_make_room(body)
	for owner_of_shape: Node in [self, hurtbox]:
		var shape: CollisionShape3D = owner_of_shape.get_node(^"Shape") as CollisionShape3D
		shape.shape = body
		shape.position.y = KING_HEIGHT * 0.5
	hurtbox.body_radius = KING_RADIUS
	_receiver.setup(data.impact, data.mass)
	_king_visual.rotation.y = _noble_visual.rotation.y
	_king_visual.position.y = 0.0
	_king_visual.show()
	_noble_visual.hide()
	visual = _king_visual
	limbs = _king_visual.get_meta(&"limbs")
	limbs.forget()
	_king_visual.reset_physics_interpolation()
	_recent.clear()
	_cooldowns.clear()
	_side_ticks = 0
	_once(&"rise", RISE_CLIP_TICKS, 0.0)
	changed_body.emit()


## A wider body needs room: near a wall he comes out of it by the shortest way.
func _make_room(body: CapsuleShape3D) -> void:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = HitQuery.WORLD_MASK
	for ring: int in 9:
		for i: int in (1 if ring == 0 else 12):
			var place: Vector3 = global_position + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 12.0) * ring * 0.15
			query.transform = Transform3D(Basis.IDENTITY, place + Vector3.UP * (KING_HEIGHT * 0.5 + 0.06))
			if space.intersect_shape(query, 1).is_empty():
				global_position = place
				if ring > 0:
					reset_physics_interpolation()
				return


# --- reactions and the end ---------------------------------------------------

func _on_hit_taken(hit: Hit) -> void:
	super(hit)
	# Enough to be felt on the shoulder, never enough to leave the feet.
	if hit.damage < health.health and state == State.CHASE and act == Act.NONE and hit.skill and _flinch_wait == 0 and is_awake:
		_flinch_wait = 70
		_begin_act(Act.FLINCH, clip_info("hurt")["ticks"])
		_once(&"hurt", 0, 0.05)
	is_awake = true


func _on_died() -> void:
	if _last_hit == null:
		_last_hit = Hit.new(0, -get_facing(), 0.0)
	super()
	stage.clean()
	_wants_change = false
	velocity = Vector3.ZERO
	effects.slow_time(0.35, 0.5)


func _dead_tick(delta: float) -> void:
	var t: int = _state_ticks
	var lands: int = clip_info("fall")["contact"]
	_brake(delta, 12.0)
	velocity += get_gravity() * delta
	move_and_slide()
	if t == maxi(lands - CROWN_LEAD, 1):
		foley.call(&"tocar", &"queda_da_coroa", global_position + Vector3.UP * data.height * 0.8)
	if t == lands:
		effects.quake(global_position + get_facing().cross(Vector3.UP) * (-0.8 if is_king else 0.0), 1.8 if is_king else 1.0, &"", Color(0.36, 0.42, 0.24))
	if t > GONE_TICKS - 110:
		visual.position.y -= 0.8 * delta
	if t >= GONE_TICKS:
		queue_free()


# --- feet, face and lights ---------------------------------------------------

## The clip says when each sole stands and when it lands.
func _watch_feet() -> void:
	var clip: String = visual.current_clip()
	var info: Dictionary = clip_info(clip)
	limbs.is_on = state != State.DEAD
	limbs.two = 0.0
	if info.is_empty():
		return
	var frame: float = (visual.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).current_animation_position * 60.0
	var ends: float = info["ticks"]
	for side: int in 2:
		limbs.down[side] = _is_in(info["down_r" if side == 0 else "down_l"], frame) and not (clip == "leap" and frame > 37.0 and frame < 84.0)
	if _is_in(info["two"], frame):
		limbs.two = 1.0
	if clip == _seen_clip and state != State.DEAD:
		for step: Array in info["steps"]:
			var lands: float = fmod(float(step[0]), ends) if info["loop"] else float(step[0])
			var crossed: bool = (_seen_frame < lands and frame >= lands) if frame >= _seen_frame else (lands > _seen_frame or lands <= frame)
			if crossed and not (clip == "leap"):
				_sole(limbs.soles[0 if step[1] == "r" else 1])
	_seen_clip = clip
	_seen_frame = frame
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for side: int in 2:
		var sole: Vector3 = limbs.soles[side]
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(sole.x, global_position.y + 0.7, sole.z), Vector3(sole.x, global_position.y - 0.7, sole.z), HitQuery.WORLD_MASK))
		var is_floor: bool = not hit.is_empty() and (hit["normal"] as Vector3).y > 0.7 and is_on_floor()
		limbs.floors[side] = lerpf(limbs.floors[side], (hit["position"] as Vector3).y - global_position.y if is_floor else 0.0, 0.3)
		limbs.slopes[side] = limbs.slopes[side].slerp(Quaternion(Vector3.UP, hit["normal"]) if is_floor and limbs.down[side] else Quaternion.IDENTITY, 0.3)


func _is_in(ranges: Array, frame: float) -> bool:
	for pair: Array in ranges:
		if frame >= pair[0] - 0.01 and frame < pair[1] + 0.99:
			return true
	return false


func _sole(where: Vector3) -> void:
	foley.call(&"tocar", &"rei_passo" if is_king else &"nobre_passo", where)
	if is_wet.call(where):
		stage.cards.show_card(&"vharog", &"passo", effects.ground(where + Vector3.UP * 0.3), 1.5 if is_king else 0.85)
	if is_king:
		effects.shake(0.05)


## Where he looks, the lids and how much the bag shines.
func _watch_face(delta: float) -> void:
	limbs.look = 0.0
	var aims: bool = state == State.CHASE or (state == State.ATTACK and _state_ticks < _attack.startup_ticks * maxf(_attack.aim_share, 0.2))
	if aims and is_awake and player != null and not player.is_dead() and act != Act.TURN:
		limbs.look = clampf(get_facing().signed_angle_to(_toward(), Vector3.UP), -GAZE, GAZE)
	elif act == Act.TURN:
		limbs.look = clampf(get_facing().signed_angle_to(_toward(), Vector3.UP), -GAZE, GAZE) * 0.6
	_blink_ticks -= 1
	if _blink_ticks <= 0:
		_blink_ticks = randi_range(110, 380) if randf() > 0.2 else 16
	var goal: float = 0.16 if is_king else 0.10
	if state == State.HURT or state == State.DEAD:
		goal = 0.0
	elif state == State.ATTACK and _attack.animation in [&"spew", &"tide", &"lash"]:
		goal = 2.2 * smoothstep(0.1, 0.95, float(_state_ticks) / _attack.startup_ticks) if _state_ticks <= _attack.startup_ticks else 0.9 if _attack.animation == &"spew" and _state_ticks < 110 else 0.1
	elif state == State.ROAR:
		goal = clampf(_state_ticks / 60.0, 0.0, 1.6) if _state_ticks < BURST_TICKS + 50 else 0.2
	_glow = lerpf(_glow, goal, 1.0 - exp(-9.0 * delta))
	var lids: float = 1.0 if _blink_ticks < 7 else 0.0
	var eyes: float = 1.7
	if state == State.DEAD:
		eyes = maxf(1.7 - _state_ticks / 60.0, 0.0)
	for skin: ShaderMaterial in _skins:
		skin.set_shader_parameter(&"throat_power", _glow)
		skin.set_shader_parameter(&"blink", lids)
		skin.set_shader_parameter(&"eye_power", eyes)
	if _jet.visible:
		_jet.global_transform = Transform3D(visual.global_basis.orthonormalized(), visual.bone_point(&"jaw") + get_facing() * 0.32 + Vector3.DOWN * 0.10)
