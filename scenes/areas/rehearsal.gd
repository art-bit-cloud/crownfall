class_name Rehearsal
extends RefCounted
## Shows once, behind the curtain, what a place will show: the graphics card prepares each picture here and not in the middle of a fight.
## Without it, a computer that never opened the game stops for whole seconds at the first pack and a little at each new blow.
## Nobody fights, falls or drops anything.

const HUNT: Array[PackedScene] = [Arena.THIEF, Arena.EMBER, Arena.ZOMBIE, Arena.MINOTAUR, Arena.DEVOURER, Arena.OVERSEER, Arena.CHAINER, Arena.GUARDIAN, Arena.KING]
const FRAMES: int = 2
const CARD_SECONDS: float = 0.5
## Of the scenery, in each picture.
const PARTS: int = 12
## What the hero does, so that his own blows and abilities are ready too. Faster than in the game, and only once in each computer.
const MOVES: Array[StringName] = [&"attack", &"attack", &"attack", &"spin", &"skill_2", &"skill_3", &"skill_4", &"potion", &"dodge"]
const HASTE: float = 3.0
## Ticks of the game that a move and the last rites may take.
const MOVE_LIMIT: int = 200
const REST_LIMIT: int = 240
const BUFFS: Array[BuffData] = [preload("res://data/buffs/guard.tres"), preload("res://data/buffs/might.tres"), preload("res://data/buffs/haste.tres"), preload("res://data/buffs/mend.tres")]
const FILE: String = "user://prepared.cfg"

## Each place has its own light, and the open field its own smoothing, so what was prepared for one is not ready for the other.
static var _done: Dictionary[StringName, bool] = {}
## Told how much of the place is ready, from 0 to 1, for the line on the curtain.
static var told: Callable


## In place of the person: asks for one thing, once.
class Rehearsed extends HeroInput:
	var next: StringName = &""

	func way() -> Vector2:
		return Vector2.ZERO

	func holds(_action: StringName) -> bool:
		return false

	func asks(action: StringName) -> bool:
		if action != next:
			return false
		next = &""
		return true

	func side_push() -> float:
		return 0.0


