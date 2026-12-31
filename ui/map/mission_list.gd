class_name MissionList
extends VBoxContainer
## Under the small map: what there is to do, and how far it is. What was done stays, faded, until the way out ends.

const DONE: Color = Color(0.66, 0.92, 0.66, 0.8)

## The contract of the bishop is told in amber.
const QUEST: Color = Color(1.0, 0.72, 0.40)

var _player: Player
var _world: OpenWorld
## For each open mission, its line and its place.
var _open: Array[Dictionary] = []


func _init() -> void:
	name = "MissionList"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 2)


func follow(player: Player, world: OpenWorld) -> void:
	_player = player
	_world = world
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_right = -MiniMap.MARGIN.x
	offset_left = offset_right - MiniMap.SIDE
	offset_top = MiniMap.MARGIN.y + MiniMap.SIDE + 10.0


func show_all(missions: Array[Dictionary]) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_open.clear()
	for mission: Dictionary in missions:
		var line: Label = GameScreen.make_label(mission["text"], &"HudLabel")
		line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		line.add_theme_font_size_override(&"font_size", 20)
		line.add_theme_constant_override(&"outline_size", 7)
		line.add_theme_color_override(&"font_outline_color", Color(0.03, 0.03, 0.04, 0.85))
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_child(line)
		if mission["is_done"]:
			line.modulate = DONE
			line.text = tr(&"MISSION_DONE") % line.text
		else:
			line.modulate = QUEST if mission.get("is_quest", false) else MiniMap.GOAL.lerp(Color.WHITE, 0.45)
			if mission["at"] != Vector2.INF:
				_open.append({"line": line, "text": line.text, "at": mission["at"]})


func _process(_delta: float) -> void:
	if _player == null or not is_visible_in_tree():
		return
	var here: Vector3 = _world.to_local(_player.global_position)
	for one: Dictionary in _open:
		(one["line"] as Label).text = "%s  ·  %d m" % [one["text"], roundi(Vector2(here.x, here.z).distance_to(one["at"]))]
