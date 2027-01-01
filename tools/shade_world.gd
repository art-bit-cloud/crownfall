extends Node
## Puts the body of shadow on in the open world: was it ready behind the curtain, how long the worst picture takes, and how it looks by day.
## Usage: tools/small.sh -s res://tools/play.gd -- shade_world --mundo

var _main: Main


func _ready() -> void:
	get_tree().create_timer(90.0).timeout.connect(get_tree().quit.bind(1))
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await get_tree().create_timer(0.5).timeout
	Session.reset()
	Session.choose(Session.find_class("algoz"))
	while not _main.is_playing or _main._is_moving or _main._curtain.visible:
		await get_tree().process_frame
	print("hero ", _main.player.hero.id, "  ready behind the curtain: ", not LivingShadow._paints.is_empty(), "  worn now: ", _main.player.visual._shadow != null)
	var here: Vector3 = _main.player.global_position
	_main.player.respawn(_main.field.ground_point(here.x + 14.0, here.z))
	await get_tree().create_timer(3.0).timeout
	print("worst picture before: %.1f ms" % await _worst())
	Session.wear_skin(ItemData.Slot.ARMOR, GearSkin.find(&"algoz_wraith"))
	_main.player.show_sheet(Session.sheet())
	print("worst picture when it is put on: %.1f ms" % await _worst())
	await get_tree().create_timer(2.0).timeout
	await _shot("still")
	Input.action_press(&"move_forward")
	await get_tree().create_timer(0.8).timeout
	await _shot("run")
	Input.action_release(&"move_forward")
	get_tree().quit()


func _worst() -> float:
	var worst: int = 0
	var last: int = Time.get_ticks_usec()
	for i: int in 40:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		worst = maxi(worst, now - last)
		last = now
	return worst / 1000.0


func _shot(name_of: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/shade_world_%s.jpg" % name_of)
