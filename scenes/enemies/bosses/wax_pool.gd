class_name WaxPool
extends Node3D
## Hot wax on the floor. It holds the feet of whoever steps in it; then the rim closes, it hardens and whoever is still inside is stuck.
## A dodge always gets out. After that it is only a crust.

enum Part { HOT, SETTING, HARD }

const GROW_TICKS: int = 16
const SETTING_TICKS: int = 66
const HARD_TICKS: int = 110
const SLOW: float = 0.45
const STUCK_TICKS: int = 75
const DOSE_TICKS: int = 40
## How fine the sheet is when it follows the ground.
const CELLS: int = 10
const GROUP: StringName = &"wax_pools"

var radius: float = 2.2
var hot_ticks: int = 210
var damage: int = 20
## The lake where he kneels never hardens.
var is_lake: bool = false
var part: Part = Part.HOT

## A GrandBoss or a WaxSource.
var _boss: Node3D
var _ticks: int = 0
var _mark: MeshInstance3D = MeshInstance3D.new()
var _material: ShaderMaterial = ShaderMaterial.new()


func setup(boss: Node3D, p_radius: float, p_hot: int, p_damage: int, lake: bool = false) -> void:
	_boss = boss
	radius = p_radius
	hot_ticks = p_hot
	damage = p_damage
	is_lake = lake


func _ready() -> void:
	add_to_group(GROUP)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	_material.shader = preload("res://scenes/enemies/bosses/wax_pool.gdshader")
	_material.set_shader_parameter(&"seed", randf() * TAU)
	_material.set_shader_parameter(&"share", 0.0)
	_material.render_priority = -1
	plane.material = _material
	_mark.mesh = plane
	_mark.position.y = 0.03 + randf() * 0.012
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mark)


## Out of a floor of stone the ground has bumps that would come through a flat sheet: the wax follows them.
func drape(effects: Effects) -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in CELLS + 1:
		for column: int in CELLS + 1:
			var share: Vector2 = Vector2(column, row) / CELLS
			var flat: Vector3 = Vector3((share.x - 0.5) * radius * 2.0, 0.0, (share.y - 0.5) * radius * 2.0)
			# a wall or a stone in the middle of it does not pull the sheet up
			var high: float = clampf(to_local(effects.ground(to_global(flat), 2.0)).y, -0.35, 0.35)
			tool.set_uv(share)
			tool.set_normal(Vector3.UP)
			tool.add_vertex(flat + Vector3.UP * high)
	for row: int in CELLS:
		for column: int in CELLS:
			var first: int = row * (CELLS + 1) + column
			for index: int in [first, first + 1, first + CELLS + 1, first + 1, first + CELLS + 2, first + CELLS + 1]:
				tool.add_index(index)
	tool.set_material(_material)
	_mark.mesh = tool.commit()
	_mark.position.y += 0.02


func _physics_process(_delta: float) -> void:
	if HitStop.is_active():
		return
	_ticks += 1
	_material.set_shader_parameter(&"share", smoothstep(0.0, 1.0, float(_ticks) / (GROW_TICKS * (5 if is_lake else 1))))
	if is_lake:
		_hold(SLOW, 4)
		return
	match part:
		Part.HOT:
			_hold(SLOW, 4)
			if _ticks % DOSE_TICKS == 0:
				for victim: Hurtbox in inside():
					_burn(victim)
			if _ticks >= hot_ticks:
				part = Part.SETTING
				_ticks = GROW_TICKS
		Part.SETTING:
			_hold(SLOW, 4)
			_material.set_shader_parameter(&"set", float(_ticks - GROW_TICKS) / SETTING_TICKS)
			if _ticks >= GROW_TICKS + SETTING_TICKS:
				_harden()
		Part.HARD:
			_material.set_shader_parameter(&"strength", clampf((HARD_TICKS - _ticks) / 30.0, 0.0, 1.0))
			if _ticks >= HARD_TICKS:
				queue_free()


func inside() -> Array[Hurtbox]:
	return HitQuery.find(get_world_3d().direct_space_state, global_position, Vector3.FORWARD, radius * 0.92, 360.0, HitQuery.PLAYER_HURTBOX_MASK).filter(func(one: Hurtbox) -> bool:
		return Vector2(one.global_position.x - global_position.x, one.global_position.z - global_position.z).length() < radius * 0.92 and absf(one.global_position.y - global_position.y) < 0.8)


func _hold(share: float, ticks: int) -> void:
	for victim: Hurtbox in inside():
		if victim.owner is Player:
			(victim.owner as Player).hold_feet(share, ticks)


## The heat does not throw anybody and does not give the safety that a blow gives.
func _burn(victim: Hurtbox) -> void:
	var who: Player = victim.owner as Player
	if victim.health.is_dead() or (who != null and who.state == Player.State.DODGE) or not _boss.may_burn(victim, DOSE_TICKS - 4):
		return
	victim.health.damage(damage)
	if who != null:
		who.visual.flash(Color(1.0, 0.70, 0.25, 0.3), 7)
	_boss.effects.damage_number(victim.global_position + Vector3.UP * 2.1, damage, false)


func _harden() -> void:
	part = Part.HARD
	_ticks = GROW_TICKS
	_material.set_shader_parameter(&"set", 1.0)
	_material.set_shader_parameter(&"hard", 1.0)
	_boss.effects.play_at(&"hit_armor", global_position, 0.6)
	_boss.effects.dust(global_position, Vector3.UP, 5)
	_hold(0.0, STUCK_TICKS)
