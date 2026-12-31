class_name TravelScreen
extends GameScreen
## Where to go: the places that the hero already knows, one under the other.

var _box: VBoxContainer = VBoxContainer.new()
var _first: MenuOption


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.01, 0.015, 0.025, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 0)
	center.add_child(panel)
	panel.add_child(_box)


## Each way: [its name, what happens].
## marked: the one that begins with the focus.
func ask(ways: Array[Array], title: StringName = &"TRAVEL_TITLE", marked: int = 0) -> TravelScreen:
	for child: Node in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	_box.add_child(make_label(title, &"HeadingLabel"))
	_box.add_child(HSeparator.new())
	_first = null
	for way: Array in ways:
		var option: MenuOption = make_option(way[0], _choose.bind(way[1]))
		_box.add_child(option)
		if _first == null or _box.get_child_count() == marked + 3:
			_first = option
	_box.add_child(make_option(&"TRAVEL_STAY", func() -> void: stack.back()))
	return self


func first_focus() -> Control:
	return _first


func is_overlay() -> bool:
	return true


func _choose(action: Callable) -> void:
	stack.back()
	action.call()
