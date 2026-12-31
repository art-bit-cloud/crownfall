class_name HallWalk
extends Node3D
## What happens in the halls of the castle: three small packs of weak ones, and the door to the throne, which opens after the last. A fall costs only the way
## from the last pack that he beat. Beside the door there is a fire, where he may rise in level before the first king.

signal passed

## Where each pack rises, how near he comes before it does, who it is, and where he stands up again once it is beaten.
const PACKS: Array[Array] = [
	[Vector3(0.0, 0.05, -11.0), 9.0, [Arena.THIEF, Arena.THIEF], CastleHall.BORN],
	[Vector3(0.5, 0.05, -28.0), 9.5, [Arena.ZOMBIE, Arena.THIEF, Arena.ZOMBIE], Vector3(0.0, 0.1, -13.0)],
	[Vector3(31.0, 0.05, -32.0), 11.0, [Arena.THIEF, Arena.ZOMBIE, Arena.THIEF], Vector3(12.0, 0.1, -32.0)],
]
const ROOM: float = 1.9
## Beside the same ones in the hunts: they are only in the way.
const HEALTH: float = 0.55
const HARM: float = 0.55
const FALL_SECONDS: float = 2.6
const DOOR_HIGH: float = 4.6
## The fire, against the wall and out of the way, and how near he has to be.
const FIRE: Vector3 = Vector3(37.4, 0.0, -29.9)
const FIRE_REACH: float = 3.6
const DOOR_SECONDS: float = 2.4

var is_open: bool = false
var beaten: int = 0
## He is beside the fire, and nobody is fighting him.
var is_at_fire: bool = false

var _hall: CastleHall
var _player: Player
var _arena: Arena
var _hud: Hud
var _rig: CameraRig
var _door: Node3D = Node3D.new()
var _door_shape: CollisionShape3D = CollisionShape3D.new()
var _pack: Array = []
var _is_up: bool = false
var _fall_left: float = 0.0
var _is_over: bool = false


func begin(hall: CastleHall, player: Player, arena: Arena, hud: Hud, rig: CameraRig) -> void:
	_hall = hall
	_player = player
	_arena = arena
	_hud = hud
	_rig = rig
	global_transform = hall.global_transform
	_door.position = CastleHall.DOOR
	_door.rotation_degrees.y = -90.0
	add_child(_door)
	for side: float in [-1.0, 1.0]:
		var leaf: MeshInstance3D = MeshInstance3D.new()
		leaf.mesh = load("res://assets/map/meshes/gate_door.res")
		leaf.position.x = side * 1.1
		_door.add_child(leaf)
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1 | CameraRig.CAMERA_LAYER
	body.collision_mask = 0
	body.position = CastleHall.DOOR + Vector3.UP * 3.0
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.8, 6.0, 4.4)
	_door_shape.shape = box
	body.add_child(_door_shape)
	add_child(body)
	var fire: Bonfire = Bonfire.new()
	add_child(fire)
	fire.stand(to_global(FIRE))


func _physics_process(delta: float) -> void:
	if _player == null or _is_over:
		return
	if _player.is_dead():
		_fall_left = FALL_SECONDS if _fall_left <= 0.0 else _fall_left - delta
		if _fall_left <= 0.0:
			_stand_up()
		return
	var at: Vector3 = _hall.to_local(_player.global_position)
	var is_near: bool = not _is_up and at.distance_to(FIRE) < FIRE_REACH
	if is_near != is_at_fire:
		is_at_fire = is_near
		_hud.show_near(&"WORLD_REST" if is_near else &"", true)
	if beaten < PACKS.size():
		if not _is_up:
			if at.distance_to(PACKS[beaten][0]) < PACKS[beaten][1]:
				_raise()
		elif not _arena.is_rising(_pack) and _pack.all(func(enemy: Variant) -> bool: return not is_instance_valid(enemy) or not (enemy as Enemy).is_alive()):
			_is_up = false
			beaten += 1
			_arena.effects.play(&"wave_clear")
			if beaten == PACKS.size():
				_open()
	elif at.x > CastleHall.END:
		_is_over = true
		is_at_fire = false
		_hud.show_near(&"", false)
		_hud.show_lesson(&"", [] as Array[Array], &"", false)
		passed.emit()


## Whole again, and the match is kept.
func rest() -> void:
	_player.rest()
	_arena.effects.play(&"potion")
	Session.save_now()


func _raise() -> void:
	_is_up = true
	_pack.clear()
	var scenes: Array = PACKS[beaten][2]
	var places: PackedVector3Array = []
	for i: int in scenes.size():
		var where: Vector3 = PACKS[beaten][0] + Vector3(ROOM, 0.0, 0.0).rotated(Vector3.UP, TAU * i / scenes.size())
		places.append(_arena.to_local(_hall.to_global(where)))
	_arena.raise_pack(_pack, scenes, places, HEALTH, HARM)


func _open() -> void:
	is_open = true
	_door_shape.set_deferred(&"disabled", true)
	_arena.effects.play_at(&"gate_open", _hall.to_global(CastleHall.DOOR))
	var lift: Tween = create_tween()
	lift.tween_property(_door, ^"position:y", DOOR_HIGH, DOOR_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	lift.tween_callback(_door.hide)
	_hud.show_lesson(&"", [["", &"LESSON_HALL", false]] as Array[Array], &"", true)


func _stand_up() -> void:
	_arena.clear_enemies()
	_arena.collect_all()
	_is_up = false
	var last: int = mini(beaten, PACKS.size() - 1)
	var way: Vector3 = Vector3.FORWARD if last < 2 else Vector3.RIGHT
	_player.respawn(_hall.to_global(PACKS[last][3]))
	_player.visual.rotation.y = ViewMath.facing_yaw(way)
	_rig.look_to_open(way, Main.SQUARE_PITCH)
