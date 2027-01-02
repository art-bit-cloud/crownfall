class_name Expedition
extends Node3D
## One way out into the open world: eleven packs, fires that keep the hero and where he spends the points of his levels, a chest in the ruin,
## the small map and the missions of the board. A beaten pack comes back after some minutes, when the hero is far.
## In the game a gate leads back to the square, and so does a fall. In the trial (-- --mundo)
## there is no gate: a fall only sends the hero back to the last fire, and the pack that was left standing is whole again.

## He fell, and there is a square to go back to.
signal fell
## He stood up again without leaving the valley.
signal rose
## The guard of the procession fell: the bells ring before the way opens.
signal bells_rang

const CAMP: Vector2 = WorldFires.FIRES[0]
const CHEST: Vector2 = Vector2(41.5, 868.5)
const FORD: Vector2 = Vector2(14.0, 714.0)
const RUIN: Vector2 = Vector2(40.0, 864.0)
## Where its middle is, how near the hero wakes it, and who is in it. The places come from tools/pack_places.gd: flat, dry, without trunks and
## away from the clearings of the battles. Each part of the valley has its own people (docs/INIMIGOS.md): the fallen soldiers near the gate, the
## Cepos in the thick wood, the Penitentes in the lands of the wax, and who shoots from the slopes.
const PACKS: Array[Array] = [
	[Vector2(-20.0, 790.0), 25.0, [Arena.PENITENT, Arena.THIEF, Arena.THIEF, Arena.EMBER]],
	[Vector2(38.0, 862.0), 21.0, [Arena.MINOTAUR, Arena.PENITENT, Arena.PENITENT, Arena.THIEF]],
	[Vector2(27.0, 529.0), 23.0, [Arena.THIEF, Arena.THIEF, Arena.THIEF]],
	[Vector2(92.0, 559.0), 23.0, [Arena.ZOMBIE, Arena.THIEF, Arena.THIEF]],
	[Vector2(0.0, 614.0), 21.0, [Arena.ZOMBIE, Arena.ZOMBIE, Arena.EMBER]],
	[Vector2(-110.0, 684.0), 23.0, [Arena.OVERSEER, Arena.STUMP, Arena.THIEF, Arena.THIEF]],
	[Vector2(115.0, 516.0), 21.0, [Arena.ZOMBIE, Arena.THIEF, Arena.EMBER]],
	[Vector2(127.0, 879.0), 23.0, [Arena.MINOTAUR, Arena.DEVOURER, Arena.CROSSBOW]],
	[Vector2(-25.0, 901.0), 23.0, [Arena.GUARDIAN, Arena.THIEF, Arena.CROSSBOW, Arena.CROSSBOW]],
	[Vector2(-100.0, 838.0), 23.0, [Arena.CHAINER, Arena.THIEF, Arena.EMBER, Arena.PENITENT]],
	[Vector2(12.0, 742.0), 23.0, [Arena.STUMP, Arena.THIEF, Arena.THIEF]],
]
const LEADERS: Array[PackedScene] = [Arena.OVERSEER, Arena.GUARDIAN, Arena.CHAINER]
const RUIN_PACK: int = 1
const DEEP_PACK: int = 9
## A beaten pack comes back after this long, but never in front of the hero.
const RETURN_SECONDS: float = 300.0
const RETURN_AWAY: float = 90.0
## Around a fire.
const FIRE_ROOM: float = 4.0
## How often the nearest pack of each mission is looked for again.
const LOOK_SECONDS: float = 0.5
const PACK_ROOM: float = 3.0
## Farther than this from its place, a pack gives up.
const PACK_LEAVES: float = 62.0
const CAMP_REACH: float = 6.0
const CHEST_REACH: float = 2.6
const CHEST_COINS: int = 10
const CHEST_GOLD: int = 6
const CHEST_DROPS: DropTable = preload("res://data/loot/chest.tres")
const FALL_SECONDS: float = 2.6
## Behind the hero when he arrives.
const GATE: Vector2 = Vector2(4.0, 489.5)
const GATE_REACH: float = Passage.REACH
## Which packs give their places to each quest of the bishop.
const QUEST_PACKS: Dictionary[StringName, Array] = {&"bells": [4, 5, 0], &"candles": [8], &"wax": [0], &"guard": [9]}
## Who comes when the bell rings: the first contract has nobody of the strong ones, wherever it is.
const BELL_FOES: Array[PackedScene] = [Arena.ZOMBIE, Arena.THIEF, Arena.THIEF]
## No battle this near to the church while it is invaded.
const CHURCH_QUIET: float = 60.0
const PASSAGE: Vector2 = Vector2(-100.0, 846.0)
## The way down opens where the pilgrim was held, and its pack does not come back while it is open.
const CATACOMB_PACK: int = 0
const CATACOMB: Vector2 = Vector2(-20.0, 794.0)
## The fog at the back of the valley: behind it, the haunted wood. It came when the Bispo de Cera fell, and opens for who has this level.
## It stands beside the last fire, and HAUNT_WAY goes from it to the open ground.
const HAUNT: Vector2 = Vector2(36.0, 989.0)
const HAUNT_WAY: Vector2 = Vector2(-0.7071, -0.7071)
## A pack, a battle and the herds may stand at the same time.
const MOST_ACTIVE: int = 19
## No battle this near to the fort while it is taken.
const FORT_QUIET: float = 70.0

