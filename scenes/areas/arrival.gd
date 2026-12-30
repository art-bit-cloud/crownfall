class_name Arrival
extends Node3D
## The arrival at the castle, at the end of the way: the hero comes over the last hill, the crows leave, the gate opens for the one that
## guards it, the hero draws his weapon, and the fight begins without a cut. Everything follows one clock. Seeing it to the end and
## skipping it leave the same world behind. Places are those of the castle: x to the side, y up from its yard, z out of the gate.

## The scene is over and the fight began.
signal began
## The guard fell and the gate is open.
signal opened

const SKIP_SECONDS: float = 0.8
const HERO_FROM: float = 58.5
const HERO_AT: float = 47.0
const WALK_END: float = 6.6
const GUARD: Vector3 = Vector3(0.0, 0.0, 23.5)
## Clock at which things happen.
const CROWS_FLY: float = 7.2
const DARKEN: float = 7.0
const BARS_UP: float = 10.6
const DOORS: float = 11.4
const COMES: float = 12.4
## From here on it is his own clip, which walks on, stops, pulls the chains and roars.
const PULLS: float = 15.88
const BARS_FALL: float = 18.1
const DRAW: float = 23.5
const TITLE: float = 24.6
const TITLE_END: float = 27.7
const HOME: float = 25.5
const END: float = 28.9
## Where he begins to walk, in the dark of the passage, and metres in a second.
const DEEP: float = 10.0
const PACE: float = 2.22
## Metres between the beginning of his clip and its end.
const BEHIND: float = 5.78
const BARS_HIGH: float = 4.3
## Height of the bone of the head for which the last shot was made. For who is lower, or crouches, the lens looks lower, and the title stays off the face.
const HEAD: float = 1.78
## How strong the guard is here, beside the one of the hunts: the hero has only just begun.
const HEALTH: float = 0.42
const HARM: float = 0.6
## Seconds, eye, where it looks, angle. Heights are above the yard.
const SHOTS: Array[Array] = [
	# over the hill, behind the hero, until the whole castle is seen
	[[0.0, Vector3(1.3, -1.5, 63.6), Vector3(0.2, 0.2, 50.0), 46.0], [2.6, Vector3(1.0, -0.1, 59.8), Vector3(0.0, 1.7, 34.0), 47.0], [7.0, Vector3(-2.3, 1.7, 54.6), Vector3(0.6, 6.2, 10.0), 52.0]],
	# the crows on the tower of the gate
	[[7.0, Vector3(1.9, 15.6, 29.5), Vector3(-5.4, 14.4, 20.5), 40.0], [10.4, Vector3(2.9, 14.6, 31.0), Vector3(-5.8, 16.6, 18.0), 44.0]],
	# the gate, from the ground
	[[10.4, Vector3(0.7, 0.55, 30.0), Vector3(0.0, 3.1, 18.0), 46.0], [15.88, Vector3(0.45, 0.60, 26.6), Vector3(0.0, 2.1, 17.0), 40.0]],
	# he comes out
	[[15.88, Vector3(-3.0, 0.6, 27.4), Vector3(0.1, 1.5, 19.2), 40.0], [19.4, Vector3(-2.5, 0.9, 29.2), Vector3(0.0, 1.7, 22.6), 42.0]],
	# and roars
	[[19.4, Vector3(1.9, 1.0, 28.2), Vector3(0.0, 2.0, 23.2), 40.0], [23.2, Vector3(1.4, 1.2, 27.0), Vector3(0.0, 2.3, 23.3), 37.0]],
	# the hero answers
	[[23.2, Vector3(-1.25, 0.55, 43.7), Vector3(0.05, 0.95, 47.2), 40.0], [25.5, Vector3(-1.05, 0.65, 44.0), Vector3(0.05, 1.05, 47.2), 38.0]],
]
## Clock, sound, decibels, where.
const NOISES: Array[Array] = [
	[CROWS_FLY, "opening/crows", 2.0, Vector3(-5.6, 15.0, 21.5)], [BARS_UP, "sfx/gate_open", 0.0, Vector3(0, 3, 18)],
	[DOORS, "sfx/gate_open", -3.0, Vector3(0, 2, 17)], [BARS_FALL, "sfx/hit_wall_1", 6.0, Vector3(0, 1, 18.6)], [BARS_FALL + 0.03, "sfx/king_slam_2", 1.0, Vector3(0, 1, 18.6)],
	[TITLE, "opening/bell", 0.0, Vector3(0, 12, 10)],
	[COMES + 0.2, "opening/chain_drag", 1.0, Vector3(0, 0.5, 18)], [PULLS + 3.75, "opening/chain_pull", 0.0, Vector3(0, 1.2, 23)], [PULLS + 5.25, "opening/chain_pull", 2.0, Vector3(0, 1.6, 23)],
	[PULLS + 5.75, "sfx/king_roar", 3.0, Vector3(0, 2.4, 23.5)],
	# his feet, as in his clip
	[PULLS + 0.33, "sfx/brute_step_1", -1.0, Vector3(0, 0.2, 21)], [PULLS + 0.83, "sfx/brute_step_2", -1.0, Vector3(0, 0.2, 21)], [PULLS + 1.33, "sfx/brute_step_3", -1.0, Vector3(0, 0.2, 21)], [PULLS + 1.83, "sfx/brute_step_1", -1.0, Vector3(0, 0.2, 21)], [PULLS + 2.33, "sfx/brute_step_2", -1.0, Vector3(0, 0.2, 21)], [PULLS + 2.93, "sfx/brute_step_3", -1.0, Vector3(0, 0.2, 21)],
]
const CROWS: Array[Vector3] = [Vector3(-6.6, 14.72, 21.85), Vector3(-5.9, 14.72, 21.85), Vector3(-4.6, 14.72, 21.85), Vector3(-3.3, 13.72, 21.85), Vector3(-7.9, 13.72, 21.85), Vector3(4.6, 14.72, 21.85), Vector3(6.5, 14.72, 21.85)]