## land: the place itself, which appears part by part. With everything in the first picture, a weak computer looks dead for many seconds.
static func play(arena: Arena, place: StringName, troop: Array[PackedScene], land: Node3D = null) -> void:
	if DisplayServer.get_name() == "headless":
		return
	# Another class, another smoothing: other pictures.
	var key: StringName = StringName("%s %s %d" % [place, arena.player.hero.id, arena.get_viewport().msaa_3d])
	if _done.has(key):
		return
	_done[key] = true
	var tree: SceneTree = arena.get_tree()
	await unveil(land, tree, 0.35)
	# the camera takes its new place first
	await _draw(tree)
	await _show_shadow(arena.player, tree)
	# a tool or a test room may come here without the title
	await PaintAlbum.open(arena, func(share: float) -> void: _tell(0.35 + 0.1 * share))
	_tell(0.45)
	# where nobody fights, the place is enough
	if troop.is_empty():
		return
	var eye: Camera3D = arena.get_viewport().get_camera_3d()
	if eye == null:
		return
	var ahead: Vector3 = -eye.global_basis.z
	ahead = Vector3(ahead.x, 0.0, ahead.z).normalized()
	var where: Vector3 = arena.player.global_position + ahead * 1.5
	var sounds: int = AudioServer.get_bus_index(&"SFX")
	var was_mute: bool = AudioServer.is_bus_mute(sounds)
	AudioServer.set_bus_mute(sounds, true)
	# No pack wakes up while nobody can see.
	var spawns: bool = arena.spawns_waves
	arena.spawns_waves = false
	var props: Node3D = Node3D.new()
	arena.effects.add_child(props)
	props.global_position = where
	for number: int in troop.size():
		var scene: PackedScene = troop[number]
		_tell(lerpf(0.45, 0.8, float(number) / troop.size()))
		var enemy: Enemy = scene.instantiate()
		enemy.setup(arena.player, arena.director, arena.effects, 1.0, 0.0)
		enemy.position = arena.to_local(where)
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
		arena.add_child(enemy)
		enemy.remove_from_group(&"enemies")
		enemy.visual.position.y = 0.0
		if scene == Arena.CYCLOPS:
			_show_boulder(enemy)
		if scene == Arena.ZOMBIE:
			enemy.state = Enemy.State.ATTACK
			arena.effects.spew(enemy, 2.0, 20)
		if scene == Arena.PENITENT:
			enemy.state = Enemy.State.ATTACK
			arena.effects.spew(enemy, 2.0, 20, Penitent.WAX, Penitent.WAX_LIGHT, Penitent.WAX_WET, true)
		await _draw(tree)
		enemy.visual.outline(Enemy.GUARD_LIGHT)
		enemy.breach.opened.emit(true)
		await _draw(tree)
		enemy.breach.closed.emit(false, null)
		if scene == troop[0]:
			_show_warnings(arena.effects, enemy, props)
		enemy.visual.flash(Color.WHITE)
		await _draw(tree)
		var end: DeathDissolve = DeathDissolve.new(enemy.visual)
		end.at(0.4)
		end.thin(0.4)
		await _draw(tree)
		enemy.queue_free()
	if Arena.MAGE in troop:
		_show_smoke(arena, where, props)
	if Arena.DRAGON in troop:
		_show_fire(where, props)
	if place in [&"bishop", &"catacomb"] or place == &"world" and (Arena.PENITENT in troop or not Session.quest.is_over()):
		_show_wax(arena, props)
	if Arena.STUMP in troop:
		props.add_child(RootLine.SPIKE.instantiate())
	if Arena.CROSSBOW in troop:
		var bolt: BoltShot = BoltShot.new()
		bolt.setup(arena.player, arena.effects, Vector3.FORWARD, preload("res://data/attacks/crossbow_shot.tres"), 0)
		bolt.process_mode = Node.PROCESS_MODE_DISABLED
		props.add_child(bolt)
		bolt.remove_from_group(&"shots")
	if Arena.FALLEN in troop:
		_show_secrets(arena, where, props)
	if place == &"circus_tent":
		_show_tricks(props)
	_tell(0.8)
	_show_effects(arena, where)
	_show_loot(arena, props)
	_show_wings(props)
	arena.player.visual.flash(Color.WHITE)
	await _show_buffs(arena.player, tree)
	for i: int in 12:
		await _draw(tree)
	props.queue_free()
	_tell(0.85)
	if not _is_known(key):
		await _show_moves(arena, tree)
		_know(key)
	arena.effects.scars.clear()
	AudioServer.set_bus_mute(sounds, was_mute)
	arena.spawns_waves = spawns
	_tell(1.0)


static func _tell(share: float) -> void:
	if told.is_valid():
		told.call(share)


## The body made of shadow of this class, even when it is not worn: it can be put on in any place, from the inventory.
static func _show_shadow(player: Player, tree: SceneTree) -> void:
	for skin: GearSkin in GearSkin.of(player.hero, ItemData.Slot.ARMOR):
		if not skin.is_shadow():
			continue
		var sheet: HeroSheet = Session.sheet()
		sheet.put_on(ItemData.Slot.ARMOR, skin)
		player.visual.show_sheet(sheet, player.hero)
		for i: int in 3:
			await _draw(tree)
		player.show_sheet(Session.sheet())


## The stone that he tears from the ground. It goes away with him.
static func _show_boulder(enemy: Enemy) -> void:
	for attack: AttackData in enemy.data.attacks:
		if attack.animation == Cyclops.ROCK:
			enemy.state = Enemy.State.ATTACK
			enemy.effects.add_child(Boulder.new(enemy, attack))
			return


## The smoke of the mages, and what their errand leaves in the world: the herb, the coal and what they roll, before and after the fire.
static func _show_smoke(arena: Arena, where: Vector3, props: Node3D) -> void:
	SmokeCloud.puff(arena.effects, where + Vector3.UP, 6, 1.0)
	SmokeCloud.leave(arena.effects, where, 1.5, 20, 0)
	SmokeSnare.close(arena.effects, props, 30)
	for part: Node3D in [SmokeLook.ember(0.17), SmokeLook.wisp(8, 0.6, 0.6, 0.4), SmokeLook.ring(0.3, 0.075), MageErrands.make_joint(false), MageErrands.make_joint(true), (load(MageErrands.HERB) as PackedScene).instantiate()]:
		props.add_child(part)
		part.position.y = 0.8


