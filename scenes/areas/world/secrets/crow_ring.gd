class_name CrowRing
extends Node3D
## Crows that wheel over a place, seen from far above the trees. They scatter when somebody arrives.

const COUNT: int = 13
const SIZE: float = 4.2
const HEIGHT: Vector2 = Vector2(14.0, 22.0)
const WIDTH: Vector2 = Vector2(5.0, 11.0)
const SEEN: float = 300.0
const SCATTER_SECONDS: float = 5.0
const VOICE: String = "res://assets/audio/opening/crows.wav"
const HEARD: float = 130.0
const QUIET: Vector2 = Vector2(6.0, 14.0)

var player: Player

var _birds: Array[Dictionary] = []
var _body: MultiMesh = CrowFlock._many("crow_body", COUNT)
var _head: MultiMesh = CrowFlock._many("crow_head", COUNT)
var _wings: MultiMesh = CrowFlock._many("crow_wing", COUNT * 2)
var _age: float = randf() * 60.0
var _gone: float = -1.0
var _voice: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
var _wait: float = randf_range(0.5, 4.0)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i: int in COUNT:
		_birds.append({"turn": TAU * i / COUNT + randf() * 0.4, "wide": randf_range(WIDTH.x, WIDTH.y), "high": randf_range(HEIGHT.x, HEIGHT.y),
			"spin": randf_range(0.42, 0.62), "beat": randf() * TAU, "quick": randf_range(8.0, 11.0)})
	# black against the sky, whatever the sun and the haze do
	var black: StandardMaterial3D = StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0.018, 0.018, 0.024)
	black.cull_mode = BaseMaterial3D.CULL_DISABLED
	black.disable_fog = true
	for many: MultiMesh in [_body, _head, _wings] as Array[MultiMesh]:
		var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = black
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(Vector3(-60, 0, -60), Vector3(120, 80, 120))
		add_child(node)
	_voice.stream = load(VOICE)
	_voice.bus = &"SFX"
	_voice.unit_size = 22.0
	_voice.max_distance = HEARD
	_voice.volume_db = -6.0
	add_child(_voice)
	_voice.position.y = HEIGHT.x


func scatter() -> void:
	if _gone < 0.0:
		_gone = 0.0
		_voice.play()


func _process(delta: float) -> void:
	var far: float = global_position.distance_to(player.global_position)
	visible = far < SEEN
	if not visible:
		return
	_age += delta
	if _gone >= 0.0:
		_gone += delta
		if _gone > SCATTER_SECONDS:
			queue_free()
			return
	elif far < HEARD:
		_wait -= delta
		if _wait <= 0.0 and not _voice.playing:
			_wait = randf_range(QUIET.x, QUIET.y)
			_voice.pitch_scale = randf_range(0.9, 1.08)
			_voice.play()
	for i: int in COUNT:
		_show_bird(i)


func _place(bird: Dictionary, age: float, gone: float) -> Vector3:
	var turn: float = bird["turn"] + age * float(bird["spin"])
	var at: Vector3 = Vector3(cos(turn) * bird["wide"], bird["high"] + sin(age * 0.7 + bird["beat"]) * 1.2, sin(turn) * bird["wide"])
	return at + (Vector3(cos(turn), 0.55, sin(turn)) * gone * gone * 2.6 if gone > 0.0 else Vector3.ZERO)


func _show_bird(i: int) -> void:
	var bird: Dictionary = _birds[i]
	var at: Vector3 = _place(bird, _age, _gone)
	var ahead: Vector3 = (_place(bird, _age + 0.06, _gone + 0.06 if _gone >= 0.0 else _gone) - at).normalized()
	var side: Vector3 = Vector3.UP.cross(ahead).normalized()
	var body: Transform3D = Transform3D(Basis(side, ahead.cross(side), ahead).rotated(ahead, 0.42).scaled(Vector3.ONE * SIZE), at)
	_body.set_instance_transform(i, body)
	_head.set_instance_transform(i, body * Transform3D(Basis.IDENTITY, Crow.NECK))
	# they glide for a while between the strokes
	var stroke: float = _age * float(bird["quick"]) * (1.7 if _gone >= 0.0 else 1.0) + float(bird["beat"])
	var glides: float = 0.0 if _gone >= 0.0 else smoothstep(0.1, 0.5, sin(_age * 0.8 + bird["beat"] * 3.0))
	var up: float = lerpf(sin(stroke) * 0.8 + 0.2, 0.18, glides)
	for wing: int in 2:
		var hand: float = 1.0 if wing == 0 else -1.0
		var joint: Basis = Basis.from_euler(Vector3(cos(stroke) * 0.25 * (1.0 - glides), 0.0, up * hand)) * Basis.from_scale(Vector3(hand, 1.0, 1.0))
		_wings.set_instance_transform(i * 2 + wing, body * Transform3D(joint, Vector3(Crow.SHOULDER.x * hand, Crow.SHOULDER.y, Crow.SHOULDER.z)))
