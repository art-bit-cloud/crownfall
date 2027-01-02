class_name Church
extends Node3D
## The church of the valley. It is always there; what changes is what the story did to it: quiet, on fire while it is invaded, and saved,
## with its lamps lit and the faithful back at the door.

enum State { QUIET, INVADED, SAVED }

const BODY: PackedScene = preload("res://assets/models/bosses/place/cathedral.glb")
const PILGRIM: PackedScene = preload("res://assets/models/bosses/place/pilgrim.glb")
## Deep in the valley, far from where he comes in: tools/story_places.gd found the room.
const AT: Vector2 = Vector2(47.0, 830.0)
## Where its door looks, in the plane of the world.
const YAW: float = PI * 0.5
const SIZE: float = 15.0
## The yard in front of the door: there they fight.
const YARD: float = 11.5
## Where the torches fell, before the door. Place of the church.
const FIRES: Array[Vector3] = [Vector3(-4.6, 0.0, 6.9), Vector3(4.6, 0.0, 6.9), Vector3(0.0, 0.0, 8.2)]
const FAITHFUL: Array[Vector3] = [Vector3(-2.6, 0.0, 8.6), Vector3(2.5, 0.0, 9.0), Vector3(-1.0, 0.0, 10.2), Vector3(4.4, 0.0, 10.4)]

var state: State = State.QUIET

var _world: OpenWorld
var _lamps: Array[OmniLight3D] = []
var _people: Array[Node3D] = []


func stand(world: OpenWorld) -> void:
	_world = world
	global_position = world.ground_point(AT.x, AT.y)
	rotation.y = YAW
	var house: Node3D = BODY.instantiate()
	add_child(house)
	house.scale = Vector3.ONE * SIZE
	house.position.y = -0.03 * SIZE
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1 | CameraRig.CAMERA_LAYER
	body.collision_mask = 0
	add_child(body)
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.62, 1.0, 0.72) * SIZE
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	shape.position.y = box.size.y * 0.5
	body.add_child(shape)
	for x: float in [-3.0, 3.0]:
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.62, 0.30)
		lamp.omni_range = 9.0
		lamp.light_energy = 0.0
		lamp.position = Vector3(x, 2.4, 7.0)
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 80.0
		add_child(lamp)
		_lamps.append(lamp)
	for i: int in FAITHFUL.size():
		var one: Node3D = PILGRIM.instantiate()
		add_child(one)
		one.scale = Vector3.ONE * (1.5 + 0.08 * (i % 3))
		one.global_position = ground(FAITHFUL[i])
		# they pray to the door
		one.rotation.y = PI + 0.25 * (i - 1.5)
		var flame: WickFlame = WickFlame.new(0.16)
		flame.position = Wicks.PILGRIM[0]
		one.add_child(flame)
		one.hide()
		_people.append(one)
	show_state(state)


## On the floor of the world, from a place of the church.
func ground(spot: Vector3) -> Vector3:
	var there: Vector3 = _world.to_local(to_global(spot))
	return _world.ground_point(there.x, there.z)


## The middle of the yard.
func yard() -> Vector3:
	return ground(Vector3(0.0, 0.0, YARD))


func show_state(now: State) -> void:
	state = now
	for lamp: OmniLight3D in _lamps:
		lamp.light_energy = [0.5, 0.0, 2.6][now]
	for one: Node3D in _people:
		one.visible = now == State.SAVED


## What the story did until now.
static func state_now() -> State:
	var quest: QuestLine = Session.quest
	var turn: int = QuestLine.index_of(&"church")
	if quest.step > turn or quest.step == turn and quest.is_done():
		return State.SAVED
	return State.INVADED if quest.step == turn else State.QUIET