## Turned on by the owner of the game on 2026-12-30.
static var has_animals: bool = true

var world: OpenWorld
var map: MiniMap = MiniMap.new()
var list: MissionList = MissionList.new()
var is_at_gate: bool = false
## The fire within reach, or -1.
var fire: int = -1
## He was at the first fire: from the fort he may go back to it.
var has_camped: bool = false
var is_at_passage: bool = false
var is_at_catacomb: bool = false
var is_at_haunt: bool = false
## Null while the Bispo de Cera stands.
var haunt: FogGate
## The way down to the catacombs, while they are what the story asks.
var descent: Passage
var church: Church = Church.new()
## What happens by itself between two contracts, when it has a place or a body in the valley.
var event: QuestSite
## The way to the bishop. Null until his guard falls.
var passage: Passage
## By the pack whose place they took.
var sites: Dictionary[int, QuestSite] = {}
## The last level of the world that was told.
var told_level: int = 0
var beaten: Array[bool] = []
## Who fell at least once in this way out. The chest of the ruin stays free after that.
var cleared: Array[bool] = []
var packs: Array[Array] = []
var herds: Herds = Herds.new()
var battles: Battles = Battles.new()
var errands: MageErrands = MageErrands.new()
var secrets: Secrets = Secrets.new()
var fort: Fort = Fort.new()
## The hero rested at the fort in this way out: there he rises again.
var has_shelter: bool = false
var has_opened: bool = false
var has_rested: bool = false

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _player: Player
var _arena: Arena
var _hud: Hud
var _chest: Node3D
var _safe: Vector2 = OpenWorld.START
var _before: Vector2 = OpenWorld.START
var _fall_left: float = 0.0
var _has_home: bool = false
var _back_in: PackedFloat32Array = []
var _look_in: float = 0.0
var _told: Array[Dictionary] = []


func _init() -> void:
	beaten.resize(PACKS.size())
	cleared.resize(PACKS.size())
	_back_in.resize(PACKS.size())
	_back_in.fill(RETURN_SECONDS)
	for i: int in PACKS.size():
		packs.append([])


