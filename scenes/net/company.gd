class_name Company
extends Node3D
## The other people of the match. It draws each one and tells them where this hero is and what he does.

## Farther than this somebody is in another place: he is not seen, and what he does is not shown.
const SIGHT: float = 90.0

var player: Player
var effects: Effects
## Where the enemies of the match appear.
var arena: Arena
var step_sound: StringName = &"footstep_stone"

var _heroes: Dictionary[int, GuestHero] = {}
var _time: float = 0.0
var _ticks: int = 0
var _dodges: int = 0
var _was_dodging: bool = false


func _ready() -> void:
	Net.guest_came.connect(_welcome)
	Net.guest_changed.connect(func(number: int) -> void: _heroes[number].dress_as(_sheet_of(number)))
	Net.guest_left.connect(_say_goodbye)
	Net.guest_moved.connect(func(number: int, moment: PackedFloat32Array) -> void: _heroes[number].hear(moment))
	Net.guest_acted.connect(_on_guest_acted)
	Session.stats_changed.connect(_show_myself)
	player.acted.connect(_tell_blow)
	player.drank.connect(func() -> void: Net.tell_deed(PackedFloat32Array([_time, Net.POTION, 0.0, -1.0])))
	for number: int in Net.guests:
		_welcome(number)
	_show_myself()
	if arena != null:
		var horde: Horde = Horde.new()
		horde.company = self
		horde.arena = arena
		add_child(horde)
		var rescue: Rescue = Rescue.new()
		rescue.company = self
		rescue.arena = arena
		add_child(rescue)


func hero_of(number: int) -> GuestHero:
	return _heroes.get(number)


func heroes() -> Array[GuestHero]:
	return _heroes.values()


func _show_myself() -> void:
	Net.show_sheet(Session.sheet())


func _sheet_of(number: int) -> HeroSheet:
	return HeroSheet.from_data(Net.guests[number].sheet)


func _welcome(number: int) -> void:
	var guest: GuestHero = GuestHero.make(Net.guests[number].nick, _sheet_of(number), effects)
	_heroes[number] = guest
	# Unseen until the first news of where he is.
	guest.position = Vector3(0.0, -200.0, 0.0)
	add_child(guest)
	guest.visual.stepped.connect(func(is_running: bool) -> void: if guest.visible: effects.play_at(step_sound, guest.global_position, 1.0 if is_running else 0.92))


func _say_goodbye(number: int) -> void:
	var guest: GuestHero = _heroes[number]
	_heroes.erase(number)
	effects.shadow_puff(guest.global_position, 9)
	guest.queue_free()


func _tell_blow(attack: AttackData, way: Vector3, reach: float) -> void:
	var code: int = GuestHero.code_of(player.hero, attack)
	if code >= 0:
		Net.tell_deed(PackedFloat32Array([_time, code, ViewMath.facing_yaw(way), reach]))


func _on_guest_acted(number: int, deed: PackedFloat32Array) -> void:
	if _is_near(_heroes[number]):
		_heroes[number].hear_deed(deed)


func _is_near(guest: GuestHero) -> bool:
	return guest.global_position.distance_to(player.global_position) < SIGHT


func _physics_process(delta: float) -> void:
	_time += delta
	for guest: GuestHero in _heroes.values():
		guest.visible = _is_near(guest)
	var is_dodging: bool = player.state == Player.State.DODGE
	if is_dodging and not _was_dodging:
		_dodges += 1
	_was_dodging = is_dodging
	_ticks += 1
	if _ticks % (Engine.physics_ticks_per_second / Net.RATE) == 0:
		Net.tell(moment())


## See Net.MOMENT.
func moment() -> PackedFloat32Array:
	var push: float = 0.0
	if player.has_controls and player.state == Player.State.MOVE:
		push = minf(player.input.way().length(), Player.WALK_FACTOR if player.input.holds(&"walk") else 1.0)
	var at: Vector3 = player.global_position
	return PackedFloat32Array([_time, at.x, at.y, at.z, player.visual.rotation.y, push, 1.0 if player.is_armed else 0.0, _dodges, float(player.health.health) / player.health.max_health])
