class_name Rehearsal
extends RefCounted
## Shows once, behind the curtain, what a place will show: the graphics card prepares each picture here and not in the middle of a fight.
## Without it, a computer that never opened the game stops for whole seconds at the first pack and a little at each new blow.
## Nobody fights, falls or drops anything.

const HUNT: Array[PackedScene] = [Arena.THIEF, Arena.EMBER, Arena.ZOMBIE, Arena.MINOTAUR, Arena.DEVOURER, Arena.OVERSEER, Arena.CHAINER, Arena.GUARDIAN, Arena.KING]
const FRAMES: int = 2

## Each place has its own light, and the open field its own smoothing, so what was prepared for one is not ready for the other.
static var _done: Dictionary[StringName, bool] = {}


static func play(arena: Arena, place: StringName, troop: Array[PackedScene]) -> void:
	if DisplayServer.get_name() == "headless":
		return
	# Another class, another smoothing: other pictures.
	var key: StringName = StringName("%s %s %d" % [place, arena.player.hero.id, arena.get_viewport().msaa_3d])
	if _done.has(key):
		return
	_done[key] = true
	var tree: SceneTree = arena.get_tree()
	# the camera takes its new place first
	await _draw(tree)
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
	for scene: PackedScene in troop:
		var enemy: Enemy = scene.instantiate()
		enemy.setup(arena.player, arena.director, arena.effects, 1.0, 0.0)
		enemy.position = arena.to_local(where)
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
		arena.add_child(enemy)
		enemy.remove_from_group(&"enemies")
		enemy.visual.position.y = 0.0
		if scene == Arena.ZOMBIE:
			enemy.state = Enemy.State.ATTACK
			arena.effects.spew(enemy, 2.0, 20)
		await _draw(tree)
		enemy.visual.outline(Enemy.GUARD_LIGHT)
		await _draw(tree)
		enemy.visual.flash(Color.WHITE)
		await _draw(tree)
		DeathDissolve.new(enemy.visual).at(0.4)
		await _draw(tree)
		enemy.queue_free()
	var props: Node3D = Node3D.new()
	arena.effects.add_child(props)
	props.global_position = where
	_show_effects(arena, where)
	_show_loot(arena, props)
	arena.player.visual.flash(Color.WHITE)
	for i: int in 12:
		await _draw(tree)
	props.queue_free()
	arena.effects.scars.clear()
	AudioServer.set_bus_mute(sounds, was_mute)
	arena.spawns_waves = spawns


static func _show_effects(arena: Arena, where: Vector3) -> void:
	var effects: Effects = arena.effects
	var hero: HeroClass = arena.player.hero
	var chest: Vector3 = where + Vector3.UP
	var way: Vector3 = arena.player.get_facing()
	for sheet: StringName in FxCatalog.SHEETS.get(hero.id, {}):
		effects.card(hero.id, sheet, chest, 1.5)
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
