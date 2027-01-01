class_name GuestHero
extends Player
## The hero of somebody else. It is drawn a moment behind what arrives, so that the way is smooth. It decides nothing here.
## His blows and abilities happen again here only as a picture: they hurt nobody, because who counts them is his own computer.
## What an ability gives to the allies around is worth here too, and that is how it reaches the hero of this computer.

const SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const FONT: Font = preload("res://assets/fonts/gelasio.ttf")
## Seconds behind the newest news: a late one or a lost one does not stop him.
const BEHIND: float = 0.12
## Farther than this he did not walk: he is there at once.
const JUMP: float = 4.0
## A blow that arrives later than this is not shown any more.
const TOO_LATE: float = 0.6
const NICK_COLOR: Color = Color(0.93, 0.84, 0.66)

var sheet: HeroSheet
var nick: String

var _moments: Array[PackedFloat32Array] = []
var _clock: float = 0.0
## What he did and was not shown yet. See Net.DEED.
var _deeds: Array[PackedFloat32Array] = []
## Metres from him to who the blow is for, or -1.
var _reach_of_aim: float = -1.0
var _dodges: int = -1
var _name: Label3D


static func make(p_nick: String, p_sheet: HeroSheet, p_effects: Effects) -> GuestHero:
	var body: Node = SCENE.instantiate()
	body.set_script(load("res://scenes/net/guest_hero.gd"))
	var guest: GuestHero = body as GuestHero
	guest.name = "Guest"
	guest.nick = p_nick
	guest.sheet = p_sheet
	guest.hero = Session.CLASSES[0]
	guest.effects = p_effects
	guest.is_armed = false
	guest.has_controls = false
	# Nobody pushes him: his place comes from the other computer.
	guest.collision_layer = 0
	guest.collision_mask = 0
	return guest


func _ready() -> void:
	super()
	hurtbox.collision_layer = 0
	_ring.hide()
	_marker.hide()
	_name = Label3D.new()
	_name.text = nick
	_name.font = FONT
	_name.font_size = 40
	_name.pixel_size = 0.0055
	_name.outline_size = 12
	_name.modulate = NICK_COLOR
	_name.outline_modulate = Color(0.02, 0.02, 0.03, 0.85)
	_name.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name.position.y = 2.45
	add_child(_name)


func dress_as(p_sheet: HeroSheet) -> void:
	sheet = p_sheet
	_on_stats_changed()


## News of him. See Net.MOMENT.
func hear(moment: PackedFloat32Array) -> void:
	if not _moments.is_empty() and moment[0] <= _moments.back()[0]:
		return
	if _moments.is_empty():
		_clock = moment[0] - BEHIND
		_dodges = int(moment[7])
		global_position = Vector3(moment[1], moment[2], moment[3])
		visual.rotation.y = moment[4]
		_last_yaw = moment[4]
		reset_physics_interpolation()
		if (moment[6] > 0.5) != is_armed:
			set_armed(moment[6] > 0.5)
	_moments.append(moment)


## He did something. See Net.DEED.
func hear_deed(deed: PackedFloat32Array) -> void:
	if not _moments.is_empty():
		_deeds.append(deed)


## The number that says which blow it is, or -1.
static func code_of(p_hero: HeroClass, attack: AttackData) -> int:
	var skill: int = p_hero.skill_index(attack)
	if skill >= 0:
		return Net.SKILL + skill
	for i: int in p_hero.skills().size():
		if p_hero.skills()[i].second == attack:
			return Net.SECOND + i
	return p_hero.combo.find(attack)


## Null when his class has no such blow.
static func attack_of(p_hero: HeroClass, code: int) -> AttackData:
	var kind: int = code / Net.SKILL
	var index: int = code % Net.SKILL
	if kind == 0:
		return p_hero.combo[index] if index < p_hero.combo.size() else null
	if index >= p_hero.skills().size():
		return null
	return p_hero.skills()[index] if kind == 1 else p_hero.skills()[index].second


## He fell, or he is on his feet again.
func _show_life(share: float) -> void:
	if share <= 0.0:
		_deeds.clear()
		if state != State.DEAD:
			_change_state(State.DEAD)
	elif state == State.DEAD:
		_change_state(State.RISE)
	if not is_zero_approx(share):
		health.health = maxi(roundi(share * health.max_health), 1)


## His own computer stands him up, and the news tell it.
func rise_again(_part: float) -> void:
	pass


func _do_deeds() -> void:
	while not _deeds.is_empty() and _deeds[0][0] <= _clock:
		var deed: PackedFloat32Array = _deeds.pop_front()
		if _clock - deed[0] > TOO_LATE:
			continue
		if int(deed[1]) == Net.POTION:
			_show_drink()
			continue
		var attack: AttackData = attack_of(hero, int(deed[1]))
		if attack != null:
			_reach_of_aim = deed[3]
			_start_attack(attack, Vector3.FORWARD.rotated(Vector3.UP, deed[2]))


