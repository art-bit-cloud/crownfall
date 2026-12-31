class_name BuildRow
extends Button
## One attribute beside the fire: its name, what a point gives, how many it has and what it will have, forty links with a mark at each perk,
## and the two buttons to put and to take. Left and right do the same on the keys and on the controller, and run when held.

## 1 puts an improvement here, -1 takes one that was not confirmed yet.
signal stepped(way: int)

const TALL: float = 124.0
const EDGE: float = 22.0
const BOX: float = 44.0
const GAP: float = 10.0
const HOLD_SECONDS: float = 0.4
const REPEAT_SECONDS: float = 0.08
const PAPER: Color = Color("efe6d3")
const FAINT: Color = Color("a39b8b")
const GOLD: Color = Color("c9a566")
const FRESH: Color = Color("ffd37a")
const LINE: Color = Color(0.42, 0.35, 0.24, 0.65)
const EMPTY: Color = Color(0.16, 0.145, 0.115)

var stat: Build.Stat
## What a point gives to this class.
var about: String = ""
var now: int = 0
var picked: int = 0
var can_add: bool = false

var _held: int = 0
var _wait: float = 0.0
var _mouse_way: int = 0


func _init(p_stat: Build.Stat) -> void:
	stat = p_stat
	custom_minimum_size = Vector2(0.0, TALL)
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_entered.connect(grab_focus)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func tell(p_about: String, p_now: int, p_picked: int, p_can_add: bool) -> void:
	about = p_about
	now = p_now
	picked = p_picked
	can_add = p_can_add
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		_mouse_way = 0
		_held = 0
		return
	var way: int = _mouse_way
	if way == 0 and has_focus():
		way = int(_is_down(&"ui_right")) - int(_is_down(&"ui_left"))
	if way != _held:
		_held = way
		_wait = HOLD_SECONDS
	elif way != 0:
		_wait -= delta
		if _wait > 0.0:
			return
		_wait = REPEAT_SECONDS
	if way != 0:
		stepped.emit(way)


## A tap shorter than a frame counts too.
func _is_down(action: StringName) -> bool:
	return Input.is_action_pressed(action) or Input.is_action_just_pressed(action)


func _gui_input(event: InputEvent) -> void:
	if event.is_action(&"ui_left") or event.is_action(&"ui_right"):
		# The focus stays here.
		accept_event()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var at: Vector2 = (event as InputEventMouseButton).position
		_mouse_way = 0
		if event.is_pressed():
			_mouse_way = 1 if box_of(1).has_point(at) else (-1 if box_of(-1).has_point(at) else 0)
		# A click on the rest of the row only chooses it.
		grab_focus()
		accept_event()


func box_of(way: int) -> Rect2:
	var left: float = size.x - EDGE - BOX - (0.0 if way > 0 else BOX + GAP)
	return Rect2(left, (size.y - BOX) * 0.5, BOX, BOX)


func _draw() -> void:
	var is_chosen: bool = has_focus()
	if is_chosen:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.79, 0.62, 0.32, 0.10))
		draw_rect(Rect2(0.0, 0.0, 3.0, size.y), GOLD)
	var head: Font = get_theme_font(&"font", &"HeadingLabel")
	var body: Font = get_theme_font(&"font", &"Label")
	var right: float = box_of(-1).position.x - 22.0
	draw_string(head, Vector2(EDGE, 40.0), tr("BUILD_%s" % Build.KEYS[stat]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 28, PAPER)
	var after: String = str(now + picked)
	var wide: float = body.get_string_size(after, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 28).x
	draw_string(body, Vector2(right - wide, 40.0), after, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 28, FRESH if picked > 0 else PAPER)
	if picked > 0:
		var before: String = str(now)
		var from: float = right - wide - 44.0
		_arrow(Vector2(from + 8.0, 31.0), 26.0)
		var size_before: float = body.get_string_size(before, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 24).x
		draw_string(body, Vector2(from - size_before, 40.0), before, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 24, FAINT)
	draw_string(body, Vector2(EDGE, 70.0), about, HORIZONTAL_ALIGNMENT_LEFT, right - EDGE, 20, FAINT)
	_links(Vector2(EDGE, 94.0), right - EDGE)
	_sign(box_of(-1), false, picked > 0, is_chosen)
	_sign(box_of(1), true, can_add, is_chosen)


func _links(at: Vector2, wide: float) -> void:
	var step: float = wide / Build.MOST
	for i: int in Build.MOST:
		var is_perk: bool = (i + 1) % Build.STEP == 0
		var tall: float = 14.0 if is_perk else 7.0
		var tint: Color = GOLD if i < now else (FRESH if i < now + picked else (LINE if is_perk else EMPTY))
		draw_rect(Rect2(at.x + i * step, at.y - tall * 0.5, step - 2.5, tall), tint)


func _sign(box: Rect2, is_plus: bool, works: bool, is_chosen: bool) -> void:
	var tint: Color = PAPER if works else Color(FAINT, 0.35)
	draw_rect(box, Color(0.02, 0.022, 0.028, 0.9))
	draw_rect(box, GOLD if works and is_chosen else LINE, false, 1.5)
	var middle: Vector2 = box.get_center()
	draw_line(middle - Vector2(8.0, 0.0), middle + Vector2(8.0, 0.0), tint, 2.0)
	if is_plus:
		draw_line(middle - Vector2(0.0, 8.0), middle + Vector2(0.0, 8.0), tint, 2.0)


func _arrow(from: Vector2, long: float) -> void:
	var to: Vector2 = from + Vector2(long, 0.0)
	draw_line(from, to, GOLD, 1.5)
	draw_line(to, to + Vector2(-6.0, -5.0), GOLD, 1.5)
	draw_line(to, to + Vector2(-6.0, 5.0), GOLD, 1.5)
