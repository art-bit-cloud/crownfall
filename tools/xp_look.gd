extends Node
## Pictures of the experience bar and of the four rarities in the open world, in the real game.
## Usage: tools/small.sh -s res://tools/play.gd -- xp_look --mundo. Pictures go to build/captures/xp_*.png.

var _main: Main


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	Session.is_saving = false
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.starts_in_menu = false
	add_child(_main)
	_run()


func _run() -> void:
	var arena: Arena = _main.arena
	var player: Player = _main.player
	Session.level = 7
	Session.xp = roundi(Formulas.xp_to_next(7) * 0.42)
	Session.gold = 1240
	Session.stats_changed.emit()
	Session.xp_changed.emit()
	Session.gold_changed.emit()
	await _ticks(260)
	player.health.setup(1000000)
	await _shot("1_descanso")
	var ahead: Vector3 = -get_viewport().get_camera_3d().global_basis.z
	ahead = Vector3(ahead.x, 0.0, ahead.z).normalized()
	var side: Vector3 = ahead.cross(Vector3.UP)
	var pack: Array[Enemy] = []
	for rank: int in 4:
		var where: Vector3 = arena.effects.ground(player.global_position + ahead * 6.5 + side * (rank - 1.5) * 3.4 + Vector3.UP)
		pack.append(arena.spawn_wild(arena.to_local(where), Arena.THIEF, 6 + rank % 3, rank))
	await _ticks(64)
	for enemy: Enemy in pack:
		enemy.health.damage(floori(enemy.health.max_health * 0.3))
	await _ticks(4)
	await _shot("2_raridades")
	pack[2].hurtbox.take(Hit.new(100000000, ahead, 1.0))
	await _ticks(62)
	await _shot("3_ganho")
	for enemy: Enemy in pack:
		if is_instance_valid(enemy):
			enemy.queue_free()
	await _ticks(150)
	Session.add_xp(roundi(Formulas.xp_to_next(7) * 0.95) - Session.xp)
	await _ticks(170)
	await _shot("4_quase")
	Session.add_xp(roundi(Formulas.xp_to_next(7) * 0.12))
	await _ticks(28)
	await _shot("5_nivel")
	get_tree().quit()


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/captures/xp_%s.png" % title)


func _ticks(amount: int) -> void:
	for i: int in amount:
		await get_tree().physics_frame
