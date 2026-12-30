extends Node
## A whole fight against one of the bosses of the sketches, seen from the side, with a hero that plays by himself. The order of
## the blows is fixed, so that all of them are seen.
## Usage: godot --path . --fixed-fps 60 --resolution 1280x720 --write-movie out.avi -s res://tools/play.gd -- boss_duel <boss> [classes to skip] [stills=folder] [low]

const FIRST: Dictionary[StringName, Array] = {&"bishop": ["slam", "toll", "grab", "sweep", "pray"], &"duelist": ["slash", "cast", "lunge", "guard"]}
const SECOND: Dictionary[StringName, Array] = {&"bishop": ["hands", "wave", "low_grab", "crown"], &"duelist": []}
## The hero is late for these, to show what they do.
const LETS: Array[String] = ["grab", "low_grab", "slash"]

var _lab: BossLab
var _hero: Player
var _which: StringName
var _tick: int = 0
var _among: int = 0
var _stills: String = ""
var _fights: bool = true
var _eye: Camera3D = Camera3D.new()
var _middle: Vector3 = Vector3(0.0, 1.2, 2.0)
var _angle: float = 1.0
var _away: float = 9.0
## The camera near the floor, that shows the horizon.
var _low: bool = OS.get_cmdline_user_args().has("low")


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var words: PackedStringArray = OS.get_cmdline_user_args()
	_which = StringName(words[1])
	seed(3)
	for word: String in words:
		if word.begins_with("stills="):
			_stills = word.trim_prefix("stills=")
			DirAccess.make_dir_recursive_absolute(_stills)
	_lab = (load("res://scenes/lab/boss_lab.tscn") as PackedScene).instantiate()
	_lab.which = _which
	get_tree().root.add_child(_lab)
	_hero = _lab.player
	for i: int in (int(words[2]) if words.size() > 2 else 0):
		_lab.change_class()
	_lab.boss.rests = 1000000
	_lab.boss.is_awake = true
	(_lab.get("_hint") as Label).hide()
	_eye.fov = 48.0
	get_tree().root.add_child(_eye)
	_eye.make_current()
	await _go(50)
	for blow: String in FIRST[_which]:
		await _blow(blow)
	_lab.bring_to(0.5)
	await _until_free(500)
	if _which == &"duelist":
		_lab.boss.rests = 0
		await _go(620)
	for blow: String in SECOND[_which]:
		await _blow(blow)
	_fights = false
	await _until_free(200)
	_lab.boss.rests = 1000000
	await _go(50)
	_lab.boss.health.damage(_lab.boss.health.health)
	await _go(330)
	_release()
	get_tree().quit()


func _blow(blow: String) -> void:
	var boss: GrandBoss = _lab.boss
	await _until_free(400)
	boss.rests = 1000000
	await _go(50)
	# A blow from close needs the hero close.
	for i: int in 150:
		if boss._far_from(_hero) < 4.0 or blow in ["grab", "toll", "cast", "lunge", "hands", "wave", "low_grab"]:
			break
		await _go(1)
	await _until_free(200)
	var found: Array = boss.data.attacks.filter(func(one: AttackData) -> bool: return one.resource_path.get_file().get_basename().ends_with("_" + blow))
	boss.strike_with(found[0])
	boss.rests = 1000000
	if blow == "pray":
		await _go(150)
	else:
		await _until_free(400)


func _until_free(most: int) -> void:
	for i: int in most:
		if _lab.boss.state == Enemy.State.CHASE and not _lab.boss._wants_change:
			return
		await _go(1)


func _go(ticks: int) -> void:
	for i: int in ticks:
		_hero.health.setup(_hero.health.max_health)
		_play()
		await get_tree().physics_frame
		_tick += 1
		if _stills != "" and _tick % 30 == 0:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%05d.png" % [_stills, _tick])