var clock: float = 0.0
var is_running: bool = false
var is_done: bool = false
var guard: Enemy

var _field: Field
var _castle: Node3D
var _player: Player
var _arena: Arena
var _rig: CameraRig
var _layer: StoryBars
var _bars: Node3D
var _leaves: Array[Node3D] = []
var _block: CollisionShape3D = CollisionShape3D.new()
var _fires: Array[OmniLight3D] = []
var _crows: Array[Crow] = []
var _eye: Camera3D = Camera3D.new()
var _lamp: SpotLight3D = SpotLight3D.new()
var _before: float = -0.001
var _is_leaving: bool = false
var _hint_time: float = 0.0
var _shaken: float = 0.0
var _walked: float = 0.0
var _sun: DirectionalLight3D
var _sun_energy: float = 0.0
var _air: Environment
var _air_was: Dictionary[StringName, float] = {}
var _home: Transform3D
var _home_fov: float = 60.0
var _drop: float = 0.0


func setup(field: Field, player: Player, arena: Arena, rig: CameraRig, layer: StoryBars) -> void:
	_field = field
	_player = player
	_arena = arena
	_rig = rig
	_layer = layer
	_castle = field.get_node(^"Castle")
	_bars = _castle.get_node(^"Portcullis")
	_leaves = [_castle.get_node(^"DoorLeft"), _castle.get_node(^"DoorRight")]
	_fires = [_castle.get_node(^"FireLeft/Fire"), _castle.get_node(^"FireRight/Fire")]
	_sun = field.get_node(^"Sun")
	_sun_energy = _sun.light_energy
	_air = field.air()
	for what: StringName in [&"ambient_light_energy", &"background_energy_multiplier", &"fog_light_energy", &"adjustment_saturation"] as Array[StringName]:
		_air_was[what] = _air.get(what)


