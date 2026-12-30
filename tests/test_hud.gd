extends TestCase
## The HUD follows the class and keeps what it says about damage, healing and the guard.


func test_every_class_has_its_portrait_and_its_drawings() -> void:
	for hero: HeroClass in Session.CLASSES:
		check(HudArt.portrait(hero) != null, "%s has a portrait" % hero.id)
		for i: int in hero.skills().size():
			check(HudArt.skill(hero, i).resource_path.begins_with(HudArt.FOLDER), "%s has a drawing for the ability %d" % [hero.id, i])
	await tree.process_frame


func test_the_room_of_the_bosses_has_the_same_hud() -> void:
	Session.reset()
	var lab: BossLab = (load("res://scenes/lab/boss_lab.tscn") as PackedScene).instantiate()
	tree.root.add_child(lab)
	await wait_ticks(10)
	for who: StringName in BossLab.NAMES:
		lab.call_boss(who)
		await wait_ticks(3)
		check(lab.hud._boss_bar.visible and lab.hud._boss_name.text == BossLab.NAMES[who], "%s has the bar and the name" % who)
		lab.bring_to(0.5)
		check(lab.hud._boss_bar.part < 0.51, "%s: the bar follows the health" % who)
	lab.change_class()
	await wait_ticks(3)
	check(lab.hud._console.portrait == HudArt.portrait(Session.hero), "the portrait follows the class")
	lab.player.health.damage(floori(lab.player.health.max_health * 0.5))
	check(lab.hud._health_bar.part < 0.51, "the health of the hero is shown")
	var key: InputEventKey = InputEventKey.new()
	key.pressed = true
	key.physical_keycode = KEY_R
	var before: GrandBoss = lab.boss
	lab._unhandled_key_input(key)
	check(lab.boss == before, "R is the last ability while the fight goes on")
	key.physical_keycode = KEY_F4
	lab._unhandled_key_input(key)
	check(lab.boss != before, "F4 begins again")
	lab.free()
	Session.reset()
	await tree.process_frame


func test_the_portrait_changes_with_the_class() -> void:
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
		check(hud._console.portrait == HudArt.portrait(hero), "%s is shown" % hero.id)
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
	check(hud._skills[0].modulate.a < 0.5 and hud._console.is_visible_in_tree(), "in the square the abilities rest")
	main.queue_free()
	Session.reset()
	await tree.process_frame