func begin(p_world: OpenWorld, player: Player, arena: Arena, hud: Hud, has_home: bool = false) -> void:
	world = p_world
	_has_home = has_home
	_player = player
	_arena = arena
	_hud = hud
	arena.effects.surface_at = world.surface_at
	player.visual.stepped.connect(_on_stepped)
	world.life.splashed.connect(func(where: Vector3, strong: float) -> void: arena.effects.play_at(&"footstep_water", where, lerpf(1.12, 0.94, strong)))
	_chest = (load("res://scenes/props/gothic_chest.tscn") as PackedScene).instantiate()
	add_child(_chest)
	_chest.global_position = world.ground_point(CHEST.x, CHEST.y) + Vector3.DOWN * 0.04
	_chest.rotation.y = PI + 0.2
	(_chest.get_node(^"Mesh") as MeshInstance3D).set_surface_override_material(0, load("res://assets/map/field/day_prop_chest.tres"))
	for place: Vector2 in WorldFires.FIRES:
		var bonfire: Bonfire = Bonfire.new()
		add_child(bonfire)
		bonfire.lay(world, place)
	world.tread(WorldFires.FIRES, 1.9, 3.6)
	add_child(herds)
	if has_animals:
		herds.begin(world, player, arena)
	hud.add_child(map)
	map.follow(player, world)
	for place: Vector2 in WorldFires.FIRES:
		map.add_mark(place, &"MAP_FIRE", MiniMap.Kind.FIRE)
	map.add_mark(RUIN, &"MAP_RUIN", MiniMap.Kind.PLACE)
	map.add_mark(CHEST, &"", MiniMap.Kind.CHEST)
	hud.add_child(list)
	list.follow(player, world)
	if has_home:
		_make_gate()
		map.add_mark(GATE, &"MAP_GATE", MiniMap.Kind.PLACE)
	Session.missions_changed.connect(_tell_missions)
	told_level = WorldLevel.now()
	Session.leveled_up.connect(_on_leveled_up)
	add_child(church)
	church.stand(world)
	map.add_mark(Church.AT, &"MAP_CHURCH", MiniMap.Kind.PLACE)
	# a match of before the events may have a contract that waits for its prize
	if Session.quest.calls_event():
		Session.claim_quest()
	_place_quest()
	_place_fog()
	arena.most = MOST_ACTIVE
	arena.enemy_fell.connect(_on_enemy_fell)
	add_child(battles)
	battles.begin(world, player, arena, map)
	battles.won_with_hero.connect(Session.note_mission.bind(&"battle"))
	herds.battles = battles
	add_child(errands)
	errands.changed.connect(_tell_missions)
	errands.begin(world, player, arena, hud, battles)
	add_child(secrets)
	secrets.begin(world, player, arena, hud, battles)
	fort.settle(world, player, arena, hud, FortPlan.AT)
	fort.freed.connect(_on_fort_freed)
	add_child(fort)
	if fort.state == Fort.State.FREE:
		map.add_mark(FortPlan.AT, &"MAP_FORT", MiniMap.Kind.FIRE)
	else:
		battles.quiet = Vector3(FortPlan.AT.x, FortPlan.AT.y, FORT_QUIET)
	_tell_missions()


func _exit_tree() -> void:
	# the next place may have said its own number already
	if is_instance_valid(_arena) and _arena.most == MOST_ACTIVE:
		_arena.most = Arena.MAX_ACTIVE
	map.queue_free()
	list.queue_free()
	if is_at_gate or is_at_passage or is_at_catacomb or is_at_haunt or fire >= 0 or fort.near != &"":
		_hud.show_near(&"", false)
	if _player != null and _player.visual.stepped.is_connected(_on_stepped):
		_player.visual.stepped.disconnect(_on_stepped)


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	if _player.is_dead():
		_fall_left = FALL_SECONDS if _fall_left <= 0.0 else _fall_left - delta
		if _fall_left <= 0.0 and _has_home and not has_shelter:
			set_physics_process(false)
			fell.emit()
		elif _fall_left <= 0.0:
			_stand_up()
		return
	var here: Vector3 = world.to_local(_player.global_position)
	var at: Vector2 = Vector2(here.x, here.z)
	var kept: Vector2 = OpenWorld.keep_in(at, _before)
	if kept != at:
		_player.global_position = world.to_global(Vector3(kept.x, here.y, kept.y))
		at = kept
	# whoever ends below the ground comes back to it
	var ground: float = world.height(at.x, at.y)
	if here.y < ground - 3.0:
		_player.global_position = world.ground_point(at.x, at.y) + Vector3.UP * 0.3
	_before = at
	var by: int = WorldFires.near(at, CAMP_REACH)
	if by != fire:
		fire = by
		_hud.show_near(&"WORLD_REST" if fire >= 0 else &"", true)
		if fire >= 0:
			_reach_fire()
	if not has_opened and cleared[RUIN_PACK] and at.distance_to(CHEST) < CHEST_REACH:
		_open_chest()
	if _has_home and is_at_gate != (at.distance_to(GATE) < GATE_REACH):
		is_at_gate = not is_at_gate
		_hud.show_near(&"WORLD_GATE" if is_at_gate else &"", true)
	if passage != null and is_at_passage != (at.distance_to(PASSAGE) < GATE_REACH):
		is_at_passage = not is_at_passage
		_hud.show_near(&"BISHOP_GATE" if is_at_passage else &"", true)
	if descent != null and is_at_catacomb != (at.distance_to(CATACOMB) < GATE_REACH):
		is_at_catacomb = not is_at_catacomb
		_hud.show_near(&"CATACOMB_GATE" if is_at_catacomb else &"", true)
	if haunt != null and is_at_haunt != (at.distance_to(HAUNT) < FogGate.REACH):
		is_at_haunt = not is_at_haunt
		_hud.show_near(&"HAUNT_GATE" if is_at_haunt and haunt.is_open else &"", true)
		if is_at_haunt and not haunt.is_open:
			_hud.say_text(tr(&"HAUNT_CLOSED") % HauntWalk.LEVEL, 4.0)
	_watch_packs(at, delta)
	_watch_fort(at)
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_SECONDS
		if missions() != _told:
			_tell_missions()