## What the dragon breathes, and what stays burning where it falls (DragonFire).
static func _show_fire(where: Vector3, props: Node3D) -> void:
	for part: Node3D in [Vfx.flames(40, 0.4, 1.9, 1.0), Vfx.flames(14, 0.7, 0.95, 0.7), Vfx.smoke(12, 1.3, 2.2, Color(0.09, 0.08, 0.08, 0.4))]:
		props.add_child(part)
		part.global_position = where + Vector3.UP * 0.5


## What the quests of the bishop leave in the wood, and he himself in his valley. Nothing here hurts or holds the hero.
static func _show_wax(arena: Arena, props: Node3D) -> void:
	var source: WaxSource = WaxSource.new()
	source.effects = arena.effects
	props.add_child(source)
	var candle: WaxCandle = QuestSite.CANDLE.instantiate()
	candle.setup(arena.player, arena.director, arena.effects, 1.0, 0.0)
	candle.process_mode = Node.PROCESS_MODE_DISABLED
	props.add_child(candle)
	candle.remove_from_group(&"enemies")
	candle.visual.position.y = 0.0
	var pool: WaxPool = WaxPool.new()
	pool.setup(source, 1.0, 60, 0)
	pool.process_mode = Node.PROCESS_MODE_DISABLED
	props.add_child(pool)
	# the crust of wax over a body, and a fire at the foot of the church
	var praying: Node3D = PilgrimSite.PILGRIM.instantiate()
	HunterSite.wax(praying)
	props.add_child(praying)
	var blaze: ChurchSite.Blaze = ChurchSite.Blaze.new()
	props.add_child(blaze)
	blaze.burn(true)
	props.add_child(WickFlame.new(0.3))
	for scene: PackedScene in [QuestSite.STAFF, QuestSite.BELL, WaxHand.HAND]:
		props.add_child(scene.instantiate())


## What the king of the circus throws, and what he comes out of.
static func _show_tricks(props: Node3D) -> void:
	for thing: Node3D in [JesterKnife.blade(), JesterBomb.ball(), JesterCannon.make(), JesterBox.PARTS.instantiate()]:
		props.add_child(thing)


## What shows the hidden places from far, and what is in them.
static func _show_secrets(arena: Arena, where: Vector3, props: Node3D) -> void:
	var crows: CrowRing = CrowRing.new()
	crows.player = arena.player
	props.add_child(crows)
	crows.position = Vector3(0.0, -CrowRing.HEIGHT.x + 1.0, 0.0)
	var smoke: MeshInstance3D = Secrets.smoke_column()
	props.add_child(smoke)
	props.add_child(FallenHero.planted_weapon(FallenHero.next))
	for hangs: bool in [false, true]:
		props.add_child(Fort.make_cloth(Vector2(1.4, 0.9), hangs))
	# prints, rings and drops of the feet of the hero
	for shader: String in ["world_print.gdshader", "world_ripple.gdshader"]:
		var lying: MultiMeshInstance3D = MultiMeshInstance3D.new()
		lying.multimesh = WorldLife.lying_mesh(shader, 1, Vector2.ONE)
		lying.multimesh.set_instance_custom_data(0, Color(0.0, 1.0, 1000.0, 0.0))
		props.add_child(lying)
	var spray: GPUParticles3D = WorldLife.make_spray()
	props.add_child(spray)
	spray.emitting = true
	var bell: Node3D = BellSite.BELL.instantiate()
	props.add_child(bell)
	bell.position.y = 0.8
	var spot: Decal = Decal.new()
	spot.texture_albedo = BloodTrail.picture(0)
	props.add_child(spot)
	arena.effects.quake(where, 2.0, &"", FallenHero.LIGHT)


