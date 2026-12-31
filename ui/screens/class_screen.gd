class_name ClassScreen
extends GameScreen
## Who the player will be. The hero of the hall takes the shape of the class that has the focus.

signal previewed(hero: HeroClass)

const MARKS: Array[StringName] = [&"MARK_DAMAGE", &"MARK_SPEED", &"MARK_REACH"]

var _options: Array[MenuOption] = []
var _about: Label = make_label("", &"BodyLabel")
var _skill: Label = make_label("", &"CapLabel")
var _marks: Array[ClassMarks] = []
var _action: Callable
var _start: HeroClass


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_shade_left())
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	box.offset_left = 116
	box.offset_right = 760
	# The line of keys stays below the list.
	box.offset_bottom = -92
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	# Nine classes and what each one is have to fit above the keys (tests/test_riok.gd).
	box.add_theme_constant_override(&"separation", 2)
	add_child(box)
	box.add_child(make_label(&"CLASS_TITLE", &"TitleLabel"))
	box.add_child(HSeparator.new())
	for hero: HeroClass in Session.CLASSES:
		var option: MenuOption = make_option(hero.name_key, _choose.bind(hero))
		if not hero.is_ready:
			option.text = "%s  (%s)" % [tr(hero.name_key), tr(&"CLASS_SOON")]
			option.modulate.a = 0.6
		option.add_theme_font_size_override(&"font_size", 24)
		option.focus_entered.connect(_show.bind(hero))
		_options.append(option)
		box.add_child(option)
	box.add_child(HSeparator.new())
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.custom_minimum_size = Vector2(0, 88)
	box.add_child(_about)
	box.add_child(_skill)
	for key: StringName in MARKS:
		var row: HBoxContainer = HBoxContainer.new()
		var label: Label = make_label(key, &"BodyLabel")
		label.custom_minimum_size.x = 170
		row.add_child(label)
		var marks: ClassMarks = ClassMarks.new()
		row.add_child(marks)
		_marks.append(marks)
		box.add_child(row)


## The action gets the class that was chosen. The focus starts on the one of now.
func ask(now: HeroClass, action: Callable) -> ClassScreen:
	_start = now
	_action = action
	return self


func first_focus() -> Control:
	return _options[maxi(Session.CLASSES.find(_start), 0)]


func go_back() -> void:
	previewed.emit(Session.hero)
	stack.back()


func _show(hero: HeroClass) -> void:
	_about.text = tr(hero.about_key)
	_skill.text = "%s: %s" % [tr(&"CLASS_SKILL"), ", ".join(range(hero.skills().size()).map(func(i: int) -> String: return tr(hero.key_of(i))))] if hero.is_ready else tr(&"CLASS_NOT_READY")
	for i: int in _marks.size():
		_marks[i].count = hero.marks[i]
	if hero.is_ready:
		previewed.emit(hero)


func _choose(hero: HeroClass) -> void:
	if hero.is_ready:
		_action.call(hero)
	elif stack.effects != null:
		stack.effects.play(&"ui_denied")