## The last fire that he came to is where he stands up again.
func _reach_fire() -> void:
	var safe: Vector2 = WorldFires.FIRES[fire] + Vector2(2.6, 1.6)
	if safe == _safe:
		return
	has_rested = true
	has_shelter = true
	has_camped = has_camped or fire == 0
	_make_safe(safe)
	_arena.effects.play(&"ui_confirm")
	_hud.say_place(&"MAP_FIRE")


## There he stands up again, and there a saved match goes on.
func _make_safe(at: Vector2) -> void:
	if at == _safe and Session.campaign.rest_at == at:
		return
	_safe = at
	if _has_home:
		Session.campaign.rest_at = at
		Session.save_now()


## Whether a saved match may go on from this place: beside a fire, or in the fort that he freed.
static func is_safe(at: Vector2) -> bool:
	if not at.is_finite():
		return false
	return WorldFires.near(at, FIRE_ROOM) >= 0 or (Session.forts.has(Fort.ID) and at.distance_to(FortPlan.spot(Fort.RISE_AT)) < 1.0)


## The match goes on from where he rested.
func wake_at(at: Vector2) -> void:
	has_rested = true
	has_shelter = true
	has_camped = at.distance_to(WorldFires.FIRES[0]) < FIRE_ROOM
	_safe = at
	arrive(at)


## Health and flasks come back, and the match is kept.
func rest() -> void:
	_player.health.heal(_player.health.max_health)
	_player.flask_ticks.fill(0)
	_arena.effects.play(&"potion")
	Session.save_now()


func _watch_fort(at: Vector2) -> void:
	# the hero who saves the church hears of the fort later
	if event is ChurchSite and event.is_awake and at.distance_to(FortPlan.AT) > Fort.WAKES + 4.0:
		return
	var before: StringName = fort.near
	fort.watch(at.distance_to(FortPlan.AT))
	if fort.near != before:
		_hud.show_near(fort.near, true)
	if fort.is_resting:
		has_shelter = true
		_make_safe(FortPlan.spot(Fort.RISE_AT))


## The hero came here behind the curtain.
func arrive(at: Vector2) -> void:
	_before = at


func _on_fort_freed() -> void:
	battles.quiet = Vector3.ZERO
	map.add_mark(FortPlan.AT, &"MAP_FORT", MiniMap.Kind.FIRE)
	_tell_missions()


## The places of the valley where he may go from the fire of the fort: [name, place].
func ways() -> Array[Array]:
	var all: Array[Array] = [[&"TRAVEL_GATE", OpenWorld.START]]
	if has_camped:
		all.append([&"TRAVEL_CAMP", CAMP + Vector2(2.6, 1.6)])
	return all


## The missions of the board as the small map shows them: the text, where the nearest place for it is (INF: nowhere now), and if it is done.
func missions() -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	if not Session.quest.is_over():
		all.append(_told_quest())
	elif StoryGoal.beyond() != "":
		all.append({"text": StoryGoal.beyond(), "at": GATE if _has_home and Session.campaign.hears_circus() else Vector2.INF, "is_done": false, "is_quest": true})
	for id: StringName in Session.missions.open:
		var need: int = Missions.ALL[id]["need"]
		var text: String = tr(Missions.ALL[id]["title"])
		if need > 1:
			text += "  %d/%d" % [Session.missions.done.get(id, 0), need]
		var is_done: bool = Session.missions.is_done(id)
		all.append({"text": text, "at": Vector2.INF if is_done else _place_of(id), "is_done": is_done})
	if _has_home and (Session.missions.any_done() or Session.quest.is_done()):
		all.append({"text": tr(&"MISSION_HOME"), "at": GATE, "is_done": false})
	for one: Dictionary in errands.missions():
		all.append({"text": tr(one["title"]), "at": one["at"], "is_done": one["is_done"]})
	# this one can wait for another day
	if fort.state != Fort.State.FREE:
		all.append({"title": &"MISSION_FORT", "text": tr(&"MISSION_FORT"), "at": FortPlan.AT, "is_done": false})
	return all


