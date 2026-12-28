class_name VharogStage
extends Node3D
## Everything that Vharog leaves in the world: pictures, pools and drops. It goes away with him, all at once.

## Between two doses in the same body, whatever the pool.
const IMMUNE_TICKS: int = 28
const MOST_POOLS: int = 2

var cards: FxCards = FxCards.new()

var _effects: Effects
var _doses: Dictionary[Hurtbox, int] = {}
var _ticks: int = 0
var _pools: Array[VharogZone] = []


func setup(effects: Effects) -> void:
	_effects = effects


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cards)
	cards.prepare(&"vharog")


func _physics_process(_delta: float) -> void:
	if not HitStop.is_active():
		_ticks += 1


## Whoever may be hurt in reach of a place, with no wall between.
func victims(where: Vector3, reach: float = 14.0) -> Array[Hurtbox]:
	return HitQuery.find(get_world_3d().direct_space_state, where, Vector3.FORWARD, reach, 360.0, HitQuery.PLAYER_HURTBOX_MASK)


## Goes past the short safety that a common blow gives, so nobody uses the poison to walk through the lance.
func poison(victim: Hurtbox, damage: int) -> bool:
	if victim.health.is_dead() or _ticks < _doses.get(victim, 0):
		return false
	var who: Player = victim.owner as Player
	if who != null and who.is_invulnerable() and who.state == Player.State.DODGE:
		return false
	_doses[victim] = _ticks + IMMUNE_TICKS
	victim.health.damage(damage)
	if who != null:
		who.visual.flash(Color(0.35, 0.95, 0.12, 0.35), 7)
	_effects.damage_number(victim.global_position + Vector3.UP * 2.1, damage, false)
	return true


func pool(where: Vector3, radius: float, ticks: int, damage: int, sheet: StringName = &"poca") -> VharogZone:
	var zone: VharogZone = VharogZone.new()
	zone.setup(self, radius, ticks, damage, sheet)
	zone.position = _effects.ground(where + Vector3.UP * 0.4)
	add_child(zone)
	if sheet == &"poca":
		for i: int in range(_pools.size() - 1, -1, -1):
			if not is_instance_valid(_pools[i]) or _pools[i].is_queued_for_deletion():
				_pools.remove_at(i)
		_pools.append(zone)
		if _pools.size() > MOST_POOLS:
			(_pools.pop_front() as VharogZone).queue_free()
	return zone


## Takes all the dangers out of the floor and the air. The pictures that only end by themselves may finish.
func clean() -> void:
	for thing: Node in get_children():
		if thing != cards:
			thing.queue_free()
	_pools.clear()


func dangers() -> int:
	return get_children().filter(func(thing: Node) -> bool: return thing != cards and not thing.is_queued_for_deletion()).size()


## A picture that lives as long as a node. It ends with the node, and only if the card is still its own: the cards are used again.
func loop(sheet: StringName, where: Vector3, size: float, holder: Node3D, power: float = 1.0) -> void:
	var card: FxCards.Card = cards.show_card(&"vharog", sheet, where, size, 0.0, holder)
	if card == null:
		return
	card.material.set_shader_parameter(&"power", power * Settings.effects_power)
	holder.tree_exiting.connect(func() -> void:
		if is_instance_valid(cards) and card.follows == holder:
			cards.stop(card))


## A picture that lies on the way of a blow: the top of the sheet is the front of the blow. It does not turn by itself.
func along(sheet: StringName, from: Vector3, way: Vector3, front: float, size: float) -> void:
	var card: FxCards.Card = cards.show_card(&"vharog", sheet, from + way * (front - size * 0.5), size, ViewMath.facing_yaw(way))
	if card != null:
		card.turn = 0.0
