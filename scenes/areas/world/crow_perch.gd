class_name CrowPerch
extends Node3D
## A few crows on the bare ground of the road. They peck and look around, and leave when the hero comes near, each a moment after the other.

const SIZE: float = 1.45
const VOICE: AudioStream = preload("res://assets/audio/opening/crows.wav")
const GONE_SECONDS: float = 7.0

var has_fled: bool = false
var _crows: Array[Crow] = []
var _age: float = 0.0


func settle(world: OpenWorld, at: Vector2, count: int) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_position = world.ground_point(at.x, at.y)
	for i: int in count:
		var spot: Vector2 = at + Vector2(randf_range(0.45, 1.7), 0.0).rotated(TAU * i / count + randf_range(-0.5, 0.5))
		var crow: Crow = Crow.new()
		crow.beat = randf() * 40.0
		add_child(crow)
		crow.global_position = world.ground_point(spot.x, spot.y)
		crow.rotation.y = randf() * TAU
		crow.scale = Vector3.ONE * SIZE * randf_range(0.9, 1.1)
		_crows.append(crow)


func flee(from: Vector3) -> void:
	if has_fled:
		return
	has_fled = true
	for crow: Crow in _crows:
		var away: Vector3 = crow.global_position - from
		away.y = 0.0
		crow.fly()
		crow._way = away.normalized().rotated(Vector3.UP, randf_range(-0.6, 0.6))
	var voice: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	voice.stream = VOICE
	voice.bus = &"SFX"
	voice.volume_db = -7.0
	voice.unit_size = 9.0
	voice.max_distance = 60.0
	voice.pitch_scale = randf_range(0.94, 1.1)
	add_child(voice)
	voice.play()


func _process(delta: float) -> void:
	if has_fled:
		_age += delta
		if _age > GONE_SECONDS:
			queue_free()
