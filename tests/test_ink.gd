extends TestCase
## Heroes and enemies wear their own paint, without the black line; what shares the same model outside of them does not wear it.


func test_the_paint_follows_the_character_and_nobody_has_the_line() -> void:
	Session.reset()
	var kingdom: Kingdom = (load("res://scenes/areas/kingdom.tscn") as PackedScene).instantiate()
	kingdom.spawns_waves = false
	tree.root.add_child(kingdom)
	await wait_ticks(5)
	for hero: HeroClass in Session.CLASSES:
		kingdom.player.become(hero)
		await wait_ticks(2)
		check(_painted(kingdom.player.visual) > 0, "%s has the own paint" % hero.id)
		check(_lined(kingdom.player.visual) == 0, "%s has no line" % hero.id)
	var enemy: Enemy = kingdom.spawn_enemy(Vector3(0.0, 0.1, 4.0), load("res://scenes/enemies/thief.tscn"))
	await wait_ticks(2)
	check(_painted(enemy.visual) > 0, "the enemy has the own paint")
	check(_lined(enemy.visual) == 0, "the enemy has no line")
	enemy.visual.flash(Color.WHITE)
	check(_painted(enemy.visual) > 0, "the flash of a blow does not take it off")
	var sword: Node = (load("res://assets/models/sword_balanced.glb") as PackedScene).instantiate()
	kingdom.add_child(sword)
	check(_painted(sword) == 0, "a sword on the ground stays as it is")
	kingdom.queue_free()
	await tree.process_frame


func _painted(root: Node) -> int:
	return _count(root, Ink.is_twin)


func _lined(root: Node) -> int:
	return _count(root, func(paint: Material) -> bool: return paint.next_pass == Ink.LINE)


func _count(root: Node, fits: Callable) -> int:
	var count: int = 0
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var piece: MeshInstance3D = node as MeshInstance3D
		for surface: int in piece.mesh.get_surface_count():
			var paint: Material = piece.get_active_material(surface)
			if paint != null and fits.call(paint):
				count += 1
	return count