func _ready() -> void:
	# after the clips and the camera of the game, so that what is written here is what is drawn
	process_priority = 50
	_eye.near = 0.05
	_eye.far = Main.FIELD_SIGHT
	_eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_eye)
	# on the hero when he answers, because the sun is behind him
	_lamp.light_color = Color(0.80, 0.88, 1.0)
	_lamp.light_energy = 0.0
	_lamp.spot_range = 9.0
	_lamp.spot_angle = 34.0
	_lamp.light_specular = 1.4
	add_child(_lamp)
	var from: Vector3 = Vector3(-3.4, 2.6, 43.6)
	_lamp.global_transform = Transform3D(Basis.IDENTITY, _castle.to_global(from)).looking_at(_castle.to_global(Vector3(0.0, 0.8, HERO_AT)))
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(4.6, 7.0, 0.6)
	_block.shape = box
	body.add_child(_block)
	add_child(body)
	body.global_transform = _castle.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 3.5, 18.6))
	_bars.position.y = 0.0
	for i: int in CROWS.size():
		var crow: Crow = Crow.new()
		crow.beat = i * 0.73
		add_child(crow)
		crow.global_position = _castle.to_global(CROWS[i])
		crow.rotation.y = _castle.rotation.y + (i % 3 - 1) * 0.7
		_crows.append(crow)


## Whether the hero is where the scene starts.
func is_reached(where: Vector3) -> bool:
	var at: Vector3 = _castle.to_local(where)
	return at.z < HERO_FROM + 1.0 and at.z > -30.0 and absf(at.x) < 40.0


func is_at_door(where: Vector3) -> bool:
	var at: Vector3 = _castle.to_local(where)
	return at.z < 17.6 and at.z > 5.0 and absf(at.x) < 3.0


func _ground(x: float, z: float) -> Vector3:
	var at: Vector3 = _field.to_local(_castle.to_global(Vector3(x, 0.0, z)))
	return _field.ground_point(at.x, at.z)


func play() -> void:
	_player.has_controls = false
	_player.set_physics_process(false)
	_player.velocity = Vector3.ZERO
	_player.set_armed(false)
	_arena.clear_enemies()
	_layer.bars = 1.0
	_layer.black = 1.0
	_place_hero(0.0)
	_player.reset_physics_interpolation()
	_player.visual.play(&"walk_relax", 0, 0.0)
	guard = _call_guard()
	guard.hide()
	guard.process_mode = Node.PROCESS_MODE_DISABLED
	_eye.make_current()
	# each place is drawn once behind the black, so that no cut waits for the card
	for shot: Array in SHOTS:
		_see(shot[0][0] + 0.01)
		for i: int in 2:
			await get_tree().process_frame
	clock = 0.0
	_before = -0.001
	is_running = true


func _call_guard() -> Enemy:
	var place: Vector3 = _ground(GUARD.x, GUARD.z) + Vector3.UP * 0.05
	var enemy: Enemy = _arena.spawn_enemy(_arena.to_local(place), Arena.CHAINER, HEALTH, HARM)
	enemy.visual.rotation.y = ViewMath.facing_yaw(_castle.global_basis.z)
	_show_bar(enemy, is_done)
	return enemy


func _show_bar(enemy: Enemy, shown: bool) -> void:
	for bar: Node in enemy.find_children("*", "EnemyBar", false, false):
		(bar as EnemyBar).visible = shown


func _process(delta: float) -> void:
	if not is_running or is_done:
		return
	_before = clock
	clock += minf(delta, 0.1)
	for noise: Array in NOISES:
		if _passed(noise[0]):
			_sound(noise[1], noise[2], noise[3])
	_run_world()
	_shaken = move_toward(_shaken, 0.0, delta * 0.9)
	_follow_head(delta)
	_see(clock)
	_lamp.light_energy = 2.6 * smoothstep(DRAW - 0.4, DRAW, clock) * (1.0 - smoothstep(HOME + 0.8, END - 0.3, clock))
	_layer.black = maxf(1.0 - clock / 0.9, 0.0) if not _is_leaving else _layer.black
	_layer.title_shown = smoothstep(TITLE, TITLE + 0.7, clock) * (1.0 - smoothstep(TITLE_END - 0.7, TITLE_END, clock))
	_layer.title_age = maxf(clock - TITLE, 0.0)
	_layer.bars = 1.0 - smoothstep(END - 1.0, END, clock)
	_hold(delta)
	if clock >= END and not _is_leaving:
		finish()


