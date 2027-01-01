class_name OnlineScreen
extends GameScreen
## The name of the player and the address of the match of a friend.

signal entered

var _nick: LineEdit = _make_field(&"NET_NICK_RULE", Net.NICK_MAX)
var _address: LineEdit = _make_field(&"", 64)
var _enter: MenuOption
var _news: Label = make_label("", &"BodyLabel")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade: TextureRect = _shade_left(0.5)
	shade.modulate.a = 0.88
	add_child(shade)
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	box.offset_left = 116
	box.offset_right = 700
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override(&"separation", 14)
	add_child(box)
	_enter = make_option(&"NET_ENTER", _call)
	_news.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# The room of two lines, so that nothing jumps when it speaks.
	_news.custom_minimum_size.y = 76.0
	for node: Control in [make_label(&"NET_TITLE", &"HeadingLabel"), HSeparator.new(), make_label(&"NET_NICK", &"CapLabel"), _nick,
			make_label(&"NET_ADDRESS", &"CapLabel"), _address, _enter, _news] as Array[Control]:
		box.add_child(node)
	_nick.text_submitted.connect(func(_text: String) -> void: _address.grab_focus())
	_address.text_submitted.connect(func(_text: String) -> void: _call())
	Net.accepted.connect(_on_accepted)
	Net.lost.connect(_on_lost)


func opened() -> void:
	_nick.text = Settings.nick
	# The nick of an account is not changed here.
	_address.text = Settings.match_address
	_wait(false)
	_news.text = ""


## Who gave up choosing a hero leaves the match too.
func returned() -> void:
	Net.leave()
	_wait(false)
	_news.text = ""


func first_focus() -> Control:
	return _nick if Settings.nick == "" else _enter


## Going back gives up the call.
func go_back() -> void:
	Net.leave()
	stack.back()


func _call() -> void:
	if Net.phase != Net.Phase.OFF:
		return
	var nick: String = Net.clean_nick(_nick.text)
	var place: Array = Net.read_address(_address.text)
	if nick == "":
		_news.text = &"NET_BAD_NICK"
		_nick.grab_focus()
		return
	if place[1] == 0:
		_news.text = &"NET_BAD_ADDRESS"
		_address.grab_focus()
		return
	_nick.text = nick
	Settings.nick = nick
	Settings.match_address = _address.text.strip_edges()
	Settings.save()
	_wait(true)
	_news.text = &"NET_CALLING"
	Net.call_server(place[0], place[1], nick)


func _on_accepted() -> void:
	if stack != null and stack.is_open(self):
		entered.emit()


func _on_lost(why: StringName) -> void:
	_wait(false)
	_news.text = why


func _wait(on: bool) -> void:
	_nick.editable = not on and not Account.is_on()
	_address.editable = not on
	_enter.disabled = on


static func _make_field(hint: StringName, most: int) -> LineEdit:
	var field: LineEdit = LineEdit.new()
	field.max_length = most
	field.placeholder_text = hint
	field.custom_minimum_size.y = 58.0
	field.add_theme_font_size_override(&"font_size", 28)
	var plain: StyleBoxFlat = StyleBoxFlat.new()
	plain.bg_color = Color(0.03, 0.04, 0.055, 0.85)
	plain.border_color = Color(0.45, 0.4, 0.32, 0.7)
	plain.border_width_bottom = 2
	plain.content_margin_left = 16.0
	plain.content_margin_right = 16.0
	field.add_theme_stylebox_override(&"normal", plain)
	field.add_theme_stylebox_override(&"read_only", plain)
	var chosen: StyleBoxFlat = plain.duplicate()
	chosen.bg_color.a = 0.0
	chosen.border_color = Color(1.0, 0.75, 0.47)
	field.add_theme_stylebox_override(&"focus", chosen)
	return field
