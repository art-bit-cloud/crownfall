class_name PilgrimSite
extends QuestSite
## "Presos na cera": a pilgrim closed in wax. It melts while the hero stays inside the ring of candles and no enemy is on the pilgrim.
## Meanwhile pools are born under the feet of the hero, and three packs come.

const PILGRIM: PackedScene = preload("res://assets/models/bosses/place/pilgrim.glb")
const LITTLE: PackedScene = preload("res://assets/models/bosses/candle.glb")
const RING: float = 6.5
const RINGS: int = 10
## Ticks inside the ring.
const LONG: int = 1500
const TOO_NEAR: float = 2.7
const WAVES: Array[Array] = [[0.0, [Arena.THIEF, Arena.THIEF, Arena.ZOMBIE]], [0.32, [Arena.THIEF, Arena.EMBER, Arena.THIEF]], [0.66, [Arena.MINOTAUR, Arena.THIEF]]]
const POOL_EVERY: int = 210
const SIZE: float = 1.75

var share: float = 0.0
var is_held: bool = false

var _gone: int = 0
var _came: int = 0
var _pilgrim: Node3D
var _crust: ShaderMaterial = ShaderMaterial.new()
var _flames: Array[WickFlame] = []
var _glow: OmniLight3D = OmniLight3D.new()


func _dress() -> void:
	_pilgrim = PILGRIM.instantiate()
	_pilgrim.scale = Vector3.ONE * SIZE
	_pilgrim.rotation.y = PI
	add_child(_pilgrim)
	_crust.shader = preload("res://scenes/areas/world/quest/crust.gdshader")
	for piece: Node in _pilgrim.find_children("*", "MeshInstance3D", true, false):
		(piece as MeshInstance3D).material_overlay = _crust
	_glow.light_color = AMBER
	_glow.light_energy = 1.2
	_glow.omni_range = 7.0
	_glow.position.y = 2.4
	add_child(_glow)
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var form: CylinderShape3D = CylinderShape3D.new()
	form.radius = 0.65
	form.height = 1.8
	shape.shape = form
	shape.position.y = 0.9
	body.add_child(shape)
	add_child(body)


## The ground is asked of the physics, so the ring only comes when the piece of the land is there.
func _wake() -> void:
	if _flames.is_empty():
		for i: int in RINGS:
			var candle: Node3D = LITTLE.instantiate()
			add_child(candle)
			candle.global_position = _floor(Vector3(RING, 0.0, 0.0).rotated(Vector3.UP, TAU * i / RINGS))
			candle.scale = Vector3.ONE * 0.5
			var flame: WickFlame = WickFlame.new(0.9)
			flame.position.y = 1.46
			candle.add_child(flame)
			flame.hide()
			flame.is_lit = false
			_flames.append(flame)
	_came = 0
	_hud.say_place(&"QUEST_WAX_SAY")


func rest() -> void:
	super()
	_gone = 0
	_show(0.0)


func words() -> String:
	if not is_awake:
		return ""
	return tr(&"QUEST_WAX_HELD") if is_held else "%d%%" % floori(share * 100.0)


func _go_on() -> void:
	if _came < WAVES.size() and share >= float(WAVES[_came][0]) and _ticks > 50:
		call_foes(WAVES[_came][1])
		_came += 1
	is_held = foes.any(func(foe: Variant) -> bool: return is_instance_valid(foe) and (foe as Enemy).is_alive() and _flat((foe as Node3D).global_position) < TOO_NEAR)
	if _flat(_player.global_position) < RING and not is_held and _gone < LONG:
		_gone += 1
		_show(float(_gone) / LONG)
	if _ticks % POOL_EVERY == 0 and share < 1.0:
		chime(&"wax", _player.global_position, 1.1)
		pool(_player.global_position + _player.velocity * 0.2, 1.9, 150)
	if _gone >= LONG and all_down():
		_set_free()


func _flat(where: Vector3) -> float:
	return Vector2(where.x - global_position.x, where.z - global_position.z).length()


func _show(now: float) -> void:
	share = now
	_crust.set_shader_parameter(&"share", 1.0 - now)
	for i: int in _flames.size():
		_flames[i].light(i < floori(now * RINGS + 0.001))


## He goes in light: he was held there for too long to have a body left.
func _set_free() -> void:
	_finish()
	_arena.enemy_spoke.emit("PILGRIM", &"QUEST_WAX_THANKS")
	effects.arrival(global_position, 1.6, AMBER)
	effects.play_at(&"level_up", global_position)
	var leave: Tween = create_tween()
	leave.tween_interval(3.0)
	leave.tween_property(_pilgrim, ^"scale", Vector3(0.02, SIZE * 1.6, 0.02), 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	leave.parallel().tween_property(_glow, ^"light_energy", 5.0, 1.1)
	leave.tween_callback(_pilgrim.hide)
	leave.tween_property(_glow, ^"light_energy", 0.0, 0.7)
