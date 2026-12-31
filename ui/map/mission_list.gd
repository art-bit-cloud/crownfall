class_name MissionList
extends VBoxContainer
## Under the small map: the mission to follow now, and how far it is. The others wait their turn, and are marks on the maps.

const HIGH: float = 42.0

var _player: Player
var _world: OpenWorld
## The far end of the open line, and its place.
var _far: Label
var _at: Vector2


func _init() -> void:
	name = "MissionList"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func follow(player: Player, world: OpenWorld) -> void:
	_player = player
	_world = world
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_right = -MiniMap.MARGIN.x
	offset_left = offset_right - MiniMap.SIZE.x
	offset_top = MiniMap.MARGIN.y + MiniMap.SIZE.y + 10.0


func show_all(missions: Array[Dictionary]) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_far = null
	for mission: Dictionary in missions:
		var line: PanelContainer = _line(mission["title"])
		add_child(line)
		line.visible = _far == null and not mission["is_done"]
		if line.visible:
			_far = line.get_child(0).get_child(2)
			_at = mission["at"]


func _line(title: StringName) -> PanelContainer:
	var glass: StyleBoxFlat = StyleBoxFlat.new()
	glass.bg_color = Color(0.055, 0.051, 0.043, 0.80)
	glass.set_corner_radius_all(12)
	glass.content_margin_left = 14.0
	glass.content_margin_right = 14.0
	var line: PanelContainer = PanelContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.custom_minimum_size.y = HIGH
	line.add_theme_stylebox_override(&"panel", glass)
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 10)
	line.add_child(row)
	var gem: Control = Control.new()
	gem.custom_minimum_size.x = 14.0
	gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gem.draw.connect(func() -> void: MapIcons.shape(gem, MapIcons.FOE, Vector2(7.0, gem.size.y * 0.5), 1.1, MapIcons.GOAL_COLOR))
	row.add_child(gem)
	var name_label: Label = _label(tr(title), Color(0.93, 0.91, 0.85))
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(name_label)
	row.add_child(_label("", Color(0.79, 0.75, 0.65)))
	return line


func _label(text: String, color: Color) -> Label:
	var label: Label = GameScreen.make_label(text, MapIcons.LETTERS)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.add_theme_font_size_override(&"font_size", 18)
	label.add_theme_constant_override(&"outline_size", 3)
	label.add_theme_color_override(&"font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


func _process(_delta: float) -> void:
	if _player == null or _far == null or not is_visible_in_tree():
		return
	var here: Vector3 = _world.to_local(_player.global_position)
	_far.text = "%d m" % roundi(Vector2(here.x, here.z).distance_to(_at))
