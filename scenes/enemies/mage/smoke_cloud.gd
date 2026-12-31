class_name SmokeCloud
extends Node3D
## Smoke that stays over a place for some seconds. Whoever fights the mage and is inside it does not see: the enemies lose who they fought,
## and the hero has the cloud in front of his eyes.

const CHECK_TICKS: int = 12
const BLIND_TICKS: int = 50
const FADES: float = 0.9

var radius: float = 2.2
var ticks: int = 150
## Side of the mage in a battle. 0 blinds no enemy.
var side: int = 0

var _age: int = 0


static func leave(effects: Effects, where: Vector3, p_radius: float, p_ticks: int, p_side: int) -> SmokeCloud:
	var cloud: SmokeCloud = SmokeCloud.new()
	cloud.radius = p_radius
	cloud.ticks = p_ticks
	cloud.side = p_side
	cloud.position = where
	effects.add_child(cloud)
	return cloud


## A breath that opens and is gone.
static func puff(effects: Effects, where: Vector3, amount: int, size: float) -> void:
	var puffs: CPUParticles3D = SmokeLook.wisp(amount, 0.75, size, 0.55)
	puffs.preprocess = 0.0
	puffs.one_shot = true
	# all of them at once: the ones still to come are drawn in black
	puffs.explosiveness = 1.0
	puffs.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	puffs.emission_sphere_radius = size * 0.35
	puffs.initial_velocity_max = 1.8
	puffs.spread = 180.0
	puffs.position = where
	effects.add_child(puffs)
	puffs.emitting = true
	puffs.finished.connect(puffs.queue_free)


func _ready() -> void:
	var puffs: CPUParticles3D = SmokeLook.wisp(16, 1.7, radius * 1.15, 0.42)
	puffs.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	puffs.emission_box_extents = Vector3(radius * 0.6, 0.45, radius * 0.6)
	puffs.position.y = 0.9
	puffs.gravity = Vector3.UP * 0.12
	puffs.initial_velocity_max = 0.35
	puffs.explosiveness = 0.0
	add_child(puffs)
	var life: Tween = create_tween()
	life.tween_interval(maxf(ticks / 60.0 - FADES, 0.1))
	life.tween_callback(func() -> void: puffs.emitting = false)
	life.tween_interval(FADES + 0.9)
	life.tween_callback(queue_free)


func _physics_process(_delta: float) -> void:
	_age += 1
	if side == 0 or _age > ticks or _age % CHECK_TICKS != 1:
		return
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var body: Enemy = node as Enemy
		if body == null or body.side == 0 or body.side == side or not body.is_alive():
			continue
		var away: Vector3 = body.global_position - global_position
		away.y = 0.0
		if away.length() < radius:
			body.blind(BLIND_TICKS, global_position)
