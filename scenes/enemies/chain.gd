class_name EnemyChain
extends Node3D
## The chain of the Capataz das Correntes. A rope of points hangs from the fist and drags on the ground;
## in the blows the points go where the damage is, so what is drawn is what hurts.

const POINTS: int = 22
const LINKS: int = 80
const LINK_STEP: float = 0.105
const LIFT: float = 0.05
const COLOR: Color = Color(0.32, 0.34, 0.38)

@export_enum("r", "l") var side: String = "r"
@export var rest_length: float = 2.7

var _now: PackedVector3Array = []
var _before: PackedVector3Array = []
var _length: float = 0.0
var _fist: Node3D
var _elbow: Node3D
var _links: MultiMesh = MultiMesh.new()

@onready var _enemy: Enemy = get_parent()


func _ready() -> void:
	top_level = true
	set_physics_process(false)
	if not _enemy.is_node_ready():
		await _enemy.ready
	_fist = _enemy.visual.attach("hand_" + side, Node3D.new())
	_elbow = _enemy.visual.attach("fore_" + side, Node3D.new())
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.026
	ring.outer_radius = 0.058
	ring.rings = 10
	ring.ring_segments = 6
	var iron: StandardMaterial3D = StandardMaterial3D.new()
	iron.albedo_color = COLOR
	iron.metallic = 0.7
	iron.roughness = 0.45
	iron.rim_enabled = true
	iron.rim = 0.6
	ring.material = iron
	_links.transform_format = MultiMesh.TRANSFORM_3D
	_links.mesh = ring
	_links.instance_count = LINKS
	var drawn: MultiMeshInstance3D = MultiMeshInstance3D.new()
	drawn.multimesh = _links
	# the field is more than two kilometres away from the kingdom
	drawn.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
	add_child(drawn)
	global_transform = Transform3D.IDENTITY
	_length = rest_length
	for i: int in POINTS:
		_now.append(_enemy.global_position)
	_before = _now.duplicate()
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if HitStop.is_active():
		return
	var hand: Vector3 = _hand()
	var target: Vector3 = Vector3.ZERO
	var grip: float = 0.0
	var length: float = rest_length
	var owner_act: Chainer.Act = (_enemy as Chainer).act() if _enemy is Chainer else Chainer.Act.NONE
	if side == "l":
		pass
	elif owner_act == Chainer.Act.GUARD or owner_act == Chainer.Act.PARRY:
		# Tight between the two fists.
		target = _enemy.visual.bone_point(&"hand_l")
		grip = 1.0
		length = maxf(hand.distance_to(target) * 1.03, 0.4)
	elif _enemy.state == Enemy.State.ATTACK:
		var attack: AttackData = _enemy._attack
		var tick: int = _enemy._state_ticks - attack.startup_ticks
		match attack.animation:
			&"lash", &"lash_back":
				if tick > -3 and tick <= attack.active_ticks + 3:
					var share: float = clampf(float(tick) / attack.active_ticks, 0.0, 1.0)
					var angle: float = deg_to_rad(lerpf(-0.5, 0.5, share) * attack.arc_deg) * (1.0 if attack.animation == &"lash" else -1.0)
					target = _ahead(attack.radius, angle, 0.75)
					grip = 0.75
					length = attack.radius
			&"slam":
				if tick > -5 and tick <= attack.active_ticks + 14:
					# From behind the head to the floor ahead, and it stays there for a moment.
					var fall: float = clampf(float(tick + 4) / 5.0, 0.0, 1.0)
					var angle: float = lerpf(2.2, 0.0, fall * fall)
					target = _ahead(attack.radius * cos(angle), 0.0, LIFT + sin(angle) * attack.radius * 0.8)
					grip = 0.85
					length = attack.radius
			&"hook":
				if tick > -2 and tick <= attack.active_ticks + 22:
					var out: float = clampf(float(tick) / 4.0, 0.0, 1.0) - clampf(float(tick - 10) / 16.0, 0.0, 1.0) * 0.8
					target = _ahead(maxf(attack.reach * out, 1.0), 0.0, 1.05)
					grip = 0.9
					length = maxf(attack.reach * out, 1.4)
			&"whirl":
				if tick > -14 and tick <= attack.active_ticks + 3:
					target = _enemy.global_position + (_enemy as Chainer).whirl_way(tick) * attack.radius + Vector3.UP * 1.0
					grip = 0.8
					length = attack.radius
	_length = lerpf(_length, length, 0.55 if grip > 0.0 else 0.12)
	_move(hand, target, grip, delta)