func _physics_process(delta: float) -> void:
	if is_running and not is_done and clock < WALK_END + 0.1:
		_place_hero(clock)
	if is_running and not is_done and clock < PULLS:
		# by the ticks and not by the clock of the screen, so that the steps are even
		if clock >= COMES:
			_walked += PACE * delta
		guard.global_position = _ground(0.0, DEEP + _walked)


func _passed(moment: float) -> bool:
	return _before < moment and clock >= moment


## He slows down at the top.
func _place_hero(now: float) -> void:
	var t: float = minf(now, WALK_END) / WALK_END
	var share: float = t if t < 0.8 else 0.8 + (t - 0.8) - (t - 0.8) * (t - 0.8) / 0.4
	_player.global_position = _ground(0.0, lerpf(HERO_FROM, HERO_AT, share / 0.9))
	_player.visual.rotation.y = ViewMath.facing_yaw(-_castle.global_basis.z)


func _run_world() -> void:
	if _passed(WALK_END - 0.25):
		_player.visual.play(&"relax", 0, 0.35)
	if _passed(CROWS_FLY):
		for crow: Crow in _crows:
			crow.fly()
	_shade(smoothstep(DARKEN, DARKEN + 3.6, clock))
	_bars.position.y = BARS_HIGH * (1.0 - pow(1.0 - clampf((clock - BARS_UP) / 1.7, 0.0, 1.0), 2.0))
	if clock > BARS_FALL - 0.32:
		_bars.position.y = BARS_HIGH * (1.0 - pow(clampf((clock - BARS_FALL + 0.32) / 0.32, 0.0, 1.0), 2.0))
	if clock > BARS_UP and clock < BARS_UP + 1.7:
		_shaken = maxf(_shaken, 0.05)
	_turn_doors(smoothstep(DOORS, DOORS + 2.0, clock))
	if _passed(COMES):
		guard.show()
		guard.process_mode = Node.PROCESS_MODE_INHERIT
		guard.reset_physics_interpolation()
		guard.set_physics_process(false)
		(guard as Chainer).stand_ready()
		_carry_chains(Vector3.ZERO)
	if _passed(PULLS):
		var from: Vector3 = guard.global_position
		guard.global_position = _ground(GUARD.x, GUARD.z) + Vector3.UP * 0.05
		# his clip begins behind the place where it ends
		_carry_chains(guard.global_position - from - _castle.global_basis.z * BEHIND)
		guard.reset_physics_interpolation()
		guard.set_physics_process(true)
		(guard as Chainer).arrive()
	if clock > PULLS + Chainer.ARRIVE_TICKS / 60.0 - 0.05 and guard.is_physics_processing():
		# he waits for the hero to be ready
		guard.set_physics_process(false)
		guard.visual.play(&"idle_0", 0, 0.3)
	if _passed(BARS_FALL):
		_shaken = 0.30
		_arena.effects.dust(_castle.to_global(Vector3(0.0, 0.1, 18.8)), _castle.global_basis.z, 14)
	if clock > PULLS + 6.2 and clock < PULLS + 7.4:
		_shaken = maxf(_shaken, 0.14)
	if _passed(DRAW):
		_player.set_physics_process(true)
		_player.reset_physics_interpolation()
		_player.draw_weapon()
	if _passed(HOME):
		_find_home()


func _carry_chains(by: Vector3) -> void:
	for chain: EnemyChain in guard.find_children("*", "EnemyChain", false, false):
		chain.carry(by)


