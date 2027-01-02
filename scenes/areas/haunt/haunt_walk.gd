class_name HauntWalk
extends Node3D
## What happens in the haunted wood: four packs of the dolls that only move when nobody looks. Each one sits all around its clearing, so the
## hero never sees a whole pack. This is no place to farm: who falls here does not come back, not even in another day.
## A fall costs only the pack that he did not beat. The fog behind him leads back to the valley.

signal quiet(pack: int)

## Nobody is weaker than this here, and everybody is one level above the hero.
const LEVEL: int = 16
const ABOVE: int = 1
const DOLL: PackedScene = preload("res://scenes/enemies/circus_doll/circus_doll.tscn")
const MOST: int = 28
## Kept in Campaign.seen, one for each pack.
const KEY: String = "haunt_%d"
## When the first one of a pack gets up, the others hear it from this far.
const CALL: float = 30.0
## Farther than this from its clearing, the pack sits down again, and it is not even there for who is much farther.
const LEAVES: float = 48.0
const SIGHT: float = 75.0
const FALL_SECONDS: float = 2.6
const VIEW: float = -9.0

var is_at_gate: bool = false
## By pack: its dolls, its places and its turns. Empty for who was beaten before.
var packs: Array[Array] = []
var gate: FogGate = FogGate.new()

var _wood: HauntedWood
var _player: Player
var _arena: Arena
var _hud: Hud
var _rig: CameraRig
var _before: Vector2 = HauntPlan.START
var _fall_left: float = 0.0
var _awake: Array[bool] = []


static func is_quiet(pack: int) -> bool:
	return Session.campaign.has_seen(StringName(KEY % pack))


static func quiet_packs() -> int:
	return range(HauntPlan.PACKS.size()).filter(is_quiet).size()


## The wood has to be in its place already.
func begin(wood: HauntedWood, player: Player, arena: Arena, hud: Hud, rig: CameraRig) -> void:
	_wood = wood
	_player = player
	_arena = arena
	_hud = hud
	_rig = rig
	global_transform = wood.global_transform
	arena.most = MOST
	arena.effects.surface_at = wood.surface_at
	player.visual.stepped.connect(_on_stepped)
	gate.position = to_local(wood.ground_point(HauntPlan.GATE.x, HauntPlan.GATE.y))
	add_child(gate)
	gate.open(true)
	for pack: int in HauntPlan.PACKS.size():
		packs.append([])
		_awake.append(false)
		wood.things.calm(pack, is_quiet(pack))
		for one: int in HauntPlan.PACKS[pack].size():
			var spot: Vector2 = HauntPlan.seat(pack, one)
			var place: Vector3 = wood.ground_point(spot.x, spot.y)
			var turn: float = HauntPlan.seat_turn(pack, one)
			# two of the audience have their place on a bench
			if pack != 1 or one > 1:
				wood.things.give_box(wood.to_local(place), turn)
			if not is_quiet(pack):
				_seat_new(pack, place, turn)
	_watch_packs()


func _exit_tree() -> void:
	if _player == null:
		return
	# the next place may have said its own number already
	if is_instance_valid(_arena) and _arena.most == MOST:
		_arena.most = Arena.MAX_ACTIVE
	if _player.visual.stepped.is_connected(_on_stepped):
		_player.visual.stepped.disconnect(_on_stepped)
	if is_at_gate:
		_hud.show_near(&"", false)


func _seat_new(pack: int, place: Vector3, turn: float) -> void:
	var doll: CircusDoll = _arena.spawn_wild(_arena.to_local(place), DOLL, mini(maxi(WorldLevel.now(), LEVEL) + ABOVE, Formulas.MAX_LEVEL), MobRank.COMMON) as CircusDoll
	if doll != null:
		packs[pack].append([doll, place, turn])
		_sit(packs[pack].back())


func _sit(one: Array) -> void:
	var doll: CircusDoll = one[0]
	doll.global_position = one[1]
	doll.visual.rotation.y = ViewMath.facing_yaw(Vector3(sin(one[2]), 0.0, cos(one[2])))
	doll.reset_physics_interpolation()
	doll.wakes_at = CircusDoll.WAKES_AT
	doll.sit_down()


static func _stands(one: Array) -> bool:
	return is_instance_valid(one[0]) and (one[0] as CircusDoll).is_alive()


