class_name CircusTrip
extends Node3D
## The kingdom of the king of the circus, from the gate to his ring. The portal of the Sky Lobby leads here once the Bispo de Cera fell.
## In the street some of the dolls get up when the hero turns his back. A fall costs only the last stretch: who was beaten stays beaten.
## The way back is behind the hero at the gate, and in the ring once the king fell.

signal king_fell
## Another place, behind the curtain: the change is called when everything is black.
signal darkens(change: Callable)

## He left the tent of a rematch, which has no street.
signal gave_up

enum Part { TOWN, TENT, FIGHT, FALLEN }

const KING: PackedScene = preload("res://scenes/enemies/bosses/jester_king.tscn")
const DOLL: PackedScene = preload("res://scenes/enemies/circus_doll/circus_doll.tscn")
const DROPS: DropTable = preload("res://data/loot/boss.tres")
const AWAY: Vector3 = Vector3(0.0, 0.0, -2600.0)
const TENT_AWAY: Vector3 = Vector3(0.0, 0.0, -1200.0)
const VIEW: float = -7.0
## Beside the Bispo de Cera, who comes before him.
const HEALTH: float = 0.75
const HARM: float = 0.85
const FALL_SECONDS: float = 2.6
const TOWN_GATE: Vector3 = Vector3(3.6, 0.0, 22.5)
const RING_GATE: Vector3 = Vector3(0.0, 0.0, 9.5)
const FIGHTER: Vector3 = Vector3(0.0, 0.05, 8.0)
const KING_PLACE: Vector3 = Vector3(0.0, 0.05, -1.5)
const DOOR_REACH: float = 2.3
const COINS: int = 14
const GOLD: int = 30
## Everybody that sits in the street counts as standing for the arena once he is up.
const MOST: int = 24

var part: Part = Part.TOWN
## What is written at the gate.
var back: StringName = &"WORLD_GATE"
## Only the king, without the street.
var is_rematch: bool = false
var land: CircusKingdom
var tent: CircusTent
var king: JesterKing
var is_at_gate: bool = false
var gate: Passage = Passage.new()

var _player: Player
var _arena: Arena
var _hud: Hud
var _rig: CameraRig
var _music: Music
var _world: WorldEnvironment
var _suns: Array[DirectionalLight3D] = []
## Each one: the doll, its place and its turn.
var _dolls: Array[Array] = []
var _fall_left: float = 0.0
var _is_passing: bool = false


## The hero has to be in hero_place already.
func begin(player: Player, arena: Arena, hud: Hud, rig: CameraRig, music: Music, world: WorldEnvironment) -> void:
	_player = player
	_arena = arena
	_hud = hud
	_rig = rig
	_music = music
	_world = world
	position = AWAY
	arena.most = MOST
	for i: int in 2:
		var sun: DirectionalLight3D = DirectionalLight3D.new()
		sun.shadow_enabled = i == 0
		add_child(sun)
		_suns.append(sun)
	CircusKingdom.light(_suns[0], _suns[1])
	land = CircusKingdom.new()
	land.world = _clear(CircusKingdom.air())
	land.suns = _suns
	land.hero = player
	land.raise = _raise_doll
	add_child(land)
	_keep_ground(land)
	land.seat_sleepers()
	add_child(gate)
	_put_gate(TOWN_GATE)
	arena.effects.surface_at = func(_where: Vector3) -> StringName: return &"dirt"
	player.visual.stepped.connect(_on_stepped)
	player.was_hit.connect(_on_hero_hit)
	_show_place(land)
	if is_rematch:
		_go_in()


func _exit_tree() -> void:
	if _player == null:
		return
	if is_instance_valid(_arena):
		_arena.most = Arena.MAX_ACTIVE
	if _player.visual.stepped.is_connected(_on_stepped):
		_player.visual.stepped.disconnect(_on_stepped)
	if _player.was_hit.is_connected(_on_hero_hit):
		_player.was_hit.disconnect(_on_hero_hit)
	if is_at_gate:
		_hud.show_near(&"", false)