## Beside the two of them, always far enough to see both and inside of the walls.
func _process(delta: float) -> void:
	if _lab == null or not _eye.is_inside_tree():
		return
	var one: Vector3 = _hero.get_global_transform_interpolated().origin
	var other: Vector3 = _lab.boss.get_global_transform_interpolated().origin if is_instance_valid(_lab.boss) else one
	var line: Vector3 = one - other
	line.y = 0.0
	var ease: float = 1.0 - exp(-2.2 * delta)
	_middle = _middle.lerp((one + other) * 0.5 + Vector3.UP * 1.15, ease)
	_away = lerpf(_away, clampf(5.6 + line.length() * 0.75, 6.5, 11.0), ease)
	if line.length() > 1.2:
		# The side that looks from the middle of the hall.
		var base: float = atan2(line.x, line.z)
		var best: float = base + 0.85
		var least: float = INF
		for turn: float in [0.95, -0.95, 1.5, -1.5]:
			var spot: Vector3 = _middle + Vector3(sin(base + turn), 0.0, cos(base + turn)) * _away
			var cost: float = maxf(Vector2(spot.x, spot.z).length() - 10.5, 0.0) * 0.8 + absf(angle_difference(_angle, base + turn))
			if cost < least:
				least = cost
				best = base + turn
		_angle = lerp_angle(_angle, best, ease * 0.4)
	var place: Vector3 = _middle + Vector3(sin(_angle), 0.0, cos(_angle)) * _away
	var flat: Vector2 = Vector2(place.x, place.z).limit_length(11.0)
	_eye.global_position = Vector3(flat.x, _middle.y + (0.12 if _low else 0.36) * _away, flat.y)
	_eye.look_at(_middle + (Vector3.UP * 0.12 * _away if _low else Vector3.ZERO))


func _play() -> void:
	_release()
	var boss: GrandBoss = _lab.boss
	if not is_instance_valid(boss):
		return
	if not boss.is_alive() or not _fights:
		# Steps back to see the end.
		var out: Vector3 = _hero.global_position - boss.global_position
		out.y = 0.0
		if out.length() < 3.6:
			var inside: Vector3 = -_hero.global_position * Vector3(1.0, 0.0, 1.0)
			_push((out.normalized() + inside * 0.12))
		return
	if not _hero.has_lock() and _tick % 6 == 0:
		_press(&"lock")
	var duelist: MirrorDuelist = boss as MirrorDuelist
	if duelist != null and not duelist.copies.is_empty() and _among < 270:
		# Looks for the one with an image, and steps aside of the lunges.
		_among += 1
		if _among % 58 == 48:
			_press(&"dodge")
			Input.action_press(&"move_left" if _among % 116 < 58 else &"move_right")
		return
	var target: Enemy = boss
	for one: Node in get_tree().get_nodes_in_group(&"enemies"):
		if one is WaxCandle:
			target = one
	var way: Vector3 = target.global_position - _hero.global_position
	way.y = 0.0
	var far: float = way.length()
	var is_dodging: bool = false
	var keeps: float = 0.0
	if boss.state == Enemy.State.ATTACK:
		var attack: BossAttack = boss._attack
		var left: int = attack.startup_ticks - boss._state_ticks
		var name_of: String = attack.resource_path.get_file().get_basename().split("_", true, 1)[1]
		keeps = {"toll": 5.0, "grab": 5.5, "low_grab": 6.0, "hands": 5.0, "wave": 6.0, "cast": 7.0, "lunge": 6.0}.get(name_of, 0.0)
		if left < -30:
			keeps = 0.0
		if left == 9 and not name_of in LETS and attack.kind in [&"slam", &"sweep", &"lunge", &"crown", &"riposte"]:
			is_dodging = true
			way = -way if attack.kind != &"lunge" else way.cross(Vector3.UP)
		elif boss.kind() in [&"toll", &"cast"] and left < 0 and _tick % 34 == 0:
			is_dodging = true
			way = way.cross(Vector3.UP)
		elif boss.kind() == &"guard" and far < 3.0:
			# Goes around the mirror.
			way = way.cross(Vector3.UP) + way * 0.35
			far = 9.0
	if _hero.is_stuck() and _tick % 50 == 0:
		is_dodging = true
	if keeps > 0.0 and not is_dodging:
		# Walks back and waits.
		way = -way if far < keeps else Vector3.ZERO
		far = 9.0 if far < keeps else 3.5
	if is_dodging:
		_press(&"dodge")
	elif far < 3.4 and target == boss or far < 2.4:
		Input.action_press(&"attack")
	if way != Vector3.ZERO and (far > (2.6 if target == boss else 1.8) or is_dodging):
		_push(way)


func _push(way: Vector3) -> void:
	way = way.rotated(Vector3.UP, -_lab.rig.get_view_yaw()).normalized()
	Input.action_press(&"move_right" if way.x > 0.0 else &"move_left", absf(way.x))
	Input.action_press(&"move_back" if way.z > 0.0 else &"move_forward", absf(way.z))


func _press(action: StringName) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _release() -> void:
	for action: StringName in [&"attack", &"dodge", &"move_left", &"move_right", &"move_forward", &"move_back"]:
		Input.action_release(action)
