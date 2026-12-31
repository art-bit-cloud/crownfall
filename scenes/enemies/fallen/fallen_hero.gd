class_name FallenHero
extends Enemy
## Herói Caído: somebody of one of the classes who fell in this valley. He fights as the hero does: strings his blows together, dashes in,
## raises the guard, rolls out of the abilities and, badly hurt, uses the ability of his class. All alone.

const LIGHT: Color = Color(0.30, 0.95, 0.72)
const CLASSES: Array[StringName] = [&"warrior", &"ninja", &"reaper"]
const DASH_RANGE: Vector2 = Vector2(3.4, 8.0)
const DASH_WAIT: int = 260
const SPIN_WAIT: int = 420
const DAMAGE: float = 84.0
## How long the pose of the blow is held back in the first blow, and in the ones that follow it.
const FIRST_START: int = 30
const NEXT_START: int = 21
const RUNS: float = 3.2
const ROLL_REACH: float = 3.6
const ROLL_TICKS: int = 32

## Who rises next.
static var next: HeroClass
static var _known: Dictionary[StringName, Array] = {}

var hero: HeroClass
var _combo: Array[AttackData] = []


func _ready() -> void:
	hero = next if next != null else Session.find_class(CLASSES[0])
	visual.embody(hero.model)
	if not hero.looks.is_empty():
		visual.hold_gear(hero.looks[0], hero.id, 0, false, LIGHT)
	visual.take_look(BodyLook.new())
	visual.wear(Rarity.RARE)
	data = data.duplicate()
	data.temper = data.temper.duplicate()
	var moves: Array = moves_of(hero)
	_combo.assign(moves[0])
	data.attacks.assign([_combo[0], moves[1], moves[2]])
	data.temper.counter = moves[3]
	data.temper.roll_path = _roll_path()
	data.temper.roll_ticks = ROLL_TICKS
	super()
	visual.outline(LIGHT)
	# his life is on top of the screen
	for bar: Node in get_children():
		if bar is EnemyBar:
			bar.queue_free()


## [the blows in a row, the dash, the ability, the answer to a blow on the guard], from what the class has.
static func moves_of(who: HeroClass) -> Array:
	if _known.has(who.id):
		return _known[who.id]
	var row: Array[AttackData] = []
	for i: int in mini(who.combo.size(), 3):
		var blow: AttackData = _from(who.combo[i], FIRST_START if i == 0 else NEXT_START, 6, 18 if i < 2 else 46)
		blow.damage = DAMAGE * (1.35 if i == 2 else 1.0)
		blow.heavy = i == 2
		blow.path = _step(0.9, blow.startup_ticks, blow.total_ticks())
		row.append(blow)
	var last: AttackData = who.combo[mini(who.combo.size(), 3) - 1]
	var dash: AttackData = _from(last, 40, 12, 50)
	dash.shape = AttackData.Shape.LANE
	dash.reach = 5.4
	dash.radius = 1.1
	dash.min_range = DASH_RANGE.x
	dash.max_range = DASH_RANGE.y
	dash.cooldown_ticks = DASH_WAIT
	dash.damage = DAMAGE * 1.3
	dash.cost = 2
	var spin: AttackData = _from(who.skill, 50, 8, 56)
	spin.arc_deg = 360.0
	spin.radius = 3.1
	spin.max_range = 3.2
	spin.cooldown_ticks = SPIN_WAIT
	spin.damage = DAMAGE * 1.5
	spin.heavy = true
	spin.when_angry = true
	spin.cost = 2
	var answer: AttackData = _from(who.combo[1], 24, 6, 34)
	answer.damage = DAMAGE * 0.9
	_known[who.id] = [row, dash, spin, answer]
	return _known[who.id]


