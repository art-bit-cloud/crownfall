class_name AllyHero
extends Player
## A second hero for the tests of the group: it stays near, gets the buffs and opens a breach from time to time. The rules are the
## ones of any hero. Only who gives the orders is different.

const SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const OPEN_EVERY: int = 480
const SEEK: float = 11.0
const RISE_TICKS: int = 240

## The one it follows.
var friend: Player
var kind: HeroClass
## Off, it only stands by.
var opens: bool = true
## It also strikes whoever is near the friend, with the common blows.
var strikes: bool = false

var _orders: AllyInput = AllyInput.new()
var _wait: int = 200
var _prey: Enemy
## Somebody asked for a breach now.
var _is_told: bool = false
var _fallen: int = 0


## A hero of this class, with the body and the nodes of the scene of the player.
static func make(p_kind: HeroClass, p_friend: Player, p_effects: Effects) -> AllyHero:
	var body: Node = SCENE.instantiate()
	body.set_script(load("res://scenes/group/ally_hero.gd"))
	var ally: AllyHero = body as AllyHero
	ally.name = "Ally"
	ally.kind = p_kind
	ally.hero = Session.CLASSES[0]
	ally.friend = p_friend
	ally.effects = p_effects
	ally.input = ally._orders
	# The inventory is of the one who plays.
	ally.gear.works = false
	return ally


func open_now() -> void:
	_wait = 0
	_is_told = true


func _physics_process(delta: float) -> void:
	if not HitStop.is_active():
		_think()
	super(delta)
	if not HitStop.is_active():
		_orders.forget()


func _think() -> void:
	_orders.wanted_way = Vector2.ZERO
	if is_dead():
		_fallen += 1
		if _fallen > RISE_TICKS:
			_fallen = 0
			respawn(global_position)
		return
	_fallen = 0
	_wait = maxi(_wait - 1, 0)
	if state != State.MOVE:
		return
	if _wait == 0 and (opens or _is_told):
		_hunt()
		return
	if strikes and _fight():
		return
	# By the side of the friend, a little behind, and out of the way of his blows.
	var ahead: Vector3 = friend.get_facing()
	var place: Vector3 = friend.global_position + ahead.cross(Vector3.UP) * 3.2 - ahead * 0.6
	_walk(place, 0.9 if friend.velocity.length() > 1.0 else 1.6)


func _hunt() -> void:
	if _prey == null or not is_instance_valid(_prey) or not _prey.is_alive() or _prey.breach.is_open():
		_prey = _pick()
		if _prey == null:
			_wait = 30
			return
	var index: int = _opener()
	var near: float = maxf(hero.skills()[index].aim_range * 0.6, 2.6)
	if not _walk(_prey.global_position, near) or skill_ticks[index] > 0:
		return
	_orders.ask(SKILLS[index])
	_wait = OPEN_EVERY
	_is_told = false
	_prey = null


## False when there is nobody.
func _fight() -> bool:
	var near: Enemy = null
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy.is_alive() and enemy.global_position.distance_to(friend.global_position) < SEEK and (near == null or enemy.global_position.distance_to(global_position) < near.global_position.distance_to(global_position)):
			near = enemy
	if near == null:
		return false
	if _walk(near.global_position, 1.7 + near.hurtbox.body_radius) and _state_ticks % 10 == 0:
		_orders.ask(&"attack")
	return true


## The nearest to the friend that accepts a breach.
func _pick() -> Enemy:
	var best: Enemy = null
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy.breach.is_open() or enemy.breach.rest_ticks > 0 or enemy.global_position.distance_to(global_position) > SEEK:
			continue
		if best == null or enemy.global_position.distance_to(friend.global_position) < best.global_position.distance_to(friend.global_position):
			best = enemy
	return best


func _opener() -> int:
	for i: int in hero.skills().size():
		if hero.skills()[i].breach == AttackData.BreachUse.OPENS:
			return i
	return 0


## True when it is there.
func _walk(goal: Vector3, near: float) -> bool:
	var way: Vector3 = goal - global_position
	way.y = 0.0
	if way.length() <= near:
		return true
	var push: Vector3 = way.normalized().rotated(Vector3.UP, -view_yaw) * clampf((way.length() - near) * 0.8, 0.3, 1.0)
	_orders.wanted_way = Vector2(push.x, push.z)
	return false


## The pause, the shake and the heart are of the screen of the friend.
func _feel(_impact: Impact) -> void:
	pass


func _on_health_changed(_now: int, _maximum: int) -> void:
	pass


## The class does not come from the match of this computer.
func _on_stats_changed() -> void:
	health.set_max(Session.get_max_health())
	become(kind)


func _dress() -> void:
	effects.invite([kind.id])
	show_sheet(Session.sheet(kind))


func _on_leveled_up(_level: int) -> void:
	pass


func _update_ring(_direction: Vector3) -> void:
	_ring.visible = false
	_marker.visible = false
