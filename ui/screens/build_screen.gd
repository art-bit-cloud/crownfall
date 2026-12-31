class_name BuildScreen
extends GameScreen
## Beside the fire. At the left the four attributes, at the right the perks of the chosen one and what the hero will be. A new level asks for
## three improvements at once. The ones that wait (an older match, or points taken back) may be chosen in parts.

signal changed

const LEFT_WIDE: float = 610.0
const RIGHT_WIDE: float = 610.0
const GROUND: Color = Color(0.035, 0.040, 0.050, 0.97)
## More than this and the diamonds become a number.
const DIAMONDS: int = 3

var picks: Array[int] = [0, 0, 0, 0]

var _rows: Array[BuildRow] = []
var _stat: Build.Stat = Build.Stat.LIFE
var _state: Label = _words("", 22, BuildRow.FAINT)
var _left: Label = _words("", 22, BuildRow.PAPER)
var _marks: Control = Control.new()
var _perk_of: Label = _words("", 22, BuildRow.PAPER, true)
var _perk_boxes: Array[Label] = []
var _perk_texts: Array[Label] = []
var _perk_states: Array[Label] = []
var _sheet: GridContainer = GridContainer.new()
var _undo: Button
var _confirm: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.012, 0.015, 0.022, 0.84)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.offset_top = -30.0
	box.offset_bottom = -30.0
	box.add_theme_constant_override(&"separation", 18)
	add_child(box)
	box.add_child(_header())
	var parts: HBoxContainer = HBoxContainer.new()
	parts.add_theme_constant_override(&"separation", 20)
	box.add_child(parts)
	parts.add_child(_attributes())
	var right: VBoxContainer = VBoxContainer.new()
	right.add_theme_constant_override(&"separation", 20)
	right.add_child(_perks())
	right.add_child(_numbers())
	parts.add_child(right)
	var foot: HBoxContainer = HBoxContainer.new()
	box.add_child(foot)
	_undo = _button(20, _take_back)
	_confirm = _button(26, _accept)
	foot.add_child(_undo)
	var gap: Control = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(gap)
	foot.add_child(_confirm)
	var last: BuildRow = _rows.back()
	last.focus_neighbor_bottom = last.get_path_to(_confirm)
	for button: Button in [_undo, _confirm]:
		button.focus_neighbor_top = button.get_path_to(last)
	_confirm.focus_neighbor_left = _confirm.get_path_to(_undo)
	_undo.focus_neighbor_right = _undo.get_path_to(_confirm)


func opened() -> void:
	picks.fill(0)
	_show_all()


func first_focus() -> Control:
	return _rows[_stat]


func hints() -> Array[Array]:
	return [[&"ui_right", &"BUILD_ADD"], [&"ui_left", &"BUILD_TAKE"], [&"ui_cancel", &"HINT_BACK"]]


## How many he may still choose now.
func room() -> int:
	return Session.choices() - Build.sum(picks)


func _header() -> Control:
	var head: HBoxContainer = HBoxContainer.new()
	var names: VBoxContainer = VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override(&"separation", 2)
	names.add_child(make_label(&"BUILD_TITLE", &"HeadingLabel"))
	names.add_child(_state)
	head.add_child(names)
	var rest: VBoxContainer = VBoxContainer.new()
	rest.add_theme_constant_override(&"separation", 8)
	rest.alignment = BoxContainer.ALIGNMENT_END
	_left.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rest.add_child(_left)
	_marks.custom_minimum_size = Vector2(120.0, 26.0)
	_marks.draw.connect(_draw_marks)
	rest.add_child(_marks)
	head.add_child(rest)
	return head


func _attributes() -> Control:
	var list: VBoxContainer = VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 6)
	var panel: PanelContainer = _panel(LEFT_WIDE, 12.0, list)
	list.add_child(_title(&"BUILD_STATS", null, 10.0))
	for stat: int in Build.KEYS.size():
		var row: BuildRow = BuildRow.new(stat)
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row.stepped.connect(_step.bind(stat))
		row.pressed.connect(_press.bind(stat))
		row.focus_entered.connect(_choose.bind(stat))
		_rows.append(row)
		list.add_child(row)
	return panel


