class_name BoardScreen
extends SquareScreen
## Three contracts pinned on the board: what to do, how far it is and what it pays. The ones that were done carry the seal of the crown.

const PAPER: Shader = preload("res://ui/square/parchment.gdshader")
const INK: Color = Color(0.13, 0.075, 0.035)
const PALE_INK: Color = Color(0.27, 0.175, 0.095)
const SHEET: Vector2 = Vector2(440, 640)
const FROM: Vector2 = Vector2(254, 208)
const STEP: float = 486.0
## With the contract of the bishop, his is bigger, on the left, and the three make room. The picture of the size includes the turn around the nail.
const QUEST_AT: Vector2 = Vector2(92, 186)
const QUEST_SIZE: float = 1.1
const BESIDE: Vector2 = Vector2(646, 236)
const BESIDE_STEP: float = 398.0
const BESIDE_SIZE: float = 0.86
const BLOOD: Color = Color(0.42, 0.05, 0.03)
const TURNS: Array[float] = [-1.3, 0.6, 1.5]
const PICTURES: Dictionary[StringName, String] = {
	&"packs": "skull", &"leader": "helmet", &"battle": "shield", &"slay": "sword", &"ruin": "brazier", &"chest": "chest", &"deep": "bow",
}


## The count of the contract of the bishop, while the next one does not come.
var _clock: Label


func _process(_delta: float) -> void:
	if _clock == null or not is_visible_in_tree():
		return
	if Session.quest.is_resting():
		_clock.text = Session.quest.clock()
		return
	var held: int = maxi(rows.find(get_viewport().gui_get_focus_owner()), 0)
	_write()
	rows[mini(held, rows.size() - 1)].grab_focus()


func _name() -> StringName:
	return &"SQUARE_BOARD"


func _verb() -> StringName:
	return &"BOARD_TAKE"


func _wide() -> float:
	return PAGE.x - LEFT * 2.0


func _shade() -> void:
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.015, 0.018, 0.026, 0.62)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)


func _do(index: int) -> StringName:
	if not Session.quest.is_over():
		if index == 0:
			return &"ui_denied" if Session.claim_quest().is_empty() else &"coin_pile"
		index -= 1
	return &"ui_denied" if Session.claim_mission(Session.missions.open[index]).is_empty() else &"coin_pile"


