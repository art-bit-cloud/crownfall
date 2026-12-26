class_name Lobby
extends Node3D
## The square of the lobby: the crown that fell from the sky, broken around its own fire. Only the scenery for now.

const FIRE_RADIUS: float = 1.7

var _flames: Array[OmniLight3D] = []
var _power: PackedFloat32Array = []
var _time: float = 0.0


func _ready() -> void:
	for node: Node in find_children("*", "OmniLight3D", true, false):
		_flames.append(node as OmniLight3D)
		_power.append((node as OmniLight3D).light_energy)
	var heart: Node3D = $Heart
	# A wide bed of low flames, a tall one in the middle and the sparks that go up through the points of the crown.
	_burn(heart, 46, 1.0, 2.0, 1.6, FIRE_RADIUS)
	_burn(heart, 34, 1.1, 3.2, 3.0, FIRE_RADIUS * 0.45)
	var sparks: CPUParticles3D = Vfx.flames(60, 3.6, 0.09, 2.6)
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = FIRE_RADIUS
	sparks.gravity = Vector3(0.25, 0.7, 0.1)
	heart.add_child(sparks)
	var smoke: CPUParticles3D = Vfx.smoke(14, 5.0, 5.0, Color(0.05, 0.05, 0.06, 0.32))
	smoke.position.y = 4.0
	smoke.gravity = Vector3(0.2, 0.9, 0.0)
	heart.add_child(smoke)
	Sounds.add_loop(heart, &"fire_loop", 1.0, 20.0)
	for fire: Node in get_tree().get_nodes_in_group(&"fires"):
		if is_ancestor_of(fire):
			Sounds.add_loop(fire as Node3D, &"fire_loop", 1.2, 9.0)


func _burn(parent: Node3D, amount: int, seconds: float, size: float, speed: float, radius: float) -> void:
	var fire: CPUParticles3D = Vfx.flames(amount, seconds, size, speed)
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fire.emission_sphere_radius = radius
	fire.spread = 22.0
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 0.8))
	shrink.add_point(Vector2(0.3, 1.0))
	shrink.add_point(Vector2(1.0, 0.1))
	fire.scale_amount_curve = shrink
	parent.add_child(fire)


func _process(delta: float) -> void:
	_time += delta
	for i: int in _flames.size():
		var beat: float = sin(_time * 7.0 + i * 1.7) * 0.06 + sin(_time * 13.0 + i * 3.1) * 0.05 + sin(_time * 23.0 + i) * 0.03
		_flames[i].light_energy = _power[i] * (1.0 + beat)
