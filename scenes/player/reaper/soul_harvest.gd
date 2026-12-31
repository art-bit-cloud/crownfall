class_name SoulHarvest
extends ReaperRite
## Colheita: one cut in the air and every marked soul is torn from its body, wherever it is, and goes to him.

const NEAR_CUT: AttackData = preload("res://data/attacks/reaper_near.tres")
const APART: int = 4
const FLIGHT: int = 24
const HEAL: float = 0.05
const MOST_HEALS: int = 5

var _marked: Array[Enemy] = []
var _souls: Array[Node3D] = []
var _paints: Array[ShaderMaterial] = []
var _froms: Array[Vector3] = []
var _born: Array[int] = []


func _open(_spot: Vector3) -> void:
	for node: Node in get_tree().get_nodes_in_group(SoulMark.GROUP):
		var mark: SoulMark = node as SoulMark
		if is_instance_valid(mark.enemy) and mark.enemy.is_alive() and mark.enemy.global_position.distance_to(player.global_position) <= attack.reach:
			_marked.append(mark.enemy)
		mark.queue_free()
	var here: Vector3 = player.global_position
	_marked.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.distance_squared_to(here) < b.global_position.distance_squared_to(here))
	# Who has no mark is only cut by the steel.
	for target: Hurtbox in HitQuery.find(get_world_3d().direct_space_state, here, way, NEAR_CUT.radius, NEAR_CUT.arc_deg, HitQuery.ENEMY_HURTBOX_MASK):
		var enemy: Enemy = target.owner as Enemy
		if enemy != null and not _marked.has(enemy):
			reap(enemy, NEAR_CUT, flat(here, enemy.global_position), false)
	if not _marked.is_empty():
		effects.shake(0.35)


func _tick() -> void:
	if ticks % APART == 1 and ticks / APART < _marked.size():
		_tear(_marked[ticks / APART])
	for i: int in _souls.size():
		_fly(i)
	if ticks > _marked.size() * APART + FLIGHT + 4:
		if is_instance_valid(player) and not player.is_dead() and not _souls.is_empty():
			player.heal(HEAL * mini(_souls.size(), MOST_HEALS) * player.status.mending)
			effects.card(WHO, &"buff", player.global_position + Vector3.UP * 0.05, 2.6, 0.0, player, 0.7)
			effects.glow(WHO, player.global_position + Vector3.UP * 1.3, 2.4, 0.4)
		queue_free()


func _tear(enemy: Enemy) -> void:
	if not is_instance_valid(enemy) or not enemy.is_alive() or not is_instance_valid(player):
		return
	var material: ShaderMaterial = paint(2.4, enemy.global_position.y)
	var soul: Node3D = enemy.visual.shade(material)
	# turned around the middle of the body, so that it shrinks there
	var middle: Vector3 = enemy.global_position + Vector3.UP * enemy.data.height * 0.5
	var pivot: Node3D = Node3D.new()
	add_child(pivot)
	pivot.global_position = middle
	pivot.add_child(soul)
	soul.position = -middle
	_souls.append(pivot)
	_paints.append(material)
	_froms.append(middle)
	_born.append(ticks)
	effects.cleave(middle, 3.4, randf_range(-0.7, 0.7), VIOLET)
	effects.shadow_puff(enemy.global_position, 5)
	effects.play_at(&"swing_heavy", enemy.global_position, 1.25)
	reap(enemy, attack, flat(player.global_position, enemy.global_position), false)


func _fly(i: int) -> void:
	if _souls[i] == null or not is_instance_valid(player):
		return
	var share: float = clampf(float(ticks - _born[i]) / FLIGHT, 0.0, 1.0)
	var pulled: float = pow(clampf((share - 0.25) / 0.75, 0.0, 1.0), 1.8)
	var up: float = 0.9 * (1.0 - pow(1.0 - minf(share * 4.0, 1.0), 2.0)) * (1.0 - pulled)
	_souls[i].global_position = _froms[i].lerp(player.global_position + Vector3.UP * 1.3, pulled) + Vector3.UP * up
	_souls[i].scale = Vector3.ONE * lerpf(1.0, 0.15, pulled)
	_souls[i].rotation.y = pulled * 2.0
	if share >= 1.0:
		_souls[i].visible = false
