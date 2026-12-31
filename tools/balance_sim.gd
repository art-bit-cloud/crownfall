extends Node
## Measures the balance with the real fight: a bot with the usual gear and an even build of each level, against a pack, a leader and the
## Bispo de Cera of the same level, on his terrace. It never falls: each time that it would, it is counted and the health comes back.
## Usage: godot --headless --fixed-fps 60 --path . -s res://tools/play.gd -- balance_sim [classes: warrior,ninja or all] [levels: 1,10,20,30] [what: pack,leader,bishop] [dodge chance: 0.6]

const REACTION_TICKS: int = 14
const LIMIT: int = 60 * 300
const PACK: Array[PackedScene] = [Arena.THIEF, Arena.THIEF, Arena.EMBER, Arena.ZOMBIE, Arena.MINOTAUR]

var _main: Main
var _hero: Player
var _dodge_chance: float = 0.6
var _seen: Dictionary[int, bool] = {}
var _dodge_at: int = -1
var _dodge_from: Vector3
var _target: Enemy
var _next_target: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var words: PackedStringArray = OS.get_cmdline_user_args().slice(1)
	var asked: String = words[0] if words.size() > 0 else "warrior"
	var levels: PackedStringArray = (words[1] if words.size() > 1 else "1,10,20,30").split(",")
	var kinds: PackedStringArray = (words[2] if words.size() > 2 else "pack,leader,bishop").split(",")
	_dodge_chance = float(words[3]) if words.size() > 3 else 0.6
	seed(7)
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.starts_in_menu = false
	get_tree().root.add_child(_main)
	await _ticks(3)
	_main.start_world()
	await _ticks(120)
	Session.is_saving = false
	Session.reset()
	_main._leave_field()
	_main.enter_bishop()
	_hero = _main.player
	_hero.died.connect(func() -> void: print("it fell for real, the numbers of this fight are wrong"))
	await _ticks(5)
	print("class | level | against | seconds | falls | lives lost | heaviest % of life | potions | attack | health | resist %")
	for one: HeroClass in Session.CLASSES:
		if asked != "all" and not String(one.id) in asked.split(","):
			continue
		for word: String in levels:
			for kind: String in kinds:
				# the bishop is never below twelve
				if kind == "bishop" and int(word) < 12:
					continue
				await _fight(one, int(word), kind)
	get_tree().quit()


func _dress(one: HeroClass, level: int) -> void:
	Session.reset()
	Session.choose(one)
	Session.level = level
	var rarity: int = 0 if level < 6 else (1 if level < 14 else (2 if level < 24 else 3))
	for slot: ItemData.Slot in [ItemData.Slot.WEAPON, ItemData.Slot.HELM, ItemData.Slot.ARMOR, ItemData.Slot.GLOVES] as Array[ItemData.Slot]:
		var data: ItemData = Session.CATALOG.find(&"sword_balanced") if slot == ItemData.Slot.WEAPON else Session.CATALOG.piece(ItemData.ArmorSet.STEEL, slot)
		Session.inventory.equipped[slot] = ItemInstance.new(data, rarity, Formulas.item_power(level, rarity, 1.0, ItemData.SHARE[slot]))
	@warning_ignore("integer_division")
	Session.forge = level / 2
	for i: int in Build.earned(level):
		Session.build.points[i % 4] += 1
	_hero.become(one)
	Session.stats_changed.emit()