## The hero went up, and the world with him. Who was already standing stays as he was: for a moment the hero is above them.
func _on_leveled_up(_level: int) -> void:
	var was_closed: bool = haunt != null and not haunt.is_open
	_place_fog()
	if was_closed and haunt.is_open:
		told_level = WorldLevel.now()
		_hud.say_text(tr(&"HAUNT_OPENED"), 5.0)
		return
	if WorldLevel.now() > told_level:
		told_level = WorldLevel.now()
		_hud.say_text(tr(&"WORLD_ROSE") % told_level, 3.4)


func _told_quest() -> Dictionary:
	var quest: QuestLine = Session.quest
	var step: Dictionary = quest.now()
	var text: String = tr(step["title"])
	var at: Vector2 = Vector2.INF
	if step["need"] > 1:
		text += "  %d/%d" % [quest.done, step["need"]]
	if passage != null and not quest.is_done():
		at = PASSAGE
	if descent != null:
		at = CATACOMB
	if event != null:
		text += "  " + event.words() if event.words() != "" else ""
		if event is ChurchSite:
			at = Church.AT
		elif event is HunterSite and not HunterSite.is_deep(_before):
			# he waits farther on
			at = FORD
	for index: int in sites:
		var words: String = sites[index].words()
		if words != "":
			text += "  " + words
		var home: Vector2 = PACKS[index][0]
		if at == Vector2.INF or _before.distance_squared_to(home) < _before.distance_squared_to(at):
			at = home
	return {"text": text, "at": at, "is_done": quest.is_done(), "is_quest": true}


func _place_of(id: StringName) -> Vector2:
	match id:
		&"packs", &"slay":
			return _nearest(range(PACKS.size()))
		&"leader":
			return _nearest(range(PACKS.size()).filter(func(i: int) -> bool: return is_led(i) and not sites.get(i) is QuestBellSite))
		&"ruin":
			return _nearest([RUIN_PACK])
		&"battle":
			return battles.place if battles.state in [Battles.State.FAR, Battles.State.AWAKE] else Vector2.INF
		&"deep":
			return _nearest([DEEP_PACK])
		&"chest":
			return Vector2.INF if has_opened else CHEST
	return Vector2.INF


func _nearest(among: Array) -> Vector2:
	var best: Vector2 = Vector2.INF
	for i: int in among:
		if not beaten[i] and not (i == CATACOMB_PACK and descent != null) and (best == Vector2.INF or _before.distance_squared_to(PACKS[i][0]) < _before.distance_squared_to(best)):
			best = PACKS[i][0]
	return best


static func is_led(index: int) -> bool:
	return PACKS[index][2].any(func(scene: PackedScene) -> bool: return scene in LEADERS)


func _tell_missions() -> void:
	_told = missions()
	list.show_all(_told, StoryGoal.chapter())
	map.goals.clear()
	for mission: Dictionary in _told:
		if mission["at"] != Vector2.INF and not mission["at"] in map.goals:
			map.goals.append(mission["at"])


## The gate of the square, seen from this side.
func _make_gate() -> void:
	var gate: Passage = Passage.new()
	add_child(gate)
	gate.global_position = world.ground_point(GATE.x, GATE.y)


