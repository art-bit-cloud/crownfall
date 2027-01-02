class_name WaxSource
extends Node3D
## Whoever pours wax without being the bishop: the bells and the candles of his quests. WaxPool and WaxHand ask of it the same as of a GrandBoss.

const MOST_POOLS: int = 5
const POOL_DAMAGE: float = 16.0

var effects: Effects
var harm: float = 1.0
## Everything that is dangerous, in one place.
var litter: Node3D = Node3D.new()

var _doses: Dictionary[Hurtbox, int] = {}
var _clock: int = 0


func _init() -> void:
	litter.name = "Litter"
	add_child(litter)


func _physics_process(_delta: float) -> void:
	if not HitStop.is_active():
		_clock += 1


func may_burn(victim: Hurtbox, ticks: int) -> bool:
	if _clock < _doses.get(victim, 0):
		return false
	_doses[victim] = _clock + ticks
	return true


func chime(sound: StringName, where: Vector3, pitch: float = 1.0, db: float = 0.0) -> void:
	var voice: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	voice.stream = GrandBoss.CHIME[sound]
	voice.bus = &"SFX"
	voice.unit_size = 9.0
	voice.max_distance = 60.0
	voice.volume_db = db
	voice.pitch_scale = pitch * randf_range(0.97, 1.03)
	effects.add_child(voice)
	voice.global_position = where
	voice.finished.connect(voice.queue_free)
	voice.play()


func pool(where: Vector3, radius: float, hot: int) -> WaxPool:
	var pools: Array[Node] = litter.get_children().filter(func(one: Node) -> bool: return one is WaxPool and not (one as WaxPool).is_lake and not one.is_queued_for_deletion())
	if pools.size() >= MOST_POOLS:
		pools[0].queue_free()
	var made: WaxPool = WaxPool.new()
	made.setup(self, radius, hot, roundi(POOL_DAMAGE * harm))
	_lay(made, where)
	return made


## The great hand, where the hero is now. It takes its time, and the sound before it is the only warning.
func hand(where: Vector3, damage: float, wait: int, radius: float = 1.55) -> void:
	var made: WaxHand = WaxHand.new()
	made.setup(self, wait, radius, roundi(damage * harm))
	_lay(made, where)


func _lay(thing: Node3D, where: Vector3) -> void:
	thing.position = litter.to_local(effects.ground(where + Vector3.UP * 0.4))
	litter.add_child(thing)
	# the pool lies on the slope of the wood
	if thing is WaxPool:
		thing.quaternion = effects.slope(thing.global_position)
		(thing as WaxPool).drape(effects)


func clean() -> void:
	for thing: Node in litter.get_children():
		thing.queue_free()