func _fight(one: HeroClass, level: int, kind: String) -> void:
	var arena: Arena = _main.arena
	var place: BishopFight = _main.bishop_fight
	arena.clear_enemies()
	place.part = BishopFight.Part.WAIT
	_dress(one, level)
	await _ticks(10)
	_hero.respawn(place.hero_place())
	_hero.set_armed(true)
	_hero.has_controls = true
	_hero.health.least = 1
	_hero.health.setup(Session.get_max_health())
	_hero.mana = _hero.get_max_mana()
	_hero.skill_ticks.fill(0)
	var middle: Vector3 = arena.to_local(place.to_global(Vector3(0.0, 0.05, 0.0)))
	match kind:
		"bishop":
			Session.quest.step = 4 if level < 14 else QuestLine.STEPS.size()
			@warning_ignore("integer_division")
			Session.quest.dark = maxi((level - 14) / QuestLine.DARK_LEVELS, 0)
			place._call_bishop()
		"leader":
			arena.spawn_wild(middle, Arena.OVERSEER, level, MobRank.COMMON)
		_:
			for i: int in PACK.size():
				arena.spawn_wild(middle + Vector3(3.0, 0.0, 0.0).rotated(Vector3.UP, TAU * i / PACK.size()), PACK[i], level, MobRank.COMMON)
	await _ticks(3)
	var ticks: int = 0
	var lost: int = 0
	var worst: int = 0
	var falls: int = 0
	var potions: int = 0
	var before: int = _hero.health.health
	_seen.clear()
	_target = null
	while ticks < LIMIT and _foes().any(func(foe: Enemy) -> bool: return not foe.is_minion or kind != "bishop"):
		_play()
		var had: bool = _hero.potion_ticks == 0
		await get_tree().physics_frame
		get_tree().paused = false
		ticks += 1
		var now: int = _hero.health.health
		lost += maxi(before - now, 0)
		worst = maxi(worst, before - now)
		potions += int(had and _hero.potion_ticks > 0)
		if now <= 1:
			falls += 1
			_hero.health.setup(Session.get_max_health())
			now = _hero.health.health
		before = now
	_release()
	print("%s | %d | %s | %s | %d | %.2f | %d | %d | %d | %d | %d" % [one.id, level, kind, "over 300" if ticks >= LIMIT else "%.1f" % (ticks / 60.0), falls,
			float(lost) / _hero.health.max_health, worst * 100.0 / _hero.health.max_health, potions, Session.get_attack(), _hero.health.max_health, Session.get_resist() * 100.0])
	# the pieces of wax and the last blow
	arena.clear_enemies()
	await _ticks(30)


func _foes() -> Array[Enemy]:
	var all: Array[Enemy] = []
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		if (node as Enemy).is_alive():
			all.append(node)
	return all


## Runs to the nearest one, holds the attack, uses what is ready and answers some of the warnings.
func _play() -> void:
	var tick: int = Engine.get_physics_frames()
	var near: Enemy = null
	for foe: Enemy in _foes():
		var distance: float = foe.global_position.distance_to(_hero.global_position)
		if near == null or distance < near.global_position.distance_to(_hero.global_position):
			near = foe
		var id: int = foe.get_instance_id()
		if foe.state != Enemy.State.ATTACK:
			_seen.erase(id)
		elif not _seen.has(id):
			_seen[id] = true
			var attack: AttackData = foe._attack
			if attack != null and randf() < _dodge_chance and distance < maxf(3.5, attack.radius + 1.0):
				_dodge_at = tick + maxi(REACTION_TICKS, attack.startup_ticks - 12) + randi() % 8
				_dodge_from = foe.global_position
	_release()
	if not _hero.has_lock() and tick % 6 == 0:
		_press(&"lock")
	if not is_instance_valid(_target) or not _target.is_alive() or tick >= _next_target:
		_target = near
		_next_target = tick + 30
	if _target == null:
		return
	var way: Vector3 = _target.global_position - _hero.global_position
	way.y = 0.0
	if tick == _dodge_at:
		way = _hero.global_position - _dodge_from
		_press(&"dodge")
	elif way.length() < 4.0:
		Input.action_press(&"attack")
		if tick % 24 == 0:
			for i: int in 4:
				if _hero.skill_ticks[i] == 0 and _hero.can_pay(i):
					_press(Player.SKILLS[i])
					break
	if _hero.health.health < _hero.health.max_health * 0.45 and tick % 6 == 2:
		_press(&"potion")
	if way.length() > 1.8 or tick == _dodge_at:
		way = way.rotated(Vector3.UP, -_main.camera_rig.get_view_yaw())
		var push: Vector2 = Vector2(way.x, way.z).normalized()
		Input.action_press(&"move_right" if push.x > 0.0 else &"move_left", absf(push.x))
		Input.action_press(&"move_back" if push.y > 0.0 else &"move_forward", absf(push.y))


func _press(action: StringName) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _release() -> void:
	for action: StringName in [&"attack", &"spin", &"skill_2", &"skill_3", &"skill_4", &"dodge", &"potion", &"lock", &"move_left", &"move_right", &"move_forward", &"move_back"]:
		Input.action_release(action)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame
