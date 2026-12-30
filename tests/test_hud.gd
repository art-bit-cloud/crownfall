extends TestCase
## The HUD follows the class and keeps what it says about damage, healing and the guard.


func test_every_class_has_its_portrait_and_its_drawings() -> void:
	for hero: HeroClass in Session.CLASSES:
		check(HudArt.portrait(hero) != null, "%s has a portrait" % hero.id)
		for i: int in hero.skills().size():
			check(HudArt.skill(hero, i).resource_path.begins_with(HudArt.FOLDER), "%s has a drawing for the ability %d" % [hero.id, i])
	await tree.process_frame


func test_the_portrait_and_the_name_change_with_the_class() -> void:
	Session.reset()
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.starts_in_menu = false
	tree.root.add_child(main)
	main.arena.spawns_waves = false
	await wait_ticks(10)
	var hud: Hud = main.hud
	for hero: HeroClass in Session.CLASSES:
		Session.choose(hero)
		await wait_ticks(1)
		check(hud._portrait.texture == HudArt.portrait(hero) and hud._hero_name.text == hud.tr(hero.name_key), "%s is shown" % hero.id)
		check(hud._skills[3].icon == HudArt.skill(hero, 3), "with the abilities of %s" % hero.id)
	var health: HealthComponent = main.player.health
	health.damage(floori(health.max_health * 0.5))
	check(hud._health_bar.part < 0.51 and hud._health_bar._lost > 0.99, "what was lost stays pale for a moment")
	main.player.status.share(load("res://data/buffs/guard.tres"))
	main.player.status.share(load("res://data/buffs/mend.tres"))
	await wait_ticks(5)
	check(hud._health_bar.shield > 0.0, "the guard lies over the health")
	check(hud._health_bar._gift_seconds > 0.0, "the healing enters little by little")
	hud.set_calm(true)
	check(not hud._skills[0].visible and hud._portrait.is_visible_in_tree(), "in the square only the hero stays")
	main.queue_free()
	Session.reset()
	await tree.process_frame
