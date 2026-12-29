class_name BuffLook
extends Node3D
## What the buffs of one hero look and sound like. It only listens to his StatusComponent.

var _hero: Player
var _guard: GuardLook = GuardLook.new()
var _bell: BellLook
var _ward: WardLook
var _might: MightLook
var _haste: HasteLook
## Where the last blow came from, on the ground.
var _blow_from: Vector3 = Vector3.FORWARD


func _init(hero: Player) -> void:
	name = "BuffLook"
	_hero = hero
	add_child(_guard)
	_might = MightLook.new(hero)
	add_child(_might)
	_haste = HasteLook.new(hero)
	add_child(_haste)
	_bell = BellLook.new()
	add_child(_bell)
	_ward = WardLook.new()
	add_child(_ward)


func _ready() -> void:
	# The body moves between two ticks and this goes along.
	_hero.status.received.connect(_on_received)
	_hero.status.absorbed.connect(_on_absorbed)
	_hero.status.ended.connect(_on_ended)
	_hero.health.held.connect(_on_held)
	# Known before the damage goes to the guard.
	_hero.hurtbox.hit_taken.connect(func(hit: Hit) -> void: _blow_from = -hit.direction)


## Whoever sinks in a shadow or is nowhere has nothing around.
func _process(_delta: float) -> void:
	visible = _hero.visual.visible


func _on_received(buff: BuffData, from: StatusComponent, heals: int) -> void:
	if _hero.effects == null:
		return
	var giver: Player = from.body() as Player if is_instance_valid(from) else null
	var is_shadow: bool = giver != null and giver.hero.id in FxCards.DARK
	if buff.kind == BuffData.Kind.MIGHT:
		_receive_might(buff, giver, is_shadow)
		return
	if buff.kind == BuffData.Kind.HASTE:
		_receive_haste(buff, giver, is_shadow)
		return
	if buff.kind == BuffData.Kind.MEND:
		_receive_mend(buff, giver, is_shadow, heals)
		return
	if buff.kind == BuffData.Kind.WARD:
		_ward.rise(buff.look)
		_hero.effects.lamp(_hero.global_position + Vector3.UP * 1.2, buff.look.tint, buff.look.lamp, 5.0, 0.6)
		return
	if buff.look.is_bell:
		_receive_bell(buff, giver)
		return
	_bell.hide()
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


## The bell falls over the body. The one of an ally waits for the threads that leave the staff.
func _receive_bell(buff: BuffData, giver: Player) -> void:
	var fall: Callable = func() -> void:
		if not _hero.status.has(BuffData.Kind.GUARD):
			return
		# Never two shells around the same body.
		_guard.hide()
		_bell.rise(buff.look)
		if giver == null or giver == _hero:
			_sound(&"bronze_rise", buff.look)
		else:
			_hero.effects.create_tween().tween_callback(_sound.bind(&"bronze_land", buff.look)).set_delay(0.3)
		_hero.effects.lamp(_hero.global_position + Vector3.UP * 1.4, buff.look.tint, buff.look.lamp, 5.0, 0.5)
	if giver == null or giver == _hero:
		fall.call()
	else:
		LightThreads.send(_hero.effects, giver.global_position + Vector3.UP * 1.9, _hero, 1.8, 0.4, 4, 0.14, buff.look.tint, 1.5, fall)


## The blow that should have been the last one.
func _on_held() -> void:
	if _hero.effects == null or not _ward.is_on():
		return
	_ward.strike()
	_sound(&"ward_hold", _ward.style)
	_hero.effects.lamp(_hero.global_position + Vector3.UP * 1.2, _ward.style.tint, _ward.style.lamp * 1.4, 5.0, 0.35)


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


