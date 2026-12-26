class_name ImpactLab
extends ClassLab
## The same hall with walls and pillars, to try blows on any enemy: from where, how strong and in which part.
## Usage: Crownfall.exe -- --impact. Nothing is saved.

enum Act { HIT, BREAK, KILL }

const KINDS: Array[PackedScene] = [
	preload("res://scenes/enemies/thief.tscn"), preload("res://scenes/enemies/ember.tscn"), preload("res://scenes/enemies/devourer.tscn"),
	preload("res://scenes/enemies/overseer.tscn"), preload("res://scenes/enemies/chainer.tscn"), preload("res://scenes/enemies/guardian.tscn"),
	preload("res://scenes/enemies/king.tscn"),
]
const AMOUNTS: Array[int] = [1, 3, 10, 30, 50]
const FORCES: Array[float] = [1.0, 1.5, 2.0, 0.25, 0.5]
const PLACES: Array[StringName] = [&"spine", &"head", &"hips", &"fore_r", &"fore_l", &"shin_r", &"shin_l"]

## The blow in use, open in the Inspector.
@export var blow: AttackData

var kind: int = 0
var amount: int = 1
var way: int = 0
var force: float = 1.0
var place: StringName = &"spine"


static func is_called() -> bool:
	return OS.get_cmdline_user_args().has("--impact")


func _ready() -> void:
	if blow == null:
		blow = (load("res://data/attacks/attack_1.tres") as AttackData).duplicate() as AttackData
		blow.side = 0.0
	super()


func take(hero: HeroClass) -> void:
	super(hero)
	again()


func again() -> void:
	use_kind(KINDS[kind])
	place_dummies(amount)
	if amount > 12:
		for i: int in amount:
			(_dummies.get_child(i) as Node3D).position = Vector3((i % 10 - 4.5) * 1.15, 0.0, -3.0 + (i / 10) * 1.6)


## A blow without the hero: straight on the chosen part of each one that is alive.
func strike_all(act: Act) -> void:
	for node: Node in _dummies.get_children():
		var enemy: Enemy = node as Enemy
		if not enemy.is_alive():
			continue
		var from: Vector3 = enemy.get_facing().rotated(Vector3.UP, -PI * 0.5 * way)
		var hit: Hit = Hit.new(1, -from, blow.knockback, false, false, act == Act.BREAK)
		hit.strike_from(blow, enemy.global_position + from, force)
		hit.place = enemy.visual.bone_point(place) + from * 0.1
		if act == Act.KILL:
			enemy.health.setup(1)
		elif act == Act.BREAK:
			(enemy.get_node(^"ImpactReceiver") as ImpactReceiver).poise = 0.1
		enemy.hurtbox.take(hit)
		effects.hit_burst(hit.place, hit.direction, false)
	HitStop.request(GameFeel.ticks(GameFeel.now().heavy_ms_min))


func _process(delta: float) -> void:
	super(delta)
	_fps.text = tr(&"IMPACT_STATS") % [Engine.get_frames_per_second(), RagdollManager.count(), RagdollManager.corpses(), get_tree().get_node_count_in_group(&"enemies")]


func _next(list: Array, now: Variant) -> Variant:
	return list[(list.find(now) + 1) % list.size()]


func _fill_list() -> void:
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	_title(tr(&"IMPACT_TITLE"))
	_button(tr(&"IMPACT_KIND") % KINDS[kind].resource_path.get_file().get_basename(), func() -> void:
		kind = (kind + 1) % KINDS.size()
		_redo())
	_button(tr(&"IMPACT_AMOUNT") % amount, func() -> void:
		amount = _next(AMOUNTS, amount)
		_redo())
	_button(tr(&"IMPACT_WAY") % tr(StringName("IMPACT_WAY_%d" % way)), func() -> void:
		way = (way + 1) % 4
		_fill_list())
	_button(tr(&"IMPACT_FORCE") % roundi(force * 100.0), func() -> void:
		force = _next(FORCES, force)
		_fill_list())
	_button(tr(&"IMPACT_PLACE") % tr(StringName("IMPACT_PLACE_" + place)), func() -> void:
		place = _next(PLACES, place)
		_fill_list())
	_button(tr(&"LAB_SPEED") % roundi(SPEEDS[_speed] * 100.0), func() -> void:
		_speed = (_speed + 1) % SPEEDS.size()
		Engine.time_scale = SPEEDS[_speed]
		_fill_list())
	_button(tr(&"IMPACT_BODIES") % tr(&"LAB_ON" if get_tree().debug_collisions_hint else &"LAB_OFF"), func() -> void:
		get_tree().debug_collisions_hint = not get_tree().debug_collisions_hint
		_redo())
	_title(tr(&"IMPACT_LOOSE"))
	_button(tr(&"IMPACT_HIT"), strike_all.bind(Act.HIT))
	_button(tr(&"IMPACT_BREAK"), strike_all.bind(Act.BREAK))
	_button(tr(&"IMPACT_KILL"), strike_all.bind(Act.KILL))
	_button(tr(&"IMPACT_AGAIN"), again)
	_title(tr(&"IMPACT_BLOWS"))
	_button(tr(&"LAB_CLASS") % tr(player.hero.name_key), func() -> void: take(_next(Session.CLASSES, player.hero)))
	for i: int in player.hero.combo.size():
		_button(tr(&"LAB_BLOW") % (i + 1), strike.bind(player.hero.combo[i]))
	for i: int in player.hero.skills().size():
		_button(tr(player.hero.key_of(i)), strike.bind(player.hero.skills()[i]))
	_button(tr(&"LAB_COMBO"), combo)
	_button(tr(&"LAB_LIMP"), weaken)
	var hint: Label = Label.new()
	hint.text = tr(&"LAB_HINT")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(hint)


func _redo() -> void:
	again()
	_fill_list()
