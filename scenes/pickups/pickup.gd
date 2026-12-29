class_name Pickup
extends Node3D
## Gold, orb or item. Jumps out of the enemy, waits a little and flies to the player.

enum Kind { GOLD, ORB, ITEM }

const MAGNET_RANGE: float = 4.0
const COLLECT_RANGE: float = 0.7
const ORB_HEAL: float = 0.15
const BEAM: Shader = preload("res://scenes/pickups/beam.gdshader")
const COIN: PackedScene = preload("res://assets/models/coin.glb")
const ORB: PackedScene = preload("res://assets/models/orb.glb")

var kind: Kind
var amount: int = 0
var item: ItemInstance
var player: Player
var effects: Effects
## Height of the ground where it falls.
var ground: float = 0.0

var _velocity: Vector3
var _ticks: int = 0
var _landed_ticks: int = 0
var _fly_speed: float = 0.0
var _is_flying: bool = false
var _model: Node3D


func _ready() -> void:
	var angle: float = randf() * TAU
	_velocity = Vector3(cos(angle), 0.0, sin(angle)) * randf_range(1.2, 3.0) + Vector3.UP * randf_range(6.0, 8.0)
	match kind:
		Kind.GOLD:
			_model = COIN.instantiate()
		Kind.ORB:
			_model = ORB.instantiate()
		Kind.ITEM:
			var scene: PackedScene = Session.hero.drop if item.data.slot == ItemData.Slot.WEAPON and Session.hero.drop != null else item.data.scene
			_model = scene.instantiate()
			_model.scale = Vector3.ONE * 1.25
			RarityGlow.paint(_model, item.rarity)
			_add_signal()
			effects.play(Rarity.SOUNDS[item.rarity])
	add_child(_model)


func _physics_process(delta: float) -> void:
	_ticks += 1
	player = Duo.nearest(global_position, player)
	_model.rotation.y += 4.0 * delta
	if _is_flying:
		_fly(delta)
		return
	if _landed_ticks == 0:
		_velocity += Vector3.DOWN * 22.0 * delta
		position += _velocity * delta
		if position.y <= ground + 0.35:
			position.y = ground + 0.35
			_landed_ticks = 1
		return
	_landed_ticks += 1
	var near: bool = global_position.distance_to(player.global_position) < MAGNET_RANGE
	if kind == Kind.ITEM:
		_is_flying = _landed_ticks > (72 if item.rarity == Rarity.LEGENDARY else 36)
	else:
		_is_flying = near and _landed_ticks > 6


## Sends it to the player no matter the distance.
func attract() -> void:
	_landed_ticks = maxi(_landed_ticks, 1)
	_is_flying = true


func collect() -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	match kind:
		Kind.GOLD:
			effects.play(&"coin")
			Session.add_gold(amount)
		Kind.ORB:
			effects.play(&"item_pickup")
			for who: Player in Duo.heroes(player):
				if not who.is_dead():
					who.heal(ORB_HEAL)
		Kind.ITEM:
			effects.play(&"item_pickup")
			effects.coin_burst(player.global_position + Vector3.UP, Rarity.COLORS[item.rarity], 20)
			Session.collect(item)


func _fly(delta: float) -> void:
	if player.is_dead():
		return
	_fly_speed = minf(_fly_speed + 40.0 * delta, 26.0)
	var goal: Vector3 = player.global_position + Vector3.UP
	global_position = global_position.move_toward(goal, _fly_speed * delta)
	if global_position.distance_to(goal) < COLLECT_RANGE:
		collect()


## Shape on the ground and a beam, both in the rarity color.
func _add_signal() -> void:
	var color: Color = Rarity.COLORS[item.rarity]
	var points: PackedVector2Array = Rarity.shape(item.rarity)
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in Geometry2D.triangulate_polygon(points):
		tool.add_vertex(Vector3(points[index].x, 0.0, points[index].y) * 0.75)
	var mark: MeshInstance3D = MeshInstance3D.new()
	mark.mesh = tool.commit()
	mark.material_override = _glow(color, 0.55)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.position.y = -0.3
	add_child(mark)
	var height: float = Rarity.BEAM_HEIGHT[item.rarity]
	if height <= 0.0:
		return
	var cylinder: CylinderMesh = CylinderMesh.new()
	cylinder.top_radius = 0.16 + 0.07 * item.rarity
	cylinder.bottom_radius = cylinder.top_radius
	cylinder.height = height
	cylinder.radial_segments = 24
	cylinder.cap_top = false
	cylinder.cap_bottom = false
	var beam: MeshInstance3D = MeshInstance3D.new()
	beam.mesh = cylinder
	var light: ShaderMaterial = ShaderMaterial.new()
	light.shader = BEAM
	light.set_shader_parameter(&"color", color)
	beam.material_override = light
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position.y = height * 0.5 - 0.3
	add_child(beam)


func _glow(color: Color, alpha: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(color, alpha)
	return material