## The places of the quest of the bishop that is on the board. Each one takes the place of a pack until it is beaten.
func _place_quest() -> void:
	var id: StringName = &"" if Session.quest.is_done() else Session.quest.id()
	for index: int in QUEST_PACKS.get(id, []):
		var site: QuestSite
		match id:
			&"bells":
				site = QuestBellSite.new()
				(site as QuestBellSite).pack = BELL_FOES if is_led(index) else PACKS[index][2]
			&"candles":
				site = CandleSite.new()
			&"wax":
				site = PilgrimSite.new()
			_:
				site = GuardSite.new()
		sites[index] = site
		add_child(site)
		site.global_position = world.ground_point(PACKS[index][0].x, PACKS[index][0].y)
		site.begin(_player, _arena, _hud)
		site.finished.connect(_on_quest_done.bind(index, id))
	_open_passage()
	_place_event()


## What came after the last contract.
func _place_event() -> void:
	if event != null:
		event.queue_free()
		event = null
	if descent != null:
		descent.queue_free()
		descent = null
	church.show_state(Church.state_now())
	battles.story = Vector3(Church.AT.x, Church.AT.y, CHURCH_QUIET) if Session.quest.id() == &"church" and not Session.quest.is_done() else Vector3.ZERO
	if Session.quest.is_done():
		return
	match Session.quest.id():
		&"church":
			event = ChurchSite.new()
			(event as ChurchSite).church = church
		&"inquisitor":
			event = HunterSite.new()
			(event as HunterSite).world = world
		&"catacomb":
			descent = Passage.new(QuestSite.AMBER)
			add_child(descent)
			descent.global_position = world.ground_point(CATACOMB.x, CATACOMB.y)
			descent.rotation.y = PI
			return
		_:
			return
	add_child(event)
	event.global_position = church.yard()
	event.begin(_player, _arena, _hud)
	event.finished.connect(_on_event_done)


func _on_event_done() -> void:
	Session.note_quest(Session.quest.id())
	Session.save_now()
	event.queue_free()
	event = null
	battles.story = Vector3.ZERO
	church.show_state(Church.state_now())
	_arena.effects.play(&"wave_clear")
	_hud.say_text(tr(&"EVENT_DONE"), 4.5)
	_tell_missions()


func _on_quest_done(index: int, id: StringName) -> void:
	sites.erase(index)
	_beat(index, id != &"bells")
	Session.note_quest(id)
	if Session.quest.is_done():
		# what was still waiting for him goes back to be a common pack
		for other: int in sites:
			sites[other].queue_free()
		sites.clear()
		told_level = WorldLevel.now()
		if Session.quest.calls_event():
			_call_event()
		else:
			_hud.say_place(StringName(tr(&"QUEST_DONE_LEVEL") % told_level))
	_open_passage()
	if id == &"guard" and Session.quest.is_done():
		bells_rang.emit()
	_tell_missions()


## The contract is paid here, and the valley answers at once.
func _call_event() -> void:
	var prize: Dictionary = Session.claim_quest()
	_place_event()
	_arena.effects.play(&"coin_pile")
	_hud.say_text(tr(&"%s_CALL" % Session.quest.now()["title"]), 6.0)
	_hud.say_notice(tr(&"CONTRACT_PAID") % [prize["gold"], prize["xp"]])
	if descent != null:
		_arena.effects.quake(descent.global_position, 2.6, &"gate_open", QuestSite.AMBER)


## The way to the haunted wood. Who has not the level yet may see it, and hears which one it asks.
func _place_fog() -> void:
	if haunt == null and Session.campaign.has_fallen(Campaign.BISHOP):
		haunt = FogGate.new()
		add_child(haunt)
		haunt.global_position = world.ground_point(HAUNT.x, HAUNT.y)
		haunt.rotation.y = atan2(HAUNT_WAY.x, HAUNT_WAY.y)
		map.add_mark(HAUNT, &"MAP_HAUNT", MiniMap.Kind.PLACE)
	if haunt != null and haunt.is_open != (Session.level >= HauntWalk.LEVEL):
		haunt.open(Session.level >= HauntWalk.LEVEL)


## The guard fell: behind him is the way to the bishop.
func _open_passage() -> void:
	var quest: QuestLine = Session.quest
	if passage != null or not (quest.id() == &"bishop" and not quest.is_done() or quest.id() == &"guard" and quest.is_done()):
		return
	passage = Passage.new(QuestSite.AMBER)
	add_child(passage)
	passage.global_position = world.ground_point(PASSAGE.x, PASSAGE.y)
	map.add_mark(PASSAGE, &"MAP_BISHOP", MiniMap.Kind.PLACE)
	_arena.effects.play_at(&"gate_open", passage.global_position)