## The circus stands still while the images are made behind the curtain, and the floor has to hold the hero all the same.
func _keep_ground(place: Node3D) -> void:
	for body: Node in place.find_children("*", "StaticBody3D", true, false):
		(body as StaticBody3D).disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE


static func hero_place() -> Vector3:
	return AWAY + CircusKingdom.START


## The place that is seen now, for the picture and for the rehearsal.
func here() -> CircusPlace:
	return tent if is_inside() else land


func is_inside() -> bool:
	return tent != null and tent.visible


static func _clear(air: Environment) -> Environment:
	air.volumetric_fog_enabled = Settings.graphics_quality > 0
	return air


func _show_place(place: CircusPlace) -> void:
	for other: CircusPlace in [land, tent] as Array[CircusPlace]:
		if other != null:
			other.visible = other == place
			other.process_mode = Node.PROCESS_MODE_INHERIT if other == place else Node.PROCESS_MODE_DISABLED
	for sun: DirectionalLight3D in _suns:
		sun.visible = place == land
	if _world != null:
		_world.environment = place.world


func _put_gate(where: Vector3) -> void:
	gate.position = where
	gate.rotation.y = atan2(-where.x, -where.z)


func _put_hero(where: Vector3, ahead: Vector3) -> void:
	_player.respawn(where)
	_player.set_armed(true)
	_player.visual.rotation.y = ViewMath.facing_yaw(ahead)
	_rig.look_to(ahead, VIEW)


# --- the street ---------------------------------------------------------------

func _raise_doll(where: Vector3, turn: float) -> void:
	var doll: CircusDoll = _arena.spawn_wild(_arena.to_local(where), DOLL, WorldLevel.now(), MobRank.COMMON) as CircusDoll
	if doll == null:
		return
	_dolls.append([doll, where, turn])
	_sit(doll, where, turn)


func _sit(doll: CircusDoll, where: Vector3, turn: float) -> void:
	doll.global_position = where
	doll.visual.rotation.y = ViewMath.facing_yaw(Vector3(sin(turn), 0.0, cos(turn)))
	doll.reset_physics_interpolation()
	doll.sit_down()


## Who is still standing goes back to its box, whole again.
func _seat_the_rest() -> void:
	for one: Array in _dolls:
		if is_instance_valid(one[0]) and (one[0] as CircusDoll).is_alive():
			var doll: CircusDoll = one[0]
			doll.health.setup(doll.health.max_health)
			_sit(doll, one[1], one[2])


func _sleep_dolls(on: bool) -> void:
	for one: Array in _dolls:
		if is_instance_valid(one[0]):
			(one[0] as Node3D).visible = not on
			(one[0] as Node).process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


# --- the tent -----------------------------------------------------------------

func _go_in() -> void:
	_is_passing = false
	_seat_the_rest()
	_sleep_dolls(true)
	if tent == null:
		tent = CircusTent.new()
		tent.position = TENT_AWAY
		tent.world = _clear(CircusTent.air())
		tent.hero = _player
		add_child(tent)
		_keep_ground(tent)
		tent.called.connect(_call_king)
	part = Part.TENT
	_show_place(tent)
	_put_hero(tent.to_global(CircusTent.START), Vector3.FORWARD)


func _go_out() -> void:
	_is_passing = false
	_sleep_dolls(false)
	part = Part.TOWN
	_show_place(land)
	_put_hero(land.to_global(CircusKingdom.OUTSIDE), Vector3.BACK)


