class_name BuffLook
extends Node3D
## What the buffs of one hero look and sound like. It only listens to his StatusComponent.

var _hero: Player
var _guard: GuardLook = GuardLook.new()
var _might: MightLook
## Where the last blow came from, on the ground.
var _blow_from: Vector3 = Vector3.FORWARD


func _init(hero: Player) -> void:
	name = "BuffLook"
	_hero = hero
	add_child(_guard)
	_might = MightLook.new(hero)
	add_child(_might)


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
	if _hero.effects == null:
		return
	var giver: Player = from.body() as Player if is_instance_valid(from) else null
	var is_shadow: bool = giver != null and giver.hero.id in FxCards.DARK
	if buff.kind == BuffData.Kind.MIGHT:
		_receive_might(buff, giver, is_shadow)
		return
	if buff.kind != BuffData.Kind.GUARD:
		return
	if giver == null or giver == _hero:
		EagleFlight.call_over(_hero.effects, _hero, is_shadow)
		_sound(&"guard_rise", GuardLook.STYLE)
		_guard.rise(is_shadow, 0.16)
		_shine(1.0, 0.45)
	else:
		EagleFlight.send(_hero.effects, giver.global_position + Vector3.UP * 1.4, _hero, is_shadow, _land.bind(is_shadow))


func _land(is_shadow: bool) -> void:
	if not _hero.status.has(BuffData.Kind.GUARD):
		return
	_sound(&"guard_land", GuardLook.STYLE)
	_guard.rise(is_shadow, 0.0)
	_shine(0.78, 0.4)


func _receive_might(buff: BuffData, giver: Player, is_shadow: bool) -> void:
	var tint: Color = buff.look.shadow_tint if is_shadow else buff.look.tint
	if giver == null or giver == _hero:
		MightFlight.pulse(_hero.effects, _hero, tint, 1.0, 0.0)
		_might.rise(buff.look, tint)
		_sound(&"might_rise", buff.look)
		_hero.effects.lamp(_hero.global_position + Vector3.UP * 1.4, tint, buff.look.lamp, 5.0, 0.45)
		return
	MightFlight.send(_hero.effects, giver.visual.bone_point(&"hand_r"), _hero, tint, func() -> void:
		if not _hero.status.has(BuffData.Kind.MIGHT):
			return
		MightFlight.pulse(_hero.effects, _hero, tint, 0.8, 0.0)
		_might.rise(buff.look, tint)
		_sound(&"might_land", buff.look)
		_hero.effects.lamp(_hero.global_position + Vector3.UP * 1.4, tint, buff.look.lamp * 0.75, 4.5, 0.4))


func _sound(sound: StringName, style: BuffStyle) -> void:
	_hero.effects.play_at(sound, _hero.global_position + Vector3.UP, 1.0, 0.0, style.volume_db)


func _on_absorbed(_points: int, left: float) -> void:
	if _hero.effects == null:
		return
	_guard.strike(_blow_from, left)
	if left > 0.0:
		_sound(&"guard_hit", GuardLook.STYLE)


func _on_ended(buff: BuffData, is_broken: bool) -> void:
	if _hero.effects == null:
		return
	if buff.kind == BuffData.Kind.MIGHT and _might.is_on():
		_might.undo()
		_sound(&"might_fade", buff.look)
	if buff.kind != BuffData.Kind.GUARD or not _guard.visible:
		return
	if not is_broken:
		_guard.undo()
		_sound(&"guard_fade", GuardLook.STYLE)
		return
	var burst: ShardBurst = ShardBurst.new(_guard.pieces(), Vector3.ZERO, 0.85, 4.4, 9.0, GuardLook.STYLE.tint, _guard.is_shadow)
	_hero.effects.add_child(burst)
	burst.global_position = _guard.global_position
	if _guard.is_shadow:
		_hero.effects.shadow_puff(_hero.global_position + Vector3.UP * 0.7, 26)
	_sound(&"guard_break", GuardLook.STYLE)
	_shine(1.44, 0.3)


## share: of the lamp in the data.
func _shine(share: float, seconds: float) -> void:
	var style: BuffStyle = GuardLook.STYLE
	_hero.effects.lamp(_hero.global_position + Vector3.UP * 1.4, style.shadow_tint if _guard.is_shadow else style.tint, style.lamp * share * (0.4 if _guard.is_shadow else 1.0), 5.0, seconds)
