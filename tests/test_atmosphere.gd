extends TestCase
## The air of the kingdom: complete values for each place, and options of quality that never break the picture.


func test_every_mood_has_all_the_values() -> void:
	var keys: Array = Kingdom.MOODS[&"trail"].keys()
	for title: StringName in Kingdom.MOODS:
		check(Kingdom.MOODS[title].keys() == keys, "%s has the same values as the trail" % title)
	for place: Dictionary in Kingdom.PLACES:
		check(Kingdom.MOODS.has(place["mood"]), "%s has a mood" % place["name"])


func test_the_air_changes_with_the_place_and_the_quality() -> void:
	Session.reset()
	var before: int = Settings.graphics_quality
	var kingdom: Kingdom = (load("res://scenes/areas/kingdom.tscn") as PackedScene).instantiate()
	kingdom.spawns_waves = false
	tree.root.add_child(kingdom)
	await wait_ticks(20)
	var air: Atmosphere = kingdom.get_node(^"Atmosphere")
	check(is_equal_approx(air.moon.light_energy, Kingdom.MOODS[&"trail"]["moon"]), "the match starts with the moon of the trail")
	air.turn_to(Kingdom.MOODS[&"throne"], 0.2)
	await wait_ticks(4)
	check(air.moon.light_energy < Kingdom.MOODS[&"trail"]["moon"] and air.moon.light_energy > Kingdom.MOODS[&"throne"]["moon"], "the light goes from one to the other without a jump")
	await wait_ticks(30)
	check(is_equal_approx(air.environment.ambient_light_energy, Kingdom.MOODS[&"throne"]["power"]), "and arrives")
	# In the camp, among four braziers and the bonfire.
	kingdom.player.global_position = Vector3(0.0, 0.1, 4.0)
	for level: int in 4:
		Settings.graphics_quality = level
		Settings.graphics_changed.emit()
		await wait_ticks(60)
		var shadows: int = kingdom.find_children("*", "OmniLight3D", true, false).filter(func(light: OmniLight3D) -> bool: return light.shadow_enabled).size()
		check(shadows == Atmosphere.FIRE_SHADOWS[level], "quality %d has %d fires with shadow" % [level, shadows])
		check(air.environment.volumetric_fog_enabled == (level > 0), "quality %d: volumetric mist" % level)
	Settings.graphics_quality = before
	kingdom.queue_free()
	await tree.process_frame