func _physics_process(delta: float) -> void:
	if _moments.is_empty():
		return
	_state_ticks += 1
	_count_down()
	var push: float = _follow(delta)
	_do_deeds()
	match state:
		State.MOVE:
			_play_steps(_steps_of(Vector3.FORWARD * push))
		State.ATTACK:
			_attack_tick(get_facing() * push, delta)
		State.DODGE:
			if hero.melts:
				_melt_tick()
			elif hero.haunts:
				_haunt_tick()
			elif _state_ticks == (DART_TO if hero.darts else DODGE_LAND):
				effects.dust(global_position + _direction * 0.3, _direction, 8)
			if _state_ticks > DODGE_TICKS:
				_change_state(State.MOVE)
		State.RISE:
			if _state_ticks >= RISE_TICKS:
				_change_state(State.MOVE)
	collision_mask = 0
	_lean(delta)


## Goes to where he was at the moment that is shown now. Returns the push of the feet.
func _follow(delta: float) -> float:
	# The two clocks do not run exactly alike: this one hurries or waits a little.
	var late: float = _moments.back()[0] - BEHIND - _clock
	_clock = _moments.back()[0] - BEHIND if absf(late) > 0.6 else _clock + delta + late * 0.05
	while _moments.size() > 2 and _moments[1][0] <= _clock:
		_moments.pop_front()
	var a: PackedFloat32Array = _moments[0]
	var b: PackedFloat32Array = _moments[mini(1, _moments.size() - 1)]
	var share: float = clampf((_clock - a[0]) / maxf(b[0] - a[0], 0.001), 0.0, 1.0)
	var from: Vector3 = Vector3(a[1], a[2], a[3])
	var to: Vector3 = Vector3(b[1], b[2], b[3])
	var before: Vector3 = global_position
	var is_jump: bool = from.distance_to(to) > JUMP
	global_position = to if is_jump else from.lerp(to, share)
	var yaw: float = lerp_angle(a[4], b[4], share)
	_twist = angle_difference(visual.rotation.y, yaw) / delta
	visual.rotation.y = yaw
	if is_jump or before.distance_to(global_position) > JUMP:
		reset_physics_interpolation()
		velocity = Vector3.ZERO
	else:
		velocity = (global_position - before) / delta
	var now: PackedFloat32Array = b if share >= 0.5 else a
	_show_life(now[8])
	if state == State.DEAD:
		return 0.0
	if int(now[7]) != _dodges:
		_dodges = int(now[7])
		_direction = -Basis(Vector3.UP, now[4]).z
		_change_state(State.DODGE)
	elif (now[6] > 0.5) != is_armed and state == State.MOVE and _stance_ticks == 0:
		_toggle_stance()
	# No news for a while: he stops, instead of running on the spot.
	return 0.0 if late < -0.5 or _clock > b[0] + 0.3 else clampf(now[5], 0.0, 1.0)


## The class, the life and the clothes come from his sheet, never from the match of this computer.
func _on_stats_changed() -> void:
	health.set_max(sheet.max_health)
	become(sheet.hero)


func _dress() -> void:
	effects.invite([sheet.hero.id])
	show_sheet(sheet)


func _feel(_impact: Impact) -> void:
	pass


func _weapon() -> ItemData:
	return sheet.weapon.data


func _sound(sound: StringName) -> void:
	effects.play_at(sound, global_position + Vector3.UP)


func _find_target(_way: Vector3, _reach_most: float = 0.0, _in_sky: bool = true) -> Enemy:
	return null


## Where his computer said that the blow goes.
func _choose_spot() -> void:
	_spot = global_position + _direction * _attack.ahead
	if _attack.at_target:
		_spot += _direction * (minf(_reach_of_aim, _attack.aim_range + 1.0) if _reach_of_aim >= 0.0 else minf(_attack.aim_range, 4.0))


func _strike() -> void:
	pass


func _land(_target_box: Hurtbox, _blow: AttackData, _push: Vector3, _share: float, _order: int) -> void:
	pass


## His place comes with the news: here he only goes out of sight and comes back.
func _vanish_tick() -> void:
	if _state_ticks == _attack.vanish_from:
		_is_gone = true
		visual.visible = false
		_leave_shadow()
	elif _is_gone and _state_ticks >= _attack.vanish_until:
		_show_again()
		_leave_shadow()


func appear_at(_where: Vector3, way: Vector3) -> void:
	turn_at_once(way)


func _on_health_changed(_now: int, _maximum: int) -> void:
	pass


func _on_leveled_up(_level: int) -> void:
	pass


func _update_ring(_way: Vector3) -> void:
	pass