## 0 is the clear day, 1 the sky that closed.
func _shade(amount: float) -> void:
	_sun.light_energy = _sun_energy * lerpf(1.0, 0.36, amount)
	for fire: OmniLight3D in _fires:
		fire.light_energy = lerpf(1.6, 4.2, amount)
	_air.background_energy_multiplier = _air_was[&"background_energy_multiplier"] * lerpf(1.0, 0.38, amount)
	_air.ambient_light_energy = _air_was[&"ambient_light_energy"] * lerpf(1.0, 0.95, amount)
	_air.fog_light_energy = _air_was[&"fog_light_energy"] * lerpf(1.0, 0.5, amount)
	_air.adjustment_saturation = _air_was[&"adjustment_saturation"] * lerpf(1.0, 0.62, amount)


func _turn_doors(share: float) -> void:
	_leaves[0].rotation.y = share * deg_to_rad(104.0)
	_leaves[1].rotation.y = -share * deg_to_rad(104.0)


## Where the camera of the game will be when the person takes the hero.
func _find_home() -> void:
	_rig.look_to(-_castle.global_basis.z, Main.FIELD_PITCH)
	var lens: Camera3D = _rig.get_node(^"Camera3D")
	_home = lens.global_transform
	_home_fov = lens.fov


func _follow_head(delta: float) -> void:
	if clock < WALK_END or clock > HOME + 1.0:
		return
	var bones: Skeleton3D = _player.visual.find_children("*", "Skeleton3D", true, false)[0]
	var head: Vector3 = bones.to_global(bones.get_bone_global_pose(bones.find_bone("head")).origin)
	var goal: float = clampf(HEAD - (head.y - _player.global_position.y), 0.0, 0.8)
	_drop = goal if clock < DRAW - 0.4 else lerpf(_drop, goal, 1.0 - exp(-delta * 3.0))