func _perks() -> Control:
	var list: VBoxContainer = VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 10)
	var panel: PanelContainer = _panel(RIGHT_WIDE, 22.0, list)
	list.add_child(_title(&"BUILD_PERKS", _perk_of, 0.0))
	for i: int in Build.MOST / Build.STEP:
		var row: HBoxContainer = HBoxContainer.new()
		row.custom_minimum_size.y = 74.0
		row.add_theme_constant_override(&"separation", 16)
		var mark: Label = _words(str((i + 1) * Build.STEP), 20, BuildRow.FAINT)
		mark.custom_minimum_size = Vector2(46.0, 46.0)
		mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(mark)
		_perk_boxes.append(mark)
		var words: VBoxContainer = VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_theme_constant_override(&"separation", 0)
		var text: Label = _words("", 20, BuildRow.FAINT)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_theme_constant_override(&"line_spacing", -2)
		words.add_child(text)
		_perk_texts.append(text)
		var state: Label = _words("", 18, BuildRow.PAPER)
		words.add_child(state)
		_perk_states.append(state)
		row.add_child(words)
		list.add_child(row)
	return panel


func _numbers() -> Control:
	var list: VBoxContainer = VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 8)
	var panel: PanelContainer = _panel(RIGHT_WIDE, 22.0, list)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.add_child(_title(&"BUILD_HERO", null, 0.0))
	_sheet.columns = 3
	_sheet.add_theme_constant_override(&"h_separation", 28)
	_sheet.add_theme_constant_override(&"v_separation", 5)
	list.add_child(_sheet)
	return panel


func _show_all() -> void:
	var level: int = Session.level
	var waiting: int = Session.build.left(level)
	var left: int = room()
	var need: int = Formulas.xp_to_next(level)
	if level >= Formulas.MAX_LEVEL:
		_state.text = tr(&"BUILD_STATE_TOP") % level
	else:
		_state.text = tr(&"BUILD_STATE") % [level, Hud.thousands(Session.xp), Hud.thousands(need)]
	if Session.choices() == 0:
		_left.text = tr(&"XP_TOP") if level >= Formulas.MAX_LEVEL else tr(&"XP_LEFT") % [Hud.thousands(need - Session.xp), level + 1]
	elif left == 0:
		_left.text = tr(&"BUILD_ALL_CHOSEN")
	else:
		_left.text = tr(&"BUILD_LEFT") % left if left != 1 else tr(&"BUILD_LEFT_ONE")
	_marks.visible = Session.choices() in range(1, DIAMONDS + 1)
	_marks.queue_redraw()
	for row: BuildRow in _rows:
		var now: int = Session.build.points[row.stat]
		row.tell(_each(row.stat), now, picks[row.stat], left > 0 and now + picks[row.stat] < Build.MOST)
	_show_perks()
	_show_sheet()
	_undo.text = tr(&"BUILD_UNDO") % Hud.thousands(Session.undo_price())
	_dim(_undo, Session.build.spent() > 0 and Session.gold >= Session.undo_price())
	_confirm.text = tr(&"BUILD_ACCEPT") if waiting > 0 or level >= Formulas.MAX_LEVEL else tr(&"BUILD_RISE") % (level + 1)
	_dim(_confirm, _can_accept())


func _can_accept() -> bool:
	return Build.sum(picks) > 0 and (Session.build.left(Session.level) > 0 or room() == 0)


## Who fights only with the body, or only with magic, reads something else.
func _each(stat: Build.Stat) -> String:
	var hero: HeroClass = Session.hero
	if stat == Build.Stat.STRENGTH and hero.is_magic:
		return tr(&"BUILD_STRENGTH_NONE")
	return tr("BUILD_%s_EACH%s" % [Build.KEYS[stat], "_BODY" if not hero.has_mana and stat >= Build.Stat.MAGIC else ""])


