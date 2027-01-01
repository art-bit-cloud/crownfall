class_name CrowFlock
extends Node3D
## The crows that leave the castle when a king falls: they burst from the roofs, wheel around the tall tower and part in six ways, one for each king that is left.
## All of them are drawn together. Places are those of the castle. Everything follows from the clock, so that any moment can be shown.

const MESHES: String = "res://assets/map/field/"
const COUNT: int = 168
const WAYS: int = 6
const TOWER: Vector3 = Vector3(-2.4, 0.0, -5.4)
## Larger than life, or nobody would see them from the hills.
const SIZE: float = 2.3
const SIZE_FAR: float = 4.2
const LEAVE_SECONDS: float = 1.9
const PARTS_FROM: float = 3.2
const PARTS_TO: float = 6.2
const SPEED: float = 15.0

## Seconds since the first one left. Below zero none is seen.
var clock: float = -1.0

var _birds: Array[Dictionary] = []
var _body: MultiMesh = _many("crow_body", COUNT)
var _head: MultiMesh = _many("crow_head", COUNT)
var _wings: MultiMesh = _many("crow_wing", COUNT * 2)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var chance: RandomNumberGenerator = RandomNumberGenerator.new()
	chance.seed = 7
	for i: int in COUNT:
		var side: float = chance.randf_range(0.0, TAU)
		_birds.append({
			"from": Vector3(cos(side) * 9.0, 11.6, -4.1 + sin(side) * 4.4) if i % 3 > 0 else Vector3(TOWER.x + cos(side) * 3.4, 24.8, TOWER.z + sin(side) * 3.4),
			"leaves": chance.randf() * LEAVE_SECONDS, "turn": side, "wide": chance.randf_range(7.0, 15.0), "high": chance.randf_range(19.0, 32.0),
			"spin": chance.randf_range(0.85, 1.25), "way": i % WAYS, "off": Vector3(chance.randfn(0.0, 3.4), chance.randfn(0.0, 1.8), chance.randfn(0.0, 5.5)),
			"beat": chance.randf() * TAU, "quick": chance.randf_range(14.0, 18.0)})
	for many: MultiMesh in [_body, _head, _wings] as Array[MultiMesh]:
		var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
		node.multimesh = many
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(Vector3(-300, -50, -300), Vector3(600, 250, 600))
		add_child(node)
	show_at(-1.0)


func show_at(now: float) -> void:
	clock = now
	visible = now >= 0.0
	if not visible:
		return
	for i: int in COUNT:
		var bird: Dictionary = _birds[i]
		var age: float = now - bird["leaves"]
		if age < 0.0:
			var away: Transform3D = Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), bird["from"])
			_body.set_instance_transform(i, away)
			_head.set_instance_transform(i, away)
			_wings.set_instance_transform(i * 2, away)
			_wings.set_instance_transform(i * 2 + 1, away)
			continue
		var at: Vector3 = _place(bird, age)
		var ahead: Vector3 = (_place(bird, age + 0.06) - at).normalized()
		var side: Vector3 = Vector3.UP.cross(ahead).normalized()
		# into the turn, as birds do
		var bank: float = 0.5 * (1.0 - smoothstep(PARTS_FROM, PARTS_TO, age))
		var basis_of: Basis = Basis(side, ahead.cross(side), ahead).rotated(ahead, bank).scaled(Vector3.ONE * lerpf(SIZE, SIZE_FAR, smoothstep(PARTS_FROM, PARTS_TO, age)))
		var body: Transform3D = Transform3D(basis_of, at)
		_body.set_instance_transform(i, body)
		_head.set_instance_transform(i, body * Transform3D(Basis.IDENTITY, Crow.NECK))
		var stroke: float = age * float(bird["quick"]) + float(bird["beat"])
		var up: float = sin(stroke) * 0.85 + 0.2
		for wing: int in 2:
			var hand: float = 1.0 if wing == 0 else -1.0
			var joint: Basis = Basis.from_euler(Vector3(cos(stroke) * 0.3, 0.0, up * hand)) * Basis.from_scale(Vector3(hand, 1.0, 1.0))
			_wings.set_instance_transform(i * 2 + wing, body * Transform3D(joint, Vector3(Crow.SHOULDER.x * hand, Crow.SHOULDER.y, Crow.SHOULDER.z)))


## The way that one of the six goes, on the ground. None of them goes through the lens, which stands to the south.
static func way(which: int) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, (which - 2.5) / 2.5 * 1.95)


func _place(bird: Dictionary, age: float) -> Vector3:
	var turn: float = bird["turn"] + age * float(bird["spin"])
	var wheel: Vector3 = TOWER + Vector3(cos(turn) * bird["wide"], bird["high"] + sin(age * 0.9 + turn) * 1.4, sin(turn) * bird["wide"])
	var at: Vector3 = (bird["from"] as Vector3).lerp(wheel, smoothstep(0.0, 1.7, age))
	var share: float = smoothstep(PARTS_FROM, PARTS_TO, age)
	if share > 0.0:
		var ahead: Vector3 = way(bird["way"])
		var off: Vector3 = bird["off"]
		var stream: Vector3 = TOWER + ahead * (8.0 + (age - PARTS_FROM) * SPEED + off.z) + ahead.cross(Vector3.UP) * off.x + Vector3.UP * (27.0 + off.y + (age - PARTS_FROM) * 1.1)
		at = at.lerp(stream, share)
	return at


static func _many(title: String, count: int) -> MultiMesh:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = load(MESHES + title + ".res")
	many.instance_count = count
	return many