func _see(now: float) -> void:
	var from: Transform3D
	var fov: float
	var shot: Array = SHOTS[0]
	for one: Array in SHOTS:
		if now >= one[0][0]:
			shot = one
	var i: int = 0
	while i < shot.size() - 2 and now > shot[i + 1][0]:
		i += 1
	var a: Array = shot[i]
	var b: Array = shot[i + 1]
	var share: float = clampf((now - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	# one curve through all the moments of a shot, without a stop at each
	var before: Array = shot[maxi(i - 1, 0)]
	var after: Array = shot[mini(i + 2, shot.size() - 1)]
	var spot: Vector3 = (a[1] as Vector3).cubic_interpolate_in_time(b[1], before[1], after[1], share, b[0] - a[0], minf(before[0] - a[0], -0.001), maxf(after[0] - a[0], b[0] - a[0] + 0.001)) if shot.size() > 2 else (a[1] as Vector3).lerp(b[1], share)
	var aim: Vector3 = (a[2] as Vector3).lerp(b[2], share)
	if shot == SHOTS[-1]:
		aim.y -= _drop
	from = Transform3D(Basis.IDENTITY, _castle.to_global(spot)).looking_at(_castle.to_global(aim))
	fov = lerpf(a[3], b[3], share)
	if now >= HOME:
		# from his face around his side to his back, over the heads
		var t: float = clampf((now - HOME) / (END - HOME - 0.1), 0.0, 1.0)
		t = t * t * t * (t * (t * 6.0 - 15.0) + 10.0)
		var hero: Vector3 = _player.global_position + Vector3.UP * 1.3
		var start: Vector3 = _castle.to_global(SHOTS[-1][-1][1]) - hero
		var goal: Vector3 = _home.origin - hero
		var turn: float = start.signed_angle_to(goal, Vector3.UP)
		var around: Vector3 = Vector3(start.x, 0.0, start.z).normalized().rotated(Vector3.UP, turn * t) * lerpf(Vector2(start.x, start.z).length(), Vector2(goal.x, goal.z).length(), t)
		spot = hero + around + Vector3.UP * (lerpf(start.y, goal.y, t) + sin(t * PI) * 1.3)
		var first: Vector3 = _castle.to_global(SHOTS[-1][-1][2]) + Vector3.DOWN * _drop
		var last: Vector3 = _home.origin - _home.basis.z * 7.0
		from = Transform3D(Basis.IDENTITY, spot).looking_at(first.lerp(last, t))
		fov = lerpf(fov, _home_fov, t)
	# never in the ground
	var floor_at: Vector3 = _field.to_local(from.origin)
	from.origin.y = maxf(from.origin.y, _field.ground_point(floor_at.x, floor_at.z).y + 0.35)
	_eye.global_transform = from
	_eye.fov = fov
	var shake: float = _shaken * Settings.shake
	_eye.h_offset = randf_range(-shake, shake) * 0.35
	_eye.v_offset = randf_range(-shake, shake) * 0.35


func _sound(file: String, volume: float, where: Vector3) -> void:
	var source: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	source.stream = load("res://assets/audio/%s.wav" % file)
	source.volume_db = volume
	source.unit_size = 22.0
	source.bus = &"SFX"
	add_child(source)
	source.global_position = _castle.to_global(where)
	source.play()
	source.finished.connect(source.queue_free)


func _unhandled_input(event: InputEvent) -> void:
	if is_running and not is_done and event.is_pressed() and (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton):
		_hint_time = 3.0


func _hold(delta: float) -> void:
	_hint_time -= delta
	_layer.hint_shown = clampf(_hint_time * 3.0, 0.0, 1.0)
	if _is_leaving:
		return
	_layer.hold = clampf(_layer.hold + (delta / SKIP_SECONDS if Input.is_action_pressed(StoryBars.SKIP) else -delta * 3.0), 0.0, 1.0)
	if _layer.hold >= 1.0:
		skip()


func skip() -> void:
	if is_done or _is_leaving or not is_running:
		return
	_is_leaving = true
	var fade: Tween = create_tween()
	fade.tween_property(_layer, ^"black", 1.0, 0.3)
	await fade.finished
	finish()
	create_tween().tween_property(_layer, ^"black", 0.0, 0.5)


## The world as the person gets it. It does not matter from which moment it comes.
func finish() -> void:
	if is_done:
		return
	is_done = true
	is_running = false
	_layer.bars = 0.0
	_layer.title_shown = 0.0
	_layer.hold = 0.0
	_layer.hint_shown = 0.0
	if not _is_leaving:
		_layer.black = 0.0
	_place_hero(WALK_END)
	_player.reset_physics_interpolation()
	_player.set_physics_process(true)
	if not _player.is_armed:
		_player.set_armed(true)
	for crow: Crow in _crows:
		crow.leave()
	_lamp.light_energy = 0.0
	_shade(1.0)
	_turn_doors(1.0)
	_bars.position.y = 0.0
	if _is_leaving:
		# the one that is already there does not walk in again
		guard.queue_free()
		guard.remove_from_group(&"enemies")
		guard = _call_guard()
	guard.set_physics_process(true)
	_show_bar(guard, true)
	_rig.look_to(-_castle.global_basis.z, Main.FIELD_PITCH)
	(_rig.get_node(^"Camera3D") as Camera3D).make_current()
	_player.has_controls = true
	began.emit()


## A match that goes on from here: the scene was already seen.
func resume() -> void:
	guard = _call_guard()
	_is_leaving = true
	finish()


## The hero fell: the guard waits at the gate again, and nobody has to see the scene twice.
func again() -> void:
	guard = _call_guard()
	_player.respawn(_ground(0.0, HERO_AT))
	_rig.look_to(-_castle.global_basis.z, Main.FIELD_PITCH)


func is_beaten() -> bool:
	return is_done and (not is_instance_valid(guard) or not guard.is_alive())


## The bars go up for the hero, and the day comes back.
func open_gate() -> void:
	_sound("sfx/gate_open", 2.0, Vector3(0, 3, 18))
	var lift: Tween = create_tween().set_parallel()
	lift.tween_property(_bars, ^"position:y", BARS_HIGH, 2.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	lift.tween_method(_shade, 1.0, 0.0, 5.0)
	_block.set_deferred(&"disabled", true)
	opened.emit()