func _show_perks() -> void:
	var hero: HeroClass = Session.hero
	var key: String = "BUILD_%s" % Build.KEYS[_stat]
	var now: int = Session.build.points[_stat]
	var after: int = now + picks[_stat]
	var is_useless: bool = _stat == Build.Stat.STRENGTH and hero.is_magic
	_perk_of.text = tr(key)
	for i: int in _perk_texts.size():
		var at: int = (i + 1) * Build.STEP
		var text: String = "%s_%d" % [key, at]
		if not hero.has_mana and tr(text + "_BODY") != text + "_BODY":
			text += "_BODY"
		var has: bool = after >= at and not is_useless
		_perk_texts[i].text = tr(text)
		_perk_texts[i].add_theme_color_override(&"font_color", BuildRow.PAPER if has else BuildRow.FAINT)
		_perk_boxes[i].add_theme_stylebox_override(&"normal", _frame(BuildRow.GOLD if has else BuildRow.LINE, Color(0.79, 0.62, 0.32, 0.20) if has else Color.TRANSPARENT))
		_perk_boxes[i].add_theme_color_override(&"font_color", BuildRow.FRESH if has else BuildRow.FAINT)
		if is_useless:
			_perk_states[i].text = tr(&"BUILD_USELESS")
		elif now >= at:
			_perk_states[i].text = tr(&"BUILD_HAS")
		elif has:
			_perk_states[i].text = tr(&"BUILD_WILL_HAVE")
		else:
			_perk_states[i].text = tr(&"BUILD_MISSING") % (at - after) if at - after > 1 else tr(&"BUILD_MISSING_ONE")
		_perk_states[i].add_theme_color_override(&"font_color", BuildRow.GOLD if has else BuildRow.PAPER.darkened(0.25))


func _show_sheet() -> void:
	for child: Node in _sheet.get_children():
		_sheet.remove_child(child)
		child.queue_free()
	var before: Dictionary = Session.preview([0, 0, 0, 0] as Array[int], false)
	var after: Dictionary = Session.preview(picks, Session.build.left(Session.level) == 0 and Build.sum(picks) > 0)
	_line("", tr(&"BUILD_NOW"), tr(&"BUILD_AFTER"), false)
	for key: String in before:
		var is_whole: bool = key in ["LIFE", "MANA", "HARM", "HARM_BODY", "HARM_MAGIC"]
		var one: String = Hud.thousands(roundi(before[key])) if is_whole else _share(before[key])
		var other: String = Hud.thousands(roundi(after[key])) if is_whole else _share(after[key])
		if key == "MANA" and not Session.hero.has_mana:
			one = ""
			other = tr(&"BUILD_NO_MANA")
		_line(tr("BUILD_SHEET_%s" % key), one, other, one != other and one != "")


func _line(title: String, now: String, after: String, grows: bool) -> void:
	var is_head: bool = title == ""
	var words: Label = _words(title, 21, BuildRow.FAINT)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sheet.add_child(words)
	for i: int in 2:
		var tint: Color = BuildRow.FAINT if is_head or (i == 1 and not grows) else (BuildRow.FRESH if i == 1 else BuildRow.PAPER)
		var number: Label = _words([now, after][i], 19 if is_head else 21, tint)
		number.custom_minimum_size.x = 84.0
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_sheet.add_child(number)


static func _share(part: float) -> String:
	return ("%.1f" % (part * 100.0)).trim_suffix(".0").replace(".", ",") + "%"


func _step(way: int, stat: Build.Stat) -> void:
	var is_done: bool = false
	if way > 0:
		is_done = room() > 0 and Session.build.points[stat] + picks[stat] < Build.MOST
	else:
		is_done = picks[stat] > 0
	if is_done:
		picks[stat] += way
	_play(&"ui_move" if is_done else &"ui_denied")
	_show_all()


## With everything chosen, the button that confirms is what comes next.
func _press(stat: Build.Stat) -> void:
	if room() == 0 and _can_accept():
		_confirm.grab_focus()
		_play(&"ui_move")
	else:
		_step(1, stat)