## whole: how much of the line on the curtain belongs to the land.
static func unveil(land: Node3D, tree: SceneTree, whole: float = 1.0) -> void:
	if land == null or DisplayServer.get_name() == "headless":
		return
	var parts: Array[Node] = land.find_children("*", "GeometryInstance3D", true, false).filter(func(part: Node) -> bool: return (part as Node3D).visible)
	for part: Node3D in parts:
		part.hide()
	await _draw(tree)
	for i: int in parts.size():
		if is_instance_valid(parts[i]):
			(parts[i] as Node3D).show()
		if i % PARTS == PARTS - 1:
			_tell(whole * i / parts.size())
			await tree.process_frame


static func _show_moves(arena: Arena, tree: SceneTree) -> void:
	var player: Player = arena.player
	var place: Vector3 = player.global_position
	var yaw: float = player.visual.rotation.y
	var was_armed: bool = player.is_armed
	var person: HeroInput = player.input
	var script: Rehearsed = Rehearsed.new()
	player.input = script
	player.has_controls = true
	Engine.time_scale = HASTE
	for number: int in MOVES.size():
		_tell(lerpf(0.85, 1.0, float(number) / MOVES.size()))
		script.next = MOVES[number]
		var from: int = Engine.get_physics_frames()
		var began: bool = false
		while Engine.get_physics_frames() - from < MOVE_LIMIT and not tree.paused:
			await tree.process_frame
			began = began or player.state != Player.State.MOVE
			if player.state == Player.State.MOVE and (began or Engine.get_physics_frames() - from > 30):
				break
	var rests: int = Engine.get_physics_frames()
	while Engine.get_physics_frames() - rests < REST_LIMIT and not tree.paused and arena.effects.get_children().any(func(node: Node) -> bool: return node is Rite):
		await tree.process_frame
	for node: Node in arena.effects.get_children():
		if node is Rite:
			node.queue_free()
	await tree.process_frame
	Engine.time_scale = 1.0
	player.input = person
	player.has_controls = false
	player.visual.show()
	player.respawn(place)
	player.set_armed(was_armed)
	player.visual.rotation.y = yaw
	player.hush()


## Another card or another version of the game has everything to make again.
static func _mark() -> String:
	return "%s %d" % [RenderingServer.get_video_adapter_name(), FileAccess.get_modified_time(OS.get_executable_path())]


static func _is_known(key: StringName) -> bool:
	var saved: ConfigFile = ConfigFile.new()
	return saved.load(FILE) == OK and saved.get_value("prepared", String(key).replace(" ", "_"), "") == _mark()


static func _know(key: StringName) -> void:
	var saved: ConfigFile = ConfigFile.new()
	saved.load(FILE)
	saved.set_value("prepared", String(key).replace(" ", "_"), _mark())
	saved.save(FILE)


## A pair of wings that is awake: its power, the feathers of light and the sparks. The three pairs are painted the same way.
static func _show_wings(props: Node3D) -> void:
	var pair: GearData = Session.wings if Session.wings != null else Session.GEAR.of_kind(GearData.Kind.WINGS)[0]
	var wings: Wings = Wings.new()
	wings.setup(pair.make(), pair, true)
	props.add_child(wings)
	wings.position.y = 1.2
	wings.is_awake = true

## The ones that come from a breach. They leave with the curtain.
static func _show_buffs(player: Player, tree: SceneTree) -> void:
	for buff: BuffData in BUFFS:
		player.status.take(buff, player.status)
	# the plates and the threads come little by little
	for i: int in 30:
		await tree.process_frame
	player.status.absorbed.emit(1, 0.5)
	await _draw(tree)
	player.status.ended.emit(BUFFS[0], true)
	await _draw(tree)
	player.status.clear()


## What an enemy shows before a blow, and the mark over whoever is locked.
static func _show_warnings(effects: Effects, enemy: Enemy, props: Node3D) -> void:
	const TICKS: int = 30
	effects.ground_warning(enemy, 2.0, 120.0, TICKS)
	effects.lane_warning(enemy, 3.0, 1.0, TICKS)
	effects.spot_warning(enemy.global_position, 1.5, TICKS).reparent(props)
	effects.hand_coal(enemy.visual, TICKS)
	props.add_child(Effects.coal(0.2))
	props.add_child(EnemyBar.new())
	var marker: MeshInstance3D = enemy.player.get_node(^"LockMarker").duplicate()
	marker.top_level = false
	marker.position = Vector3.UP
	marker.show()
	props.add_child(marker)