func _fill() -> void:
	var quest: QuestLine = Session.quest
	_clock = null
	_text(_drawn, tr(&"BOARD_LEVEL") % quest.enemy_level(), Rect2(900, 70, 620, 44), 26, SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
	if quest.is_resting():
		var next: Dictionary = {"title": &"QUEST_NEXT", "about": &"QUEST_NEXT_ABOUT", "need": 1}
		rows.append(_contract(next, load("res://assets/ui/quest/bishop.png"), quest.prize(Session.level), 0, QUEST_AT, QUEST_SIZE, 0, true))
		_clock.text = quest.clock()
	elif not quest.is_over():
		var picture: Texture2D = load("res://assets/ui/quest/%s.png" % quest.id())
		rows.append(_contract(quest.now(), picture, quest.prize(Session.level), quest.done, QUEST_AT, QUEST_SIZE, 0, true))
	for i: int in Missions.OPEN:
		var id: StringName = Session.missions.open[i]
		var where: Vector2 = FROM + Vector2(STEP * i, 0.0) if quest.is_over() else BESIDE + Vector2(BESIDE_STEP * i, 0.0)
		rows.append(_contract(Missions.ALL[id], load("res://assets/ui/icons/%s.png" % PICTURES[id]), Missions.prize(id, Session.level),
				Session.missions.done.get(id, 0), where, 1.0 if quest.is_over() else BESIDE_SIZE, i, false))


func _contract(mission: Dictionary, picture: Texture2D, prize: Dictionary, done: int, where: Vector2, big: float, index: int, is_quest: bool) -> Button:
	var is_done: bool = done >= int(mission["need"])
	var sheet: Button = Button.new()
	for style: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus", &"hover_pressed"] as Array[StringName]:
		sheet.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	sheet.size = SHEET
	sheet.pivot_offset = Vector2(SHEET.x * 0.5, 20.0)
	sheet.rotation_degrees = TURNS[index]
	sheet.scale = Vector2.ONE * big
	sheet.position = where - sheet.pivot_offset * (1.0 - big)
	_drawn.add_child(sheet)
	var paper: ColorRect = ColorRect.new()
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.size = SHEET
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = PAPER
	paint.set_shader_parameter(&"room", SHEET)
	paint.set_shader_parameter(&"seed", 9.0 if is_quest else index + 1.0)
	paper.material = paint
	sheet.add_child(paper)
	var inside: float = SHEET.x - 96.0
	_text(sheet, &"QUEST_TASK" if is_quest else &"BOARD_TASK", Rect2(48, 48, inside, 26), 22 if is_quest else 19, BLOOD if is_quest else PALE_INK, HORIZONTAL_ALIGNMENT_CENTER, true)
	sheet.add_child(_picture(picture, Rect2(SHEET.x * 0.5 - 70, 80, 140, 140)))
	# what the bishop asks takes four lines, so everything above it goes up a little
	var up: float = 26.0 if is_quest else 0.0
	var title: Label = _text(sheet, mission["title"], Rect2(48, 230 - up * 0.5, inside, 78 - up * 0.5), 29, INK, HORIZONTAL_ALIGNMENT_CENTER, true, true)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_constant_override(&"line_spacing", -4)
	_rule(sheet, 318.0 - up)
	_text(sheet, mission["about"], Rect2(54, 332 - up, inside - 12, 108 + up), 23, PALE_INK, HORIZONTAL_ALIGNMENT_CENTER, false, true)
	_rule(sheet, 452.0)
	if is_done:
		_text(sheet, &"BOARD_DONE", Rect2(48, 462, inside, 44), 28, BLOOD, HORIZONTAL_ALIGNMENT_CENTER, true)
	else:
		var count: Label = _text(sheet, "%d / %d" % [done, mission["need"]], Rect2(48, 462, inside, 44), 32, INK, HORIZONTAL_ALIGNMENT_CENTER, true)
		if is_quest and Session.quest.is_resting():
			_clock = count
	sheet.add_child(_picture(COIN, Rect2(74, 514, 58, 58)))
	_text(sheet, Hud.thousands(prize["gold"]), Rect2(138, 520, 90, 46), 30, INK, HORIZONTAL_ALIGNMENT_LEFT, true)
	_text(sheet, tr(&"BOARD_XP") % prize["xp"], Rect2(222, 520, 144, 46), 30, INK, HORIZONTAL_ALIGNMENT_RIGHT, true)
	var nail: Nail = Nail.new()
	nail.position = Vector2(SHEET.x * 0.5, 26.0)
	sheet.add_child(nail)
	if is_done:
		var seal: WaxSeal = WaxSeal.new()
		seal.position = Vector2(SHEET.x - 142, SHEET.y - 92)
		seal.size = Vector2(118, 118)
		sheet.add_child(seal)
	sheet.mouse_entered.connect(sheet.grab_focus)
	sheet.focus_entered.connect(_lift.bind(sheet, paint, big, true))
	sheet.focus_exited.connect(_lift.bind(sheet, paint, big, false))
	return sheet


## The chosen one comes near and gets more light.
func _lift(sheet: Button, paint: ShaderMaterial, big: float, is_up: bool) -> void:
	if not sheet.is_inside_tree():
		return
	sheet.z_index = 1 if is_up else 0
	var time: float = 0.0 if Settings.reduced_motion else 0.14
	var move: Tween = sheet.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	move.tween_property(sheet, ^"scale", Vector2.ONE * big * (1.045 if is_up else 1.0), time)
	move.tween_method(func(share: float) -> void: paint.set_shader_parameter(&"light", share), 0.0 if is_up else 1.0, 1.0 if is_up else 0.0, time)


func _rule(sheet: Control, high: float) -> void:
	var line: ColorRect = ColorRect.new()
	line.color = Color(INK, 0.3)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.position = Vector2(90, high)
	line.size = Vector2(SHEET.x - 180, 3.0)
	sheet.add_child(line)


## The iron that holds the sheet.
class Nail extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_circle(Vector2(3, 5), 11.0, Color(0.0, 0.0, 0.0, 0.4), true, -1.0, true)
		draw_circle(Vector2.ZERO, 10.0, Color(0.11, 0.11, 0.12), true, -1.0, true)
		draw_circle(Vector2(-1, -1), 7.5, Color(0.24, 0.23, 0.22), true, -1.0, true)
		draw_circle(Vector2(-3, -3), 2.6, Color(0.62, 0.58, 0.52), true, -1.0, true)
