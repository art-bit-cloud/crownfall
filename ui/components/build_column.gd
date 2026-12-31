class_name BuildColumn
extends Button
## One path of the build: its name, what each point gives, ten links, and the two gifts that light up when they are reached.

const WIDE: float = 330.0
const TALL: float = 520.0
const EDGE: float = 24.0
const PAPER: Color = Color(0.89, 0.85, 0.75)
const FAINT: Color = Color(0.62, 0.59, 0.53)
const GROUND: Color = Color(0.035, 0.040, 0.050, 0.96)
const BRONZE: Color = Color("6b5a3e")

var path: int


func _init(p_path: int) -> void:
	path = p_path
	custom_minimum_size = Vector2(WIDE, TALL)
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_entered.connect(grab_focus)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _draw() -> void:
	var tint: Color = Build.COLORS[path]
	var now: int = Session.build.points[path]
	var key: String = Build.KEYS[path]
	draw_rect(Rect2(Vector2.ZERO, size), GROUND)
	draw_rect(Rect2(0.0, 0.0, size.x, 3.0), Color(tint, 1.0 if now > 0 or has_focus() else 0.35))
	draw_rect(Rect2(Vector2.ZERO, size), tint if has_focus() else BRONZE, false, 2.0 if has_focus() else 1.0)
	var head: Font = get_theme_font(&"font", &"HeadingLabel")
	var body: Font = get_theme_font(&"font", &"Label")
	var wide: float = size.x - EDGE * 2.0
	draw_string(head, Vector2(EDGE, 52.0), tr("BUILD_%s" % key), HORIZONTAL_ALIGNMENT_LEFT, wide - 60.0, 30, tint.lerp(Color.WHITE, 0.25))
	draw_string(head, Vector2(EDGE, 52.0), "%d/%d" % [now, Build.MOST], HORIZONTAL_ALIGNMENT_RIGHT, wide, 22, PAPER)
	draw_multiline_string(body, Vector2(EDGE, 84.0), tr("BUILD_%s_ABOUT" % key), HORIZONTAL_ALIGNMENT_LEFT, wide, 18, 2, FAINT)
	var link: float = (wide - 9.0 * 4.0) / Build.MOST
	for i: int in Build.MOST:
		var spot: Rect2 = Rect2(EDGE + i * (link + 4.0), 132.0, link, 14.0)
		draw_rect(spot, tint if i < now else Color(0.09, 0.095, 0.11))
		draw_rect(spot, Color(BRONZE, 0.7), false, 1.0)
	draw_string(body, Vector2(EDGE, 184.0), tr(&"BUILD_EACH"), HORIZONTAL_ALIGNMENT_LEFT, wide, 16, FAINT)
	draw_multiline_string(body, Vector2(EDGE, 208.0), tr("BUILD_%s_EACH" % key), HORIZONTAL_ALIGNMENT_LEFT, wide, 19, 3, PAPER)
	_gift(296.0, Build.FIRST_GIFT, "BUILD_%s_5" % key, now, tint, body, wide)
	_gift(406.0, Build.MOST, "BUILD_%s_10" % key, now, tint, body, wide)


func _gift(top: float, asks: int, text: String, now: int, tint: Color, font: Font, wide: float) -> void:
	var has: bool = now >= asks
	draw_line(Vector2(EDGE, top - 20.0), Vector2(EDGE + wide, top - 20.0), Color(BRONZE, 0.5), 1.0)
	var middle: Vector2 = Vector2(EDGE + 13.0, top + 10.0)
	var shape: PackedVector2Array = [middle + Vector2(0.0, -14.0), middle + Vector2(14.0, 0.0), middle + Vector2(0.0, 14.0), middle + Vector2(-14.0, 0.0)]
	draw_colored_polygon(shape, tint if has else Color(0.09, 0.095, 0.11))
	draw_string(font, middle + Vector2(-13.0, 6.0), str(asks), HORIZONTAL_ALIGNMENT_CENTER, 26.0, 15, Color(0.03, 0.03, 0.04) if has else FAINT)
	draw_multiline_string(font, Vector2(EDGE + 38.0, top + 8.0), tr(text), HORIZONTAL_ALIGNMENT_LEFT, wide - 38.0, 18, 4, PAPER if has else FAINT)
