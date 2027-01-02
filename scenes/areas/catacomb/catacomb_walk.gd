class_name CatacombWalk
extends Node3D
## What happens in the catacombs of wax: the dead rise, the bell rings, and the keeper wakes who still prays. Each room opens the next one.
## A fall costs only the room where he is. At the end, a chest and the way back to the Sky Lobby.

signal beaten

const GOLD: int = 20
const COINS: int = 9
const CHEST_REACH: float = 2.6
const FALL_SECONDS: float = 2.6
const DOOR_HIGH: float = 4.6
const VIEW: float = -13.0

var room: int = -1
var site: QuestSite
var is_at_gate: bool = false
var is_won: bool = false
var has_opened: bool = false

var _place: Catacomb
var _player: Player
var _arena: Arena
var _hud: Hud
var _rig: CameraRig
var _doors: Array[Node3D] = []
var _entry: Passage = Passage.new(QuestSite.AMBER)
var _exit: Passage
var _chest: Node3D
var _fall_left: float = 0.0


## The first room: wax on the floor, and who was buried under it, twice.
class DeadRoom extends QuestSite:
	const WAVES: Array[Array] = [[Arena.ZOMBIE, Arena.ZOMBIE, Arena.THIEF], [Arena.ZOMBIE, Arena.EMBER, Arena.THIEF, Arena.ZOMBIE]]
	var _came: int = 0

	func wake_at() -> float:
		return 9.5

	func _wake() -> void:
		_came = 0
		_hud.say_place(&"CATACOMB_DEAD")

	func _go_on() -> void:
		if _ticks % 200 == 0:
			pool(_player.global_position + _player.velocity * 0.2, 1.8, 150)
		if _ticks < 30 or not all_down():
			return
		if _came < WAVES.size():
			foes.clear()
			call_foes(WAVES[_came])
			_came += 1
		else:
			_finish()


## The second one: the bell of the wood, closed between walls.
class BellRoom extends QuestBellSite:
	func wake_at() -> float:
		return 9.5


## The last one: at three moments of his life the keeper calls who prays along the walls.
class KeeperRoom extends QuestSite:
	const HEALTH: float = 2.6
	const CALLS: Array[float] = [0.75, 0.5, 0.25]
	const HELP: Array[Array] = [[Arena.ZOMBIE, Arena.ZOMBIE], [Arena.EMBER, Arena.ZOMBIE], [Arena.ZOMBIE, Arena.ZOMBIE, Arena.EMBER]]
	var keeper: Enemy
	var _called: int = 0

	func wake_at() -> float:
		return 10.5

	func _wake() -> void:
		_called = 0
		chime(&"bell", global_position + Vector3.UP * 3.0, 0.65, 4.0)
		call_foes([Arena.GUARDIAN], HEALTH)
		keeper = foes[0] if not foes.is_empty() else null
		if keeper != null:
			HunterSite.wax(keeper.visual, keeper.data.height)
			_hud.show_boss(keeper, &"KEEPER_NAME")

	func _go_on() -> void:
		if is_instance_valid(keeper) and keeper.is_alive():
			if _called < CALLS.size() and keeper.health.health <= keeper.health.max_health * CALLS[_called]:
				chime(&"bell", keeper.global_position + Vector3.UP * 2.0, 1.1, 2.0)
				call_foes(HELP[_called])
				_called += 1
			if _ticks % 230 == 0:
				hand(_player.global_position + _player.velocity * 0.25, HAND_DAMAGE, HAND_WAIT)
		elif _ticks > 30:
			for foe: Variant in foes:
				if is_instance_valid(foe) and (foe as Enemy).is_alive():
					(foe as Enemy).perish()
			_finish()


func begin(place: Catacomb, player: Player, arena: Arena, hud: Hud, rig: CameraRig) -> void:
	_place = place
	_player = player
	_arena = arena
	_hud = hud
	_rig = rig
	global_transform = place.global_transform
	_entry.position = Catacomb.ENTRY
	_entry.rotation.y = PI
	add_child(_entry)
	for at: Vector3 in Catacomb.DOORS:
		_doors.append(_make_door(at))
	_chest = (load("res://scenes/props/gothic_chest.tscn") as PackedScene).instantiate()
	add_child(_chest)
	_chest.position = Catacomb.CHEST
	_chest.rotation.y = -0.5
	_open_room()


