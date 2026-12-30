extends Node
## Autoload. Two heroes on one computer and one picture: the first plays with the controller, the second with mouse and keyboard.
## Off, nothing here changes the game of one person.

## Metres between the two. Beyond it nobody goes farther away.
const MOST_APART: float = 13.0
## Something threw one of them too far: he comes back at once.
const LOST: float = 21.0
const LOST_BELOW: float = 9.0
## Who keeps pushing to go on for this long calls the other one.
const CALL_TICKS: int = 60
## The one who fell stands up when the other stays near for this long, or when there is nobody left to fight.
const RISE_TICKS: int = 150
const RISE_REACH: float = 2.8
const RISE_SHARE: float = 0.5
## Two against the same enemy: how much more it lasts.
const TOUGHNESS: float = 1.6
const COLORS: Array[Color] = [Color(1.0, 0.78, 0.36), Color(0.42, 0.78, 1.0)]
const PREFIXES: Array[String] = ["p1_", "p2_"]
## Opens the page with what each ability does. The potion of the keyboard leaves the 1 to it.
const GUIDE: StringName = &"duo_guide"
const PLAYER: PackedScene = preload("res://scenes/player/player.tscn")
const MENU: String = "res://scenes/lab/duo_menu.tscn"

## Turned on by the menu of the two.
var is_on: bool = false
var world: StringName = &"start"
var classes: Array[HeroClass] = []
var lead: Player
var partner: Player

var _risen: Dictionary[Player, int] = {}
var _pushed: Dictionary[Player, bool] = {}
var _call_ticks: int = 0
## A new place only answers where its ground is some ticks later.
var _settle_ticks: int = 0


func _ready() -> void:
	classes.assign([Session.CLASSES[0], Session.CLASSES[2]])


## Both are in the world.
func is_here() -> bool:
	return is_on and is_instance_valid(lead) and is_instance_valid(partner) and lead.is_inside_tree() and partner.is_inside_tree()


## Brings the second hero to the world of the first.
func join(p_lead: Player, parent: Node) -> void:
	_make_actions()
	_risen.clear()
	_pushed.clear()
	lead = p_lead
	lead.input.use(PREFIXES[0])
	partner = PLAYER.instantiate()
	partner.name = "Partner"
	partner.own_class = classes[1]
	partner.effects = lead.effects
	partner.camera = lead.camera
	partner.input.use(PREFIXES[1])
	parent.add_child(partner)
	partner.set_armed(lead.is_armed)
	lead.respawned.connect(_on_lead_respawned)
	lead.stance_set.connect(func(armed: bool) -> void: partner.set_armed(armed))
	lead.hushed.connect(func() -> void: partner.hush())
	for i: int in 2:
		_tag(heroes(lead)[i], i)
	parent.add_child(DuoHud.new())
	_on_lead_respawned()


## Who the enemies may choose. Alone, only the one that is given.
func heroes(alone: Player) -> Array[Player]:
	var all: Array[Player] = [alone]
	if is_here():
		all = [lead, partner]
	return all


func number_of(who: Player) -> int:
	return 1 if who == partner else 0


func other_of(who: Player) -> Player:
	return lead if who == partner else partner


## Nobody is standing.
func is_over(alone: Player) -> bool:
	return heroes(alone).all(func(who: Player) -> bool: return who.is_dead())


func toughness() -> float:
	return TOUGHNESS if is_on else 1.0


## The nearest one that stands. The one of now has a small advantage, so that nobody hesitates.
func nearest(where: Vector3, now: Player) -> Player:
	if not is_here():
		return now
	var best: Player = now
	var least: float = INF
	for who: Player in heroes(now):
		if who.is_dead():
			continue
		var far: float = who.global_position.distance_to(where) - (1.5 if who == now else 0.0) + (1000.0 if who.is_unseen() else 0.0)
		if far < least:
			least = far
			best = who
	return best


## One action for each device, so that the hand of one never moves the hero of the other.
func _make_actions() -> void:
	if not InputMap.has_action(GUIDE):
		InputMap.add_action(GUIDE)
		var one: InputEventKey = InputEventKey.new()
		one.physical_keycode = KEY_1
		InputMap.action_add_event(GUIDE, one)
		var left: InputEventJoypadButton = InputEventJoypadButton.new()
		left.button_index = JOY_BUTTON_DPAD_LEFT
		left.device = -1
		InputMap.action_add_event(GUIDE, left)
		var two: InputEventKey = InputEventKey.new()
		two.physical_keycode = KEY_2
		InputMap.add_action(&"p2_potion")
		InputMap.action_add_event(&"p2_potion", two)
	for action: StringName in InputMap.get_actions():
		if action == GUIDE or action.begins_with("ui_") or action.begins_with(PREFIXES[0]) or action.begins_with(PREFIXES[1]):
			continue
		for i: int in 2:
			var own: StringName = StringName(PREFIXES[i] + action)
			if InputMap.has_action(own):
				continue
			InputMap.add_action(own, InputMap.action_get_deadzone(action))
			for event: InputEvent in InputMap.action_get_events(action):
				if (event is InputEventJoypadButton or event is InputEventJoypadMotion) == (i == 0):
					InputMap.action_add_event(own, event)


