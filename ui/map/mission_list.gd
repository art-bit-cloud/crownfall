class_name MissionList
extends VBoxContainer
## Under the small map: what there is to do now, how much is done and how far it is. The others wait their turn, and are marks on the maps.

const HIGH: float = 38.0
const MOST: int = 3
const CHAPTER: Color = Color(0.90, 0.74, 0.45)
## The contract of the bishop is told in amber.
const QUEST: Color = Color(1.0, 0.72, 0.40)

var _player: Player
var _world: OpenWorld
## For each line with a place, its far end and the place.
var _open: Array[Dictionary] = []


func _init() -> void:
	name = "MissionList"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 4)


func follow(player: Player, world: OpenWorld) -> void:
	_player = player
	_world = world
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_right = -MiniMap.MARGIN.x
	offset_left = offset_right - MiniMap.SIZE.x
	# without a world there is no small map over it
	offset_top = MiniMap.MARGIN.y + (MiniMap.SIZE.y + 34.0 if world != null else 0.0)


## chapter: its name goes over the first line.
func show_all(missions: Array[Dictionary], chapter: StringName = &"") -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_open.clear()
	if chapter != &"":
		var title: Label = _label(tr(chapter), CHAPTER)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		# without a glass under it, the letters need more dark around them against the sky
		title.add_theme_font_size_override(&"font_size", 18)
		title.add_theme_constant_override(&"outline_size", 7)
		title.add_theme_color_override(&"font_outline_color", Color(0.04, 0.035, 0.03, 0.92))
		add_child(title)
	var lines: int = 0
	for mission: Dictionary in missions:
		if mission["is_done"]:
			continue
		if lines >= MOST:
			break
		lines += 1
		var line: PanelContainer = _line(mission["text"], QUEST if mission.get("is_quest", false) else MapIcons.GOAL_COLOR)
		add_child(line)
		if mission["at"] != Vector2.INF:
			_open.append({"far": line.get_child(0).get_child(2), "at": mission["at"]})


func _line(text: String, color: Color) -> PanelContainer:
	var glass: StyleBoxFlat = StyleBoxFlat.new()
	glass.bg_color = Color(0.055, 0.051, 0.043, 0.80)
	glass.set_corner_radius_all(12)
	glass.content_margin_left = 12.0
	glass.content_margin_right = 12.0
	glass.content_margin_top = 7.0
	glass.content_margin_bottom = 7.0
	var line: PanelContainer = PanelContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.custom_minimum_size.y = HIGH
	line.add_theme_stylebox_override(&"panel", glass)
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 8)
	line.add_child(row)
	var gem: Control = Control.new()
	gem.custom_minimum_size.x = 14.0
	gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gem.draw.connect(func() -> void: MapIcons.shape(gem, MapIcons.FOE, Vector2(7.0, gem.size.y * 0.5), 1.1, color))
	row.add_child(gem)
	var name_label: Label = _label(text, Color(0.93, 0.91, 0.85))
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# a long one takes another line, and is never cut
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(name_label)
	row.add_child(_label("", Color(0.79, 0.75, 0.65)))
	return line


func _label(text: String, color: Color) -> Label:
	var label: Label = GameScreen.make_label(text, MapIcons.LETTERS)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.add_theme_font_size_override(&"font_size", 16)
	label.add_theme_constant_override(&"outline_size", 3)
	label.add_theme_color_override(&"font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


func _process(_delta: float) -> void:
	if _player == null or _open.is_empty() or not is_visible_in_tree():
		return
	var here: Vector3 = _world.to_local(_player.global_position)
	for one: Dictionary in _open:
		(one["far"] as Label).text = "%d m" % roundi(Vector2(here.x, here.z).distance_to(one["at"]))