## The arm moves at the pace of the screen: the first links follow the fist, the others follow the rules.
func _process(_delta: float) -> void:
	if _fist == null or _now.size() < POINTS:
		return
	var late: Vector3 = _hand() - _now[0]
	var drawn: PackedVector3Array = _now.duplicate()
	for i: int in POINTS:
		drawn[i] += late * maxf(1.0 - i / 8.0, 0.0)
	_draw_links(drawn)


func _hand() -> Vector3:
	var wrist: Vector3 = _fist.global_position
	return wrist + (wrist - _elbow.global_position).normalized() * 0.08


## A place in front of the enemy, angle to its left.
func _ahead(distance: float, angle: float, height: float) -> Vector3:
	return _enemy.global_position + _enemy.get_facing().rotated(Vector3.UP, angle) * distance + Vector3.UP * height


func _move(hand: Vector3, target: Vector3, grip: float, delta: float) -> void:
	var step: float = _length / (POINTS - 1)
	var floor_height: float = _enemy.global_position.y + LIFT
	for i: int in range(1, POINTS):
		var point: Vector3 = _now[i]
		var speed: Vector3 = (point - _before[i]) * (0.94 if point.y > floor_height + 0.02 else 0.72)
		_before[i] = point
		point += speed.limit_length(0.6) + Vector3.DOWN * 14.0 * delta * delta
		if grip > 0.0:
			var share: float = float(i) / (POINTS - 1)
			var bend: Vector3 = Vector3.UP * sin(share * PI) * 0.12
			point = point.lerp(hand.lerp(target, share) + bend, grip)
		_now[i] = point
	for pass_number: int in 12:
		_now[0] = hand
		for i: int in range(1, POINTS):
			var gap: Vector3 = _now[i] - _now[i - 1]
			var fix: Vector3 = gap * (1.0 - step / maxf(gap.length(), 0.001))
			if i == 1:
				_now[i] -= fix
			else:
				_now[i - 1] += fix * 0.5
				_now[i] -= fix * 0.5
			_now[i].y = maxf(_now[i].y, floor_height)
	_now[0] = hand


## The enemy was put in another place: the chain goes along as it lies.
func carry(by: Vector3) -> void:
	for i: int in _now.size():
		_now[i] += by
		_before[i] += by


## Rings at the same distance along the rope, each one a quarter of a turn from the last.
func _draw_links(points: PackedVector3Array) -> void:
	var shown: int = 0
	var left: float = 0.0
	for i: int in range(1, POINTS):
		var gap: Vector3 = points[i] - points[i - 1]
		var size: float = gap.length()
		if size < 0.0001:
			continue
		var along: Vector3 = gap / size
		var across: Vector3 = along.cross(Vector3.UP if absf(along.y) < 0.95 else Vector3.RIGHT).normalized()
		while left < size and shown < LINKS:
			var up: Vector3 = across.rotated(along, PI * 0.5 * (shown % 2) + 0.4)
			_links.set_instance_transform(shown, Transform3D(Basis(along * 1.35, up, along.cross(up)), points[i - 1] + along * left))
			shown += 1
			left += LINK_STEP
		left -= size
	_links.visible_instance_count = shown
	visible = _enemy.state != Enemy.State.SPAWN
