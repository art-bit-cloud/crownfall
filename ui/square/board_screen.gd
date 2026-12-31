class_name BoardScreen
extends SquareScreen
## The three missions, how far each one is, and the prize of the ones that are done.


func _name() -> StringName:
	return &"SQUARE_BOARD"


func _count() -> int:
	return Missions.OPEN


func _do(index: int) -> StringName:
	return &"ui_denied" if Session.claim_mission(Session.missions.open[index]).is_empty() else &"coin_pile"


func _fill() -> void:
	_about.text = tr(&"BOARD_ABOUT")
	for i: int in rows.size():
		var id: StringName = Session.missions.open[i]
		var prize: Dictionary = Missions.prize(id, Session.level)
		var is_done: bool = Session.missions.is_done(id)
		rows[i].tell(tr(Missions.ALL[id]["title"]), tr(&"BOARD_PRIZE") % [Hud.thousands(prize["gold"]), prize["xp"]],
				tr(&"BOARD_TAKE") if is_done else tr(&"BOARD_COUNT") % [Session.missions.done.get(id, 0), Missions.ALL[id]["need"]], is_done, not is_done)
