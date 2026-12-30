class_name MirrorShard
extends Node3D
## A piece of mirror. It waits in the air around her with the point to its target, shows its way on the floor and goes.

enum Part { RISE, WAIT, AIM, FLY }

const PAINT: Shader = preload("res://scenes/enemies/bosses/mirror_glass.gdshader")
const AIM_TICKS: int = 26
const TOUCH: float = 0.5

static var _mesh: ArrayMesh
static var _glass: ShaderMaterial

var target: Player
var part: Part = Part.RISE

var _boss: GrandBoss
var _damage: int = 0
var _speed: float = 17.0
var _reach: float = 22.0
var _ticks: int = 0
var _flown: float = 0.0
var _way: Vector3 = Vector3.FORWARD
var _home: Vector3 = Vector3.ZERO
var _mark: MeshInstance3D


func setup(boss: GrandBoss, who: Player, home: Vector3, attack: AttackData, damage: int) -> void:
	_boss = boss
	target = who
	_home = home
	_speed = attack.shot_speed
	_reach = attack.reach
	_damage = damage


static func piece(size: float) -> MeshInstance3D:
	if _mesh == null:
		_glass = ShaderMaterial.new()
		_glass.shader = PAINT
		_mesh = _cut()
	var one: MeshInstance3D = MeshInstance3D.new()
	one.mesh = _mesh
	one.material_override = _glass
	one.scale = Vector3.ONE * size
	one.layers = 2
	return one


## A long splinter with the point to -Z, thin on one side.
static func _cut() -> ArrayMesh:
	var rim: Array[Vector3] = [Vector3(0.0, 0.0, -1.0), Vector3(0.20, 0.0, -0.15), Vector3(0.12, 0.0, 0.35), Vector3(-0.05, 0.0, 0.48), Vector3(-0.17, 0.0, 0.05)]
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for i: int in rim.size():
		var a: Vector3 = rim[i]
		var b: Vector3 = rim[(i + 1) % rim.size()]
		for up: Vector3 in [Vector3(0.0, 0.05, -0.05), Vector3(0.0, -0.05, -0.05)]:
			for corner: Vector3 in ([a, b, up] if up.y > 0.0 else [b, a, up]):
				tool.add_vertex(corner)
	tool.generate_normals()
	return tool.commit()


func _ready() -> void:
	add_child(piece(0.85))
	add_to_group(&"shots")
	reset_physics_interpolation()


func _exit_tree() -> void:
	if is_instance_valid(_mark):
		_mark.queue_free()


## It leaves after so many ticks.
func send(wait: int) -> void:
	part = Part.WAIT
	_ticks = -wait


func _physics_process(delta: float) -> void:
	if HitStop.is_active():
		return
	_ticks += 1
	var chest: Vector3 = target.global_position + Vector3.UP * 1.0
	match part:
		Part.RISE, Part.WAIT:
			var up: float = smoothstep(0.0, 1.0, _ticks / 24.0) if part == Part.RISE else 1.0
			global_position = _home + Vector3.UP * ((up - 1.0) * 1.3 + sin(Time.get_ticks_msec() * 0.003 + _home.x * 4.0) * 0.05)
			_look(chest - global_position)
			if part == Part.WAIT and _ticks >= 0:
				_aim(chest)
		Part.AIM:
			position += -_way * 0.35 * delta
			if _ticks >= AIM_TICKS:
				part = Part.FLY
				_boss.effects.play_at(&"enemy_swing", global_position, 1.5)
		Part.FLY:
			_fly(delta)


func _aim(chest: Vector3) -> void:
	part = Part.AIM
	_ticks = 0
	_way = (chest - global_position).normalized()
	_look(_way)
	_boss.chime(&"ting", global_position, 1.35, -8.0)
	var flat: Vector3 = Vector3(_way.x, 0.0, _way.z).normalized()
	_mark = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(0.5, _reach * 0.7)
	_mark.mesh = plane
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = Effects.WARNING_SHADER
	paint.set_shader_parameter(&"is_lane", true)
	_mark.material_override = paint
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark.visible = Effects.SHOWS_WARNINGS
	add_sibling(_mark)
	_mark.global_position = _boss.effects.ground(Vector3(global_position.x, target.global_position.y + 0.4, global_position.z)) + flat * _reach * 0.35 + Vector3.UP * 0.05
	_mark.rotation.y = ViewMath.facing_yaw(flat)
	_mark.create_tween().tween_method(func(value: float) -> void: paint.set_shader_parameter(&"progress", value), 0.0, 1.0, AIM_TICKS / 60.0)


func _fly(delta: float) -> void:
	var step: Vector3 = _way * _speed * delta
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	_flown += step.length()
	if is_instance_valid(_mark) and _flown > 3.0:
		_mark.queue_free()
	if _flown > _reach or not space.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, global_position + step, HitQuery.WORLD_MASK)).is_empty():
		_break()
		return
	global_position += step
	var victim: Hurtbox = HitQuery.touch(space, global_position, TOUCH, HitQuery.PLAYER_HURTBOX_MASK)
	if victim != null and victim.take(Hit.new(_damage, Vector3(_way.x, 0.0, _way.z).normalized(), 3.0, false)):
		_break()


func _look(way: Vector3) -> void:
	if way.length() > 0.01 and absf(way.normalized().y) < 0.98:
		global_basis = Basis.looking_at(way)


func _break() -> void:
	GlassBurst.at(_boss.effects, global_position, 8, 2.4, 0.5)
	queue_free()