func _watch_packs(at: Vector2, delta: float) -> void:
	herds.taken.clear()
	for i: int in PACKS.size():
		if not beaten[i]:
			herds.taken.append(PACKS[i][0])
	for i: int in PACKS.size():
		if sites.has(i) or i == CATACOMB_PACK and descent != null:
			continue
		var home: Vector2 = PACKS[i][0]
		if beaten[i]:
			_back_in[i] -= delta
			if _back_in[i] <= 0.0 and at.distance_to(home) > RETURN_AWAY:
				beaten[i] = false
				packs[i] = []
			continue
		if packs[i].is_empty():
			if not _arena.is_rising(packs[i]) and at.distance_to(home) < float(PACKS[i][1]):
				_raise(i)
		elif not _arena.is_rising(packs[i]) and packs[i].all(func(enemy: Variant) -> bool: return not is_instance_valid(enemy) or not (enemy as Enemy).is_alive()):
			_beat(i)
			secrets.smell(world.ground_point(home.x, home.y))
		elif at.distance_to(home) > PACK_LEAVES:
			_send_away(i)


## Of the fighters of a battle, only the ones that he brought down himself count for him. The animals are not enemies.
func _on_enemy_fell(enemy: Enemy, share: float) -> void:
	if share >= Arena.ORB_SHARE and not enemy is Animal:
		Session.note_mission(&"slay")


## has_leader: nobody strong comes to the bells.
func _beat(index: int, has_leader: bool = true) -> void:
	beaten[index] = true
	_back_in[index] = RETURN_SECONDS
	_arena.effects.play(&"wave_clear")
	cleared[index] = true
	Session.note_mission(&"packs")
	if has_leader and is_led(index):
		Session.note_mission(&"leader")
	if index == RUIN_PACK:
		Session.note_mission(&"ruin")
	elif index == DEEP_PACK:
		Session.note_mission(&"deep")
	_tell_missions()


func _raise(index: int) -> void:
	var scenes: Array = PACKS[index][2]
	var places: PackedVector3Array = []
	var levels: PackedInt32Array = []
	var ranks: PackedInt32Array = []
	for i: int in scenes.size():
		var place: Vector2 = PACKS[index][0] + Vector2(PACK_ROOM, 0.0).rotated(TAU * i / scenes.size() + 0.4)
		places.append(_arena.to_local(world.ground_point(place.x, place.y)) + Vector3.UP * 0.05)
		levels.append(WorldAreas.roll_level(place, _rng, Session.quest.raised(), Session.level))
		ranks.append(MobRank.roll(_rng))
	_arena.raise_wild_pack(packs[index], scenes, places, levels, ranks)


## The same as after a fall: who was left standing comes back whole when the hero does.
func _send_away(index: int) -> void:
	_arena.forget_pack(packs[index])
	for enemy: Variant in packs[index]:
		if is_instance_valid(enemy):
			(enemy as Enemy).queue_free()
	packs[index] = []


func _stand_up() -> void:
	herds.gather()
	errands.gather()
	secrets.gather()
	fort.gather()
	battles.gather()
	_arena.clear_enemies()
	for index: int in sites:
		sites[index].rest()
	if event != null:
		event.rest()
	for i: int in packs.size():
		packs[i] = []
	world.prepare(_safe)
	_player.respawn(world.ground_point(_safe.x, _safe.y) + Vector3.UP * 0.05)
	_before = _safe
	rose.emit()


func _open_chest() -> void:
	has_opened = true
	map.drop_mark(CHEST)
	Session.note_mission(&"chest")
	_tell_missions()
	var where: Vector3 = _chest.global_position + Vector3.UP * 0.1
	_arena.effects.play_at(&"inventory_open", where)
	for i: int in CHEST_COINS:
		_arena.drop(Pickup.Kind.GOLD, where, WorldLevel.gold(CHEST_GOLD))
	for item: ItemInstance in Session.roll_drops(CHEST_DROPS):
		_arena.drop(Pickup.Kind.ITEM, where, 0, item)


func _on_stepped(is_running: bool) -> void:
	_arena.effects.play_at(StringName("footstep_%s" % world.surface_at(_player.global_position)), _player.global_position, 1.0 if is_running else 0.92)
