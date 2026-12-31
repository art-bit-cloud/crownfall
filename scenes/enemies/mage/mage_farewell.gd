class_name MageFarewell
extends Node3D
## The end of a battle that the mages won: they turn to the hero who helped them and thank him, each one sends him a coal of
## what he knows, and then they come together and leave in the same smoke. With no gift there are no thanks, only the smoke.

## One of them does not leave with the others: he has something to ask.
signal stays(mage: SmokeMage)

enum Step { THANK, WAIT, MEET, TOGETHER, GONE }

const MEET_LIMIT: int = 330
## Between the thanks and the first coal, between two coals, and the time to read before they walk away.
const GIVES_AT: int = 50
const GIVES_EACH: int = 16
const WALKS_AFTER: int = 90
const TOGETHER_TICKS: int = 26
const FLIES: float = 0.85
const APART: float = 1.5
## Farther than this nobody hears them.
const HEARS: float = 45.0
const ASKS_FROM: float = 18.0

var mages: Array[SmokeMage] = []
var player: Player
var effects: Effects
## Experience for the hero, from all of them. 0 for who only watched.
var gift: int = 0
var asks: bool = false

var _step: Step = Step.THANK
var _ticks: int = 0
var _given: int = 0


func _ready() -> void:
	for mage: SmokeMage in mages:
		mage.meet(mage.global_position)


func _gather() -> void:
	_next(Step.MEET)
	mages.assign(mages.filter(_is_here))
	_leave_one()
	if mages.is_empty():
		_next(Step.GONE)
		return
	var middle: Vector3 = Vector3.ZERO
	for mage: SmokeMage in mages:
		middle += mage.global_position / mages.size()
	var toward: Vector3 = (player.global_position - middle) * Vector3(1.0, 0.0, 1.0)
	var aside: Vector3 = toward.normalized().cross(Vector3.UP) if toward.length() > 0.1 else Vector3.RIGHT
	# who is more to a side stays there, so that the ways do not cross
	mages.sort_custom(func(a: SmokeMage, b: SmokeMage) -> bool: return a.global_position.dot(aside) < b.global_position.dot(aside))
	for i: int in mages.size():
		mages[i].meet(effects.ground(middle + aside * (i - (mages.size() - 1) * 0.5) * APART))


func _leave_one() -> void:
	var nearest: SmokeMage = null
	for mage: SmokeMage in mages:
		if nearest == null or mage.global_position.distance_to(player.global_position) < nearest.global_position.distance_to(player.global_position):
			nearest = mage
	if not asks or nearest == null or player.is_dead() or nearest.global_position.distance_to(player.global_position) > ASKS_FROM:
		return
	mages.erase(nearest)
	nearest.meet(nearest.global_position)
	stays.emit(nearest)


static func _is_here(one: Variant) -> bool:
	return is_instance_valid(one) and (one as SmokeMage).is_alive()


func _physics_process(_delta: float) -> void:
	if HitStop.is_active():
		return
	_ticks += 1
	match _step:
		Step.MEET:
			if _ticks > MEET_LIMIT or mages.all(func(one: Variant) -> bool: return not _is_here(one) or (one as SmokeMage).has_met()):
				_next(Step.TOGETHER)
		Step.THANK:
			_thank()
		Step.WAIT:
			if _ticks >= WALKS_AFTER:
				_gather()
		Step.TOGETHER:
			if _ticks >= TOGETHER_TICKS:
				_leave()


func _next(step: Step) -> void:
	_step = step
	_ticks = 0


func _thank() -> void:
	mages.assign(mages.filter(_is_here))
	if mages.is_empty() or gift <= 0 or player.is_dead() or player.global_position.distance_to(mages[0].global_position) > HEARS:
		_gather()
		return
	if _ticks == 1:
		mages[0].spoke.emit("MAGE", Speech.pick("MAGE", "THANKS"))
	if _ticks >= GIVES_AT + _given * GIVES_EACH:
		# the parts always add up to the whole gift
		var part: int = gift * (_given + 1) / mages.size() - gift * _given / mages.size()
		_send(mages[_given], part)
		_given += 1
		if _given >= mages.size():
			_next(Step.WAIT)


## A coal out of the pipe, with its smoke, that goes up and comes down into the chest of the hero.
func _send(mage: SmokeMage, part: int) -> void:
	var coal: Node3D = Node3D.new()
	coal.add_child(SmokeLook.ember(0.07))
	coal.add_child(SmokeLook.wisp(14, 0.6, 0.35, 0.4))
	coal.position = mage.pipe_point()
	effects.add_child(coal)
	effects.play_at(&"ember_throw", coal.position, 1.3)
	var from: Vector3 = coal.position
	var hero: Player = player
	var fx: Effects = effects
	var fly: Tween = coal.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	fly.tween_method(func(t: float) -> void:
		coal.position = from.lerp(hero.global_position + Vector3.UP * 1.1, t) + Vector3.UP * sin(t * PI) * 1.4, 0.0, 1.0, FLIES).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fly.tween_callback(func() -> void:
		Session.add_xp(part)
		fx.lamp(coal.position, Color(1.0, 0.5, 0.18), 2.0, 3.0, 0.4)
		SmokeCloud.puff(fx, coal.position, 4, 0.5)
		coal.queue_free())


func _leave() -> void:
	_next(Step.GONE)
	for one: Variant in mages:
		if _is_here(one):
			(one as SmokeMage).leave_for_good()
