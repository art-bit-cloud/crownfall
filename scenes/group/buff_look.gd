class_name BuffLook
extends Node3D
## What the buffs of one hero look and sound like. It only listens to his StatusComponent.

var _hero: Player
var _guard: GuardLook = GuardLook.new()
## Where the last blow came from, on the ground.
var _blow_from: Vector3 = Vector3.FORWARD


func _init(hero: Player) -> void:
	name = "BuffLook"
	_hero = hero
	add_child(_guard)


func _ready() -> void:
	# The body moves between two ticks and this goes along.
	_hero.status.received.connect(_on_received)
	_hero.status.absorbed.connect(_on_absorbed)
	_hero.status.ended.connect(_on_ended)
	# Known before the damage goes to the guard.
	_hero.hurtbox.hit_taken.connect(func(hit: Hit) -> void: _blow_from = -hit.direction)


## Whoever sinks in a shadow or is nowhere has nothing around.
func _process(_delta: float) -> void:
	visible = _hero.visual.visible


func _on_received(buff: BuffData, from: StatusComponent, _heals: int) -> void:
	if _hero.effects == null or buff.kind != BuffData.Kind.GUARD:
		return
	var giver: Player = from.body() as Player if is_instance_valid(from) else null
	var is_shadow: bool = giver != null and giver.hero.id in FxCards.DARK
	if giver == null or giver == _hero:
		EagleFlight.call_over(_hero.effects, _hero, is_shadow)
		_hero.effects.play_at(&"guard_rise", _hero.global_position + Vector3.UP)
		_guard.rise(is_shadow, 0.16)
		_shine(1.8, 0.45)
	else:
		EagleFlight.send(_hero.effects, giver.global_position + Vector3.UP * 1.4, _hero, is_shadow, _land.bind(is_shadow))


func _land(is_shadow: bool) -> void:
	if not _hero.status.has(BuffData.Kind.GUARD):
		return
	_hero.effects.play_at(&"guard_land", _hero.global_position + Vector3.UP)
	_guard.rise(is_shadow, 0.0)
	_shine(1.4, 0.4)


func _on_absorbed(_points: int, left: float) -> void:
	if _hero.effects == null:
		return
	_guard.strike(_blow_from, left)
	if left > 0.0:
		_hero.effects.play_at(&"guard_hit", _hero.global_position + Vector3.UP)


func _on_ended(buff: BuffData, is_broken: bool) -> void:
	if _hero.effects == null or buff.kind != BuffData.Kind.GUARD or not _guard.visible:
		return
	if not is_broken:
		_guard.undo()
		_hero.effects.play_at(&"guard_fade", _hero.global_position + Vector3.UP)
		return
	var burst: ShardBurst = ShardBurst.new(_guard.pieces(), Vector3.ZERO, 0.85, 4.4, 9.0, GuardLook.STEEL, _guard.is_shadow)
	_hero.effects.add_child(burst)
	burst.global_position = _guard.global_position
	_hero.effects.play_at(&"guard_break", _hero.global_position + Vector3.UP)
	_shine(2.6, 0.3)


func _shine(energy: float, seconds: float) -> void:
	_hero.effects.lamp(_hero.global_position + Vector3.UP * 1.4, Color(0.55, 0.60, 0.75) if _guard.is_shadow else GuardLook.STEEL, energy * (0.4 if _guard.is_shadow else 1.0), 5.0, seconds)