func _receive_haste(buff: BuffData, giver: Player, is_shadow: bool) -> void:
	var style: BuffStyle = buff.look
	var tint: Color = style.shadow_tint if is_shadow else style.tint
	var is_own: bool = giver == null or giver == _hero
	var begin: Callable = func() -> void:
		if not _hero.status.has(BuffData.Kind.HASTE):
			return
		LightThreads.coil(_hero.effects, _hero, 4, 0.17, 0.42, tint, 1.5)
		_haste.rise(style, tint)
		_sound(&"haste_rise" if is_own else &"haste_land", style)
		_hero.effects.lamp(_hero.global_position + Vector3.UP * 0.6, tint, style.lamp * (1.0 if is_own else 0.75), 4.5, 0.4)
	if is_own:
		begin.call()
	else:
		LightThreads.send(_hero.effects, giver.global_position + Vector3.UP * 0.5, _hero, 0.45, 0.45, 3, 0.17, tint, 1.6, begin)


func _receive_mend(buff: BuffData, giver: Player, is_shadow: bool, heals: int) -> void:
	var style: BuffStyle = buff.look
	var tint: Color = style.shadow_tint if is_shadow else style.tint
	var is_own: bool = giver == null or giver == _hero
	if style.is_quiet:
		if heals > 0:
			_hero.effects.heal_number(_hero.global_position + Vector3.UP * 2.2, heals)
			LightThreads.coil(_hero.effects, _hero, 3, 0.10, 0.6, tint, style.birth_light)
		return
	var enter: Callable = func() -> void:
		MendLook.bloom(_hero.effects, _hero, tint, style.birth_light)
		_hero.effects.lamp(_hero.global_position + Vector3.UP * 1.5, tint, style.lamp, 5.0, 0.7)
		if heals > 0:
			_hero.effects.heal_number(_hero.global_position + Vector3.UP * 2.2, heals)
	if is_own:
		LightThreads.draw_in(_hero.effects, _hero, 7, 0.13, MendLook.DRAW_SECONDS, tint, 1.5)
		_sound(&"mend_rise", style)
		_hero.effects.create_tween().tween_callback(enter).set_delay(MendLook.DRAW_SECONDS)
	else:
		_hero.effects.soul_way(giver.global_position + Vector3.UP * 1.35, _hero, 1.35)
		LightThreads.send(_hero.effects, giver.global_position + Vector3.UP * 1.35, _hero, 1.35, 0.55, 5, 0.13, tint, 1.5, func() -> void:
			enter.call()
			_sound(&"mend_land", style))


func _sound(sound: StringName, style: BuffStyle) -> void:
	_hero.effects.play_at(sound, _hero.global_position + Vector3.UP, 1.0, 0.0, style.volume_db)


func _on_absorbed(_points: int, left: float) -> void:
	if _hero.effects == null:
		return
	if _bell.is_on():
		_bell.strike(_blow_from, left)
		if left > 0.0:
			_sound(&"bronze_hit", _bell.style)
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
	if buff.kind == BuffData.Kind.HASTE and _haste.is_on():
		_haste.undo()
		_sound(&"haste_fade", buff.look)
	if buff.kind == BuffData.Kind.WARD and _ward.is_on():
		_ward.undo()
		_sound(&"ward_fade", buff.look)
	if buff.kind == BuffData.Kind.GUARD and _bell.is_on():
		_end_bell(is_broken)
		return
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


func _end_bell(is_broken: bool) -> void:
	if not is_broken:
		_bell.undo()
		_sound(&"guard_fade", _bell.style)
		return
	var burst: ShardBurst = ShardBurst.new(_bell.pieces(), Vector3.UP * 1.1, 1.0, 5.6, 9.0, _bell.style.tint, false)
	_hero.effects.add_child(burst)
	burst.global_position = _bell.global_position
	_sound(&"bronze_break", _bell.style)
	_hero.effects.lamp(_hero.global_position + Vector3.UP * 1.4, _bell.style.tint, _bell.style.lamp * 1.6, 6.0, 0.35)


## share: of the lamp in the data.
func _shine(share: float, seconds: float) -> void:
	var style: BuffStyle = GuardLook.STYLE
	_hero.effects.lamp(_hero.global_position + Vector3.UP * 1.4, style.shadow_tint if _guard.is_shadow else style.tint, style.lamp * share * (0.4 if _guard.is_shadow else 1.0), 5.0, seconds)