func _tag(who: Player, number: int) -> void:
	var tag: Label3D = Label3D.new()
	tag.text = "%d" % (number + 1)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.fixed_size = true
	tag.pixel_size = 0.0011
	tag.font_size = 44
	tag.outline_size = 14
	tag.modulate = COLORS[number]
	tag.position.y = 2.45
	who.add_child(tag)
	who.paint_ring(COLORS[number])


# --- where the two are -------------------------------------------------------

func _on_lead_respawned() -> void:
	if not is_here():
		return
	_risen.clear()
	_call_ticks = 0
	partner.respawn(beside(lead))
	_settle_ticks = 4
	_look_alike.call_deferred()


func _look_alike() -> void:
	if is_here():
		partner.visual.rotation.y = lead.visual.rotation.y


## A free place on the ground, at the side of this hero.
func beside(who: Player) -> Vector3:
	var space: PhysicsDirectSpaceState3D = who.get_world_3d().direct_space_state
	for turn: float in [-90.0, 90.0, 180.0, -135.0, 135.0, 0.0]:
		var spot: Vector3 = who.global_position + who.get_facing().rotated(Vector3.UP, deg_to_rad(turn)) * 1.5
		if not HitQuery.is_clear(space, who.global_position, spot):
			continue
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 1.2, spot + Vector3.DOWN * 1.5, HitQuery.WORLD_MASK))
		if not hit.is_empty():
			return hit["position"] + Vector3.UP * 0.06
	return who.global_position + Vector3.UP * 0.05


func bring(who: Player, to: Player) -> void:
	who.appear_at(beside(to), to.get_facing())
	who.camera_slip = Vector3.ZERO
	if who.effects != null:
		who.effects.dust(who.global_position, Vector3.UP, 10)


## At the start of a fight whose ways out are closing.
func gather() -> void:
	if is_here() and lead.global_position.distance_to(partner.global_position) > 2.0:
		bring(partner, lead)


## Takes from a step what would leave the other one out of the picture.
func hold_near(who: Player, step: Vector3) -> Vector3:
	if not is_here() or (who != lead and who != partner):
		return step
	var away: Vector3 = who.global_position - other_of(who).global_position
	away.y = 0.0
	if away.length() < MOST_APART:
		return step
	away = away.normalized()
	var push: float = step.dot(away)
	if push <= 0.0:
		return step
	_pushed[who] = true
	return step - away * push


func _physics_process(_delta: float) -> void:
	if not is_here():
		return
	partner.view_yaw = lead.view_yaw
	partner.has_controls = lead.has_controls
	partner.input.is_peaceful = lead.input.is_peaceful
	if _settle_ticks > 0:
		_settle_ticks -= 1
		if _settle_ticks == 0 and lead.global_position.distance_to(partner.global_position) < 0.8:
			partner.global_position = beside(lead)
			partner.reset_physics_interpolation()
	# a scene has the heroes in its hands
	if not lead.has_controls or not lead.is_physics_processing() or HitStop.is_active():
		return
	_watch_distance()
	_watch_fallen()


func _watch_distance() -> void:
	# hands hold him: he is not taken out of them
	if lead.is_caught() or partner.is_caught():
		_pushed.clear()
		return
	var apart: Vector3 = partner.global_position - lead.global_position
	if apart.y > LOST_BELOW:
		bring(lead, partner)
	elif Vector2(apart.x, apart.z).length() > LOST or apart.y < -LOST_BELOW:
		bring(partner, lead)
	var called: Player = null
	if _pushed.has(lead) != _pushed.has(partner):
		called = partner if _pushed.has(lead) else lead
	_pushed.clear()
	if called == null or called.state == Player.State.ATTACK:
		_call_ticks = maxi(_call_ticks - 2, 0)
		return
	_call_ticks += 1
	if _call_ticks >= CALL_TICKS:
		_call_ticks = 0
		bring(called, other_of(called))


func _watch_fallen() -> void:
	for who: Player in heroes(lead):
		var other: Player = other_of(who)
		if not who.is_dead() or other.is_dead():
			_risen.erase(who)
			continue
		var is_helped: bool = other.global_position.distance_to(who.global_position) < RISE_REACH or get_tree().get_first_node_in_group(&"enemies") == null
		_risen[who] = maxi(_risen.get(who, 0) + (1 if is_helped else -1), 0)
		if _risen[who] >= RISE_TICKS:
			who.rise(RISE_SHARE)


## From 0 to 1, how near he is to stand up again.
func rising(who: Player) -> float:
	return float(_risen.get(who, 0)) / RISE_TICKS


func raise_all() -> void:
	for who: Player in heroes(lead):
		who.rise(1.0)


func leave() -> void:
	get_tree().paused = false
	HitStop.clear()
	Engine.time_scale = 1.0
	Session.is_saving = false
	get_tree().change_scene_to_file(MENU)
