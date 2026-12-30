class_name Rehearsal
extends RefCounted
## Shows once, behind the curtain, what the hunt will show: the graphics card prepares each picture here and not in the middle of a fight.
## Nobody fights, falls or drops anything.

const TROOP: Array[PackedScene] = [Arena.THIEF, Arena.EMBER, Arena.ZOMBIE, Arena.MINOTAUR, Arena.DEVOURER, Arena.OVERSEER, Arena.CHAINER, Arena.GUARDIAN, Arena.KING]
const FRAMES: int = 2

static var _is_done: bool = false


static func play(arena: Arena) -> void:
	if _is_done or DisplayServer.get_name() == "headless":
		return
	_is_done = true
	var tree: SceneTree = arena.get_tree()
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
	for scene: PackedScene in TROOP:
		var enemy: Enemy = scene.instantiate()
		enemy.setup(arena.player, arena.director, arena.effects, 1.0, 0.0)
		enemy.position = where
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
		arena.add_child(enemy)
		enemy.remove_from_group(&"enemies")
		enemy.visual.position.y = 0.0
		await _draw(tree)
		DeathDissolve.new(enemy.visual).at(0.4)
		await _draw(tree)
		enemy.queue_free()
	_show_effects(arena, where)
	for i: int in 12:
		await _draw(tree)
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


static func _draw(tree: SceneTree) -> void:
	for i: int in FRAMES:
		await tree.process_frame