static func _show_effects(arena: Arena, where: Vector3) -> void:
	var effects: Effects = arena.effects
	var hero: HeroClass = arena.player.hero
	var chest: Vector3 = where + Vector3.UP
	var way: Vector3 = arena.player.get_facing()
	for sheet: StringName in FxCatalog.SHEETS.get(hero.id, {}):
		# with a time of its own: some of them repeat until somebody stops them, and would be there when the curtain opens
		effects.card(hero.id, sheet, chest, 1.5, 0.0, null, CARD_SECONDS)
	effects.slash(chest, way, 2.0, 120.0, true, true, hero.trail_color)
	effects.reap(chest, way, 2.0, 120.0, true, hero.trail_color)
	effects.razor(chest, way, 2.0, 120.0, true, 0.4, hero.trail_color)
	effects.cleave(chest, 2.0, 0.4, hero.trail_color)
	effects.punch(chest, way, true, hero.trail_color)
	effects.crash(where, way)
	effects.quake(where, 2.0)
	effects.coal_burst(chest)
	effects.thunder(where, hero.trail_color)
	effects.dizzy(arena.player, 2.0, 0.2)
	effects.shadow_puff(chest, 6)
	effects.dust(where, way, 6)
	effects.coin_burst(chest, Color.GOLD, 6)
	effects.hit_burst(chest, way, true)
	effects.hit_burst(chest, way, false, true)
	effects.hit_burst(chest, way, true, true)
	effects.hit_burst(chest, way, false)
	effects.back_blow(chest, hero.trail_color, true)
	effects.fell(where, way, 1.5, hero.trail_color)
	effects.haunt(arena.player, way, 0.2, hero.trail_color)
	effects.shade(arena.player.visual, hero.trail_color, 0.3)
	effects.body_fall(where, 7.0, 1.0)
	effects.lamp(chest, hero.trail_color, 1.0, 3.0, 0.2)
	effects.glow(hero.id, chest, 1.0, 0.2)
	effects.damage_number(chest, 1234567890, true)
	effects.damage_number(chest, 1234567890, false)
	effects.heal_number(chest, 1234567890)
	effects.unearth(where, 0.7)
	effects.bolt(chest, way, 1.5, hero.trail_color)
	effects.gust(arena.player, way, 0.2)
	effects.soul_way(chest, arena.player, 1.0)
	effects.level_up(arena.player)


## What falls, its light on the ground, and what it does when it is taken.
static func _show_loot(arena: Arena, props: Node3D) -> void:
	var effects: Effects = arena.effects
	var player: Player = arena.player
	var models: Array[PackedScene] = [Pickup.COIN, Pickup.ORB]
	for item: ItemData in Session.CATALOG.items:
		var scene: PackedScene = player.hero.drop if item.slot == ItemData.Slot.WEAPON and player.hero.drop != null else item.scene
		if scene != null and scene not in models:
			models.append(scene)
	for i: int in models.size():
		var model: Node3D = models[i].instantiate()
		if i > 1:
			RarityGlow.paint(model, Rarity.EPIC)
		props.add_child(model)
		model.position = Vector3(0.0, 0.8, 0.0)
	props.add_child(Effects.coal(0.2))
	for rarity: int in Rarity.COLORS.size():
		var light: LootSignal = LootSignal.new()
		props.add_child(light)
		light.setup(rarity, Quaternion.IDENTITY, Pickup.HOVER)
		props.add_child(LootSignal.tail(rarity))
		effects.item_taken(player, rarity)
	effects.pickup_trail(props, Vfx.GOLD, 0.1, 0.5)
	effects.gold_taken(player)
	effects.orb_taken(player)
	effects.xp_wisps(props.global_position, player, 40)


static func _draw(tree: SceneTree) -> void:
	for i: int in FRAMES:
		await tree.process_frame