func _choose(stat: Build.Stat) -> void:
	_stat = stat
	_show_perks()


func _accept() -> void:
	var is_done: bool = _can_accept() and Session.improve(picks)
	_after(is_done)
	if is_done:
		_rows[_stat].grab_focus()


func _take_back() -> void:
	_after(Session.take_points_back())


func _after(is_done: bool) -> void:
	_play(&"ui_confirm" if is_done else &"ui_denied")
	if is_done:
		picks.fill(0)
		changed.emit()
	_show_all()


func _play(sound: StringName) -> void:
	if stack != null and stack.effects != null:
		stack.effects.play(sound)


func _draw_marks() -> void:
	var all: int = Session.choices()
	var chosen: int = Build.sum(picks)
	for i: int in all:
		var middle: Vector2 = Vector2(_marks.size.x - 13.0 - (all - 1 - i) * 34.0, 13.0)
		var shape: PackedVector2Array = [middle + Vector2(0.0, -11.0), middle + Vector2(11.0, 0.0), middle + Vector2(0.0, 11.0), middle + Vector2(-11.0, 0.0)]
		if i < chosen:
			_marks.draw_colored_polygon(shape, BuildRow.GOLD)
		shape.append(shape[0])
		_marks.draw_polyline(shape, BuildRow.GOLD, 1.5, true)


func _panel(wide: float, edge: float, inside: Control) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size.x = wide
	var plate: StyleBoxFlat = _frame(BuildRow.LINE, GROUND)
	plate.set_content_margin_all(edge)
	plate.content_margin_top = 18.0
	plate.content_margin_bottom = 16.0
	panel.add_theme_stylebox_override(&"panel", plate)
	panel.add_child(inside)
	return panel


## The name of a part of the screen, with a line under it.
func _title(text: StringName, beside: Label, edge: float) -> Control:
	var box: MarginContainer = MarginContainer.new()
	box.add_theme_constant_override(&"margin_left", int(edge))
	box.add_theme_constant_override(&"margin_right", int(edge))
	var list: VBoxContainer = VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 8)
	var row: HBoxContainer = HBoxContainer.new()
	var name_label: Label = _words("", 22, BuildRow.GOLD, true)
	name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_INHERIT
	name_label.text = text
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	if beside != null:
		row.add_child(beside)
	list.add_child(row)
	var line: ColorRect = ColorRect.new()
	line.color = Color(BuildRow.LINE, 0.5)
	line.custom_minimum_size.y = 1.0
	list.add_child(line)
	box.add_child(list)
	return box


func _button(letters: int, action: Callable) -> Button:
	var button: Button = Button.new()
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.add_theme_font_override(&"font", get_theme_font(&"font", &"HeadingLabel"))
	button.add_theme_font_size_override(&"font_size", letters)
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		var is_on: bool = state != &"normal" and state != &"disabled"
		var plate: StyleBoxFlat = _frame(BuildRow.GOLD if is_on else BuildRow.LINE, Color(0.79, 0.62, 0.32, 0.12) if is_on else GROUND)
		plate.content_margin_left = 30.0
		plate.content_margin_right = 30.0
		plate.content_margin_top = 11.0
		plate.content_margin_bottom = 11.0
		button.add_theme_stylebox_override(state, plate)
	button.mouse_entered.connect(button.grab_focus)
	button.pressed.connect(action)
	return button


static func _dim(button: Button, works: bool) -> void:
	button.modulate.a = 1.0 if works else 0.45


static func _frame(edge: Color, ground: Color) -> StyleBoxFlat:
	var plate: StyleBoxFlat = StyleBoxFlat.new()
	plate.bg_color = ground
	plate.border_color = edge
	plate.set_border_width_all(1)
	return plate


static func _words(text: String, letters: int, tint: Color, is_title: bool = false) -> Label:
	var label: Label = Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.theme_type_variation = &"HeadingLabel" if is_title else &"BodyLabel"
	label.add_theme_font_size_override(&"font_size", letters)
	label.add_theme_color_override(&"font_color", tint)
	label.text = text
	return label