static func _from(blow: AttackData, startup: int, active: int, recovery: int) -> AttackData:
	var mine: AttackData = AttackData.new()
	mine.animation = blow.animation
	mine.startup_ticks = startup
	mine.active_ticks = active
	mine.recovery_ticks = recovery
	mine.contact = blow.contact if blow.contact > 0.0 else float(blow.startup_ticks) / blow.total_ticks()
	mine.radius = clampf(blow.radius, 2.3, 3.0)
	mine.max_range = mine.radius - 0.1
	mine.arc_deg = 120.0
	mine.knockback = 4.0
	mine.aim_share = 0.6
	return mine


## Metres ahead at each tick: still at first, and there when the blow counts.
static func _step(metres: float, startup: int, total: int) -> PackedFloat32Array:
	var path: PackedFloat32Array = []
	for i: int in total + 1:
		path.append(metres * smoothstep(startup * 0.45, startup + 2.0, float(i)))
	return path


static func _roll_path() -> PackedFloat32Array:
	var path: PackedFloat32Array = []
	for i: int in ROLL_TICKS + 1:
		path.append(ROLL_REACH * ease(minf(i / 26.0, 1.0), 0.55))
	return path


## His weapon, standing in the ground.
static func planted_weapon(who: HeroClass) -> Node3D:
	var stand: Node3D = Node3D.new()
	var weapon: Node3D = who.looks[0].make()
	stand.add_child(weapon)
	var pieces: Array[Node] = weapon.find_children("*", "MeshInstance3D", true, false)
	# of the pair only one is there
	for i: int in range(1, pieces.size()):
		if who.looks[0].mounts.size() > 1:
			(pieces[i] as Node3D).hide()
	# they point to -Z: the blade goes down, and of the scythe it stays up
	var is_scythe: bool = who.id == &"reaper"
	weapon.rotation.x = PI * 0.5 if is_scythe else -PI * 0.5
	weapon.position.y = 0.75 if is_scythe else 1.25
	stand.rotation = Vector3(0.10, 0.5, -0.13)
	return stand


## The heroes have no clips of their own for these.
func _way_clip(clip: StringName) -> StringName:
	return &"dodge" if clip == &"roll" else super(clip)


func _change_state(new_state: State) -> void:
	super(new_state)
	if state != new_state:
		return
	match state:
		State.ATTACK:
			visual.play(_attack.animation, _attack.total_ticks(), 0.10, 1.0, _attack.contact, _attack.startup_ticks + 1)
		State.GUARD:
			visual.play(&"idle", 0, 0.08)
		State.CHASE, State.WAIT:
			_roam()
	if state != State.ATTACK:
		visual.draw_trails(false)


func _show_guard(is_up: bool) -> void:
	super(is_up)
	if not is_up:
		visual.outline(LIGHT)


## One blow calls the next one, while the hero is within reach.
func _attack_tick(delta: float) -> void:
	var blow: AttackData = _attack
	super(delta)
	if state == State.ATTACK:
		visual.draw_trails(_state_ticks > blow.startup_ticks - 6 and _state_ticks <= blow.startup_ticks + blow.active_ticks + 4)
		return
	var index: int = _combo.find(blow)
	if state != State.CHASE or index < 0 or index >= _combo.size() - 1 or player.is_dead() or has_lost_player():
		return
	var far: Vector3 = player.global_position - global_position
	far.y = 0.0
	if far.length() > _combo[index + 1].max_range + 1.3:
		return
	director.claim(self, 1)
	_attack = _combo[index + 1]
	_face(far.normalized(), 1.2)
	_change_state(State.ATTACK)


func _roam() -> void:
	var speed: float = Vector2(velocity.x, velocity.z).length()
	if speed < 0.35:
		visual.play(&"idle", 0, 0.2)
	elif speed < RUNS:
		visual.play(&"walk", 0, 0.2, clampf(speed / Player.WALK_CLIP_SPEED, 0.6, 1.6))
	else:
		visual.play(&"run", 0, 0.2, clampf(speed / Player.RUN_CLIP_SPEED, 0.7, 1.3))