func _exit_tree() -> void:
	if is_at_gate and is_instance_valid(_hud):
		_hud.show_near(&"", false)


func _make_door(at: Vector3) -> Node3D:
	var door: Node3D = Node3D.new()
	door.position = at
	add_child(door)
	for side: float in [-1.0, 1.0]:
		var leaf: MeshInstance3D = MeshInstance3D.new()
		leaf.mesh = load("res://assets/map/meshes/gate_door.res")
		leaf.position.x = side * 1.1
		door.add_child(leaf)
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1 | CameraRig.CAMERA_LAYER
	body.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(4.6, 6.0, 0.8)
	shape.shape = box
	shape.position.y = 3.0
	body.add_child(shape)
	door.add_child(body)
	return door


func _open_room() -> void:
	room += 1
	match room:
		0:
			site = DeadRoom.new()
		1:
			site = BellRoom.new()
			(site as QuestBellSite).pack = [Arena.THIEF, Arena.ZOMBIE, Arena.THIEF, Arena.EMBER]
		_:
			site = KeeperRoom.new()
	add_child(site)
	site.position = Vector3(0.0, 0.0, Catacomb.ROOMS[room].x)
	site.begin(_player, _arena, _hud)
	site.finished.connect(_on_room_done)


func _on_room_done() -> void:
	_arena.effects.play(&"wave_clear")
	if room < _doors.size():
		_lift(_doors[room])
		_open_room()
		return
	is_won = true
	_exit = Passage.new(QuestSite.AMBER)
	_exit.position = Catacomb.EXIT
	add_child(_exit)
	_arena.effects.play_at(&"gate_open", _exit.global_position)
	_hud.say_text(tr(&"CATACOMB_DONE"), 4.5)
	beaten.emit()


func _lift(door: Node3D) -> void:
	(door.get_node(^"Body") as Node).queue_free()
	_arena.effects.play_at(&"gate_open", door.global_position)
	var lift: Tween = door.create_tween()
	lift.tween_property(door, ^"position:y", DOOR_HIGH, 1.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	lift.tween_callback(door.hide)


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	if _player.is_dead():
		_fall_left = FALL_SECONDS if _fall_left <= 0.0 else _fall_left - delta
		if _fall_left <= 0.0:
			_stand_up()
		return
	var at: Vector3 = to_local(_player.global_position)
	if is_won and not has_opened and at.distance_to(Catacomb.CHEST) < CHEST_REACH:
		_open_chest()
	var is_near: bool = is_won and at.distance_to(Catacomb.EXIT) < Passage.REACH or not site.is_awake and at.distance_to(Catacomb.ENTRY) < 3.0
	if is_near != is_at_gate:
		is_at_gate = is_near
		_hud.show_near(&"WORLD_GATE" if is_near else &"", true)


## Something of the level of the hero, and never common.
func _open_chest() -> void:
	has_opened = true
	var where: Vector3 = _chest.global_position + Vector3.UP * 0.1
	_arena.effects.play_at(&"inventory_open", where)
	for i: int in COINS:
		_arena.drop(Pickup.Kind.GOLD, where, WorldLevel.gold(GOLD))
	for item: ItemInstance in Session.roll_drops(SecretSite.prize(Rarity.RARE), WorldLevel.now()):
		_arena.drop(Pickup.Kind.ITEM, where, 0, item)


## Where he stands up again: before the room that he did not beat.
func rise_at() -> Vector3:
	return Catacomb.BORN if room == 0 else Catacomb.DOORS[room - 1] + Vector3(0.0, 0.1, 5.0)


func _stand_up() -> void:
	_arena.clear_enemies()
	_arena.collect_all()
	if not site.is_done:
		site.rest()
	_player.respawn(to_global(rise_at()))
	_player.visual.rotation.y = ViewMath.facing_yaw(Vector3.FORWARD)
	_rig.look_to_open(Vector3.FORWARD, VIEW)