## Who is still standing goes back to its box, whole again.
func _seat_again(pack: int) -> void:
	_awake[pack] = false
	for one: Array in packs[pack]:
		if _stands(one):
			(one[0] as CircusDoll).health.setup((one[0] as CircusDoll).health.max_health)
			_sit(one)
	if pack == packs.size() - 1 and not is_quiet(pack):
		_wood.things.hush(false)


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	if _player.is_dead():
		_fall_left = FALL_SECONDS if _fall_left <= 0.0 else _fall_left - delta
		if _fall_left <= 0.0:
			_stand_up()
		return
	_keep_in()
	var is_near: bool = _before.distance_to(HauntPlan.GATE) < FogGate.REACH
	if is_near != is_at_gate:
		is_at_gate = is_near
		_hud.show_near(&"HAUNT_BACK" if is_near else &"", true)
	_watch_packs()


## The banks hold him; this is for who finds a way up, or through the ground.
func _keep_in() -> void:
	var here: Vector3 = _wood.to_local(_player.global_position)
	var at: Vector2 = Vector2(here.x, here.z)
	if HauntPlan.outside(at) > 9.0 or at.y < HauntPlan.GATE.y - 2.0:
		at = _before
		_player.global_position = _wood.to_global(Vector3(at.x, maxf(here.y, _wood.height(at.x, at.y)), at.y))
	elif here.y < _wood.height(at.x, at.y) - 3.0:
		_player.global_position = _wood.ground_point(at.x, at.y) + Vector3.UP * 0.3
	_before = at


func _watch_packs() -> void:
	for pack: int in packs.size():
		if packs[pack].is_empty() or is_quiet(pack):
			continue
		var away: float = _before.distance_to(HauntPlan.glade(pack))
		if not packs[pack].any(_stands):
			_beat(pack)
			continue
		if _awake[pack] and away > LEAVES:
			_seat_again(pack)
		for one: Array in packs[pack]:
			if not _stands(one):
				continue
			var doll: CircusDoll = one[0]
			doll.visible = away < SIGHT
			doll.process_mode = Node.PROCESS_MODE_INHERIT if away < SIGHT else Node.PROCESS_MODE_DISABLED
			if not _awake[pack] and not doll.is_asleep:
				_rouse(pack)


## One got up, and now the others only wait for his back.
func _rouse(pack: int) -> void:
	_awake[pack] = true
	_wood.things.laugh(_wood.ground_point(HauntPlan.glade(pack).x, HauntPlan.glade(pack).y) + Vector3.UP * 2.0)
	if pack == packs.size() - 1:
		_wood.things.hush(true)
	for one: Array in packs[pack]:
		if _stands(one):
			(one[0] as CircusDoll).wakes_at = CALL


func _beat(pack: int) -> void:
	Session.campaign.see(StringName(KEY % pack))
	Session.save_now()
	packs[pack] = []
	_wood.things.calm(pack, true)
	_arena.effects.play(&"wave_clear")
	var many: int = HauntPlan.PACKS.size()
	_hud.say_text(tr(&"HAUNT_ALL_QUIET") if quiet_packs() == many else tr(&"HAUNT_QUIET") % [quiet_packs(), many], 4.0)
	quiet.emit(pack)


## Where he stands up again: in the last clearing that he left behind him in peace.
static func rise_at() -> Vector2:
	var at: Vector2 = HauntPlan.START
	for pack: int in HauntPlan.PACKS.size():
		if not is_quiet(pack):
			break
		at = HauntPlan.glade(pack) + Vector2(0.0, 5.0)
	return at


func _stand_up() -> void:
	_arena.collect_all()
	for pack: int in packs.size():
		_seat_again(pack)
	var at: Vector2 = rise_at()
	_before = at
	_player.respawn(_wood.ground_point(at.x, at.y) + Vector3.UP * 0.05)
	_player.set_armed(true)
	look(ahead_of(at))


## Along the path, from one of its places.
static func ahead_of(at: Vector2) -> Vector3:
	var best: int = 0
	for i: int in HauntPlan.TRAIL.size() - 1:
		if HauntPlan.TRAIL[i].distance_to(at) < HauntPlan.TRAIL[best].distance_to(at):
			best = i
	var way: Vector2 = (HauntPlan.TRAIL[best + 1] - at).normalized()
	return Vector3(way.x, 0.0, way.y)


func look(ahead: Vector3) -> void:
	_player.visual.rotation.y = ViewMath.facing_yaw(ahead)
	_rig.look_to_open(ahead, VIEW)


func _on_stepped(is_running: bool) -> void:
	_arena.effects.play_at(StringName("footstep_%s" % _wood.surface_at(_player.global_position)), _player.global_position, 1.0 if is_running else 0.92)