## He comes to the ring, whoever is in it already.
func _call_king() -> void:
	var hero: Vector3 = tent.to_local(_player.global_position)
	var spot: Vector3 = KING_PLACE
	if Vector2(hero.x - spot.x, hero.z - spot.z).length() < 6.0:
		var out: Vector3 = Vector3(hero.x, 0.0, hero.z)
		spot = Vector3(hero.x, 0.05, hero.z) + (-out.normalized() if out.length() > 0.5 else Vector3.FORWARD) * 7.0
	# only the Danger makes him stronger, not the stretch of the hunt
	var wave: int = _arena.wave
	var danger: int = Arena.wave_danger(wave)
	king = KING.instantiate()
	king.greets = true
	king.setup(_player, _arena.director, _arena.effects, WorldLevel.health() * HEALTH * Formulas.danger_health(danger),
			WorldLevel.harm() * HARM * Formulas.danger_damage(danger))
	_arena.take_in(king, tent.to_global(spot))
	king.visual.rotation.y = ViewMath.facing_yaw(king._toward())
	JesterPuff.at(_arena.effects, king.global_position + Vector3.UP * 1.2, 60, 5.0)
	_hud.show_boss(king, &"BOSS_JESTER")
	tent.begin_fight(king)
	part = Part.FIGHT


func _win() -> void:
	part = Part.FALLEN
	var where: Vector3 = tent.to_global(Vector3(0.0, 0.05, 2.0))
	for i: int in COINS:
		_arena.drop(Pickup.Kind.GOLD, where + Vector3(1.8, 0.0, 0.0).rotated(Vector3.UP, TAU * i / COINS), WorldLevel.gold(GOLD))
	if _arena.pays_items:
		for item: ItemInstance in Session.roll_drops(DROPS):
			_arena.drop(Pickup.Kind.ITEM, where, 0, item)
	# at the side of the ring where he is not
	var side: float = -1.0 if tent.to_local(_player.global_position).z > 0.0 else 1.0
	_put_gate(TENT_AWAY + RING_GATE * side)
	gate.rotation.y = PI if side > 0.0 else 0.0
	_music.win()
	king_fell.emit()


# --- each moment ----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _player == null:
		return
	if _player.is_dead():
		_fall_left = FALL_SECONDS if _fall_left <= 0.0 else _fall_left - delta
		if _fall_left <= 0.0:
			_stand_up()
		return
	if part == Part.FIGHT and (not is_instance_valid(king) or not king.is_alive()):
		_win()
	gate.visible = part == Part.TOWN or part == Part.FALLEN
	gate.process_mode = Node.PROCESS_MODE_INHERIT if gate.visible else Node.PROCESS_MODE_DISABLED
	var away: Vector3 = _player.global_position - gate.global_position
	var is_near: bool = gate.visible and Vector2(away.x, away.z).length() < Passage.REACH
	if is_near != is_at_gate:
		is_at_gate = is_near
		_hud.show_near(back if is_at_gate else &"", true)
	if _is_passing:
		return
	if part == Part.TOWN and land.to_local(_player.global_position).distance_to(CircusKingdom.DOOR) < DOOR_REACH:
		_is_passing = true
		darkens.emit(_go_in)
	elif part == Part.TENT and tent.to_local(_player.global_position).z > CircusTent.DOOR:
		_is_passing = true
		if is_rematch:
			gave_up.emit()
		else:
			darkens.emit(_go_out)


func _stand_up() -> void:
	_arena.collect_all()
	_hud.set_calm(false, false)
	_music.hush()
	match part:
		Part.TOWN:
			_put_hero(land.rise_at(), Vector3.FORWARD)
			_seat_the_rest()
		Part.FIGHT:
			for one: Node in get_tree().get_nodes_in_group(&"enemies"):
				one.remove_from_group(&"enemies")
				one.queue_free()
			king.queue_free()
			king = null
			_put_hero(tent.to_global(FIGHTER), Vector3.FORWARD)
			_call_king()
		_:
			_put_hero(tent.to_global(CircusTent.START if part == Part.TENT else FIGHTER), Vector3.FORWARD)


func _on_hero_hit(_heavy: bool) -> void:
	if is_inside():
		tent.cheer()


func _on_stepped(is_running: bool) -> void:
	_arena.effects.play_at(&"footstep_dirt", _player.global_position, 1.0 if is_running else 0.92)
