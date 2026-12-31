class_name MapIcons
extends RefCounted
## The drawings of the two maps: a light shape with a dark edge, that is read over any ground.

## The label of the theme whose letter the maps use.
const LETTERS: StringName = &"HudHeading"
const EDGE: Color = Color(0.03, 0.03, 0.028, 0.9)
const FIRE: PackedVector2Array = [Vector2(0, -9), Vector2(1.6, -5), Vector2(4.6, -1.6), Vector2(6, 2.4), Vector2(4.6, 6.6), Vector2(0, 9), Vector2(-4.6, 6.6), Vector2(-6, 2.4), Vector2(-4.6, -1), Vector2(-2.8, -4), Vector2(-1.4, -3)]
const PLACE: PackedVector2Array = [Vector2(-8, 7), Vector2(-8, -5), Vector2(-5, -5), Vector2(-5, -2), Vector2(-2, -2), Vector2(-2, -7), Vector2(2, -7), Vector2(2, -2), Vector2(5, -2), Vector2(5, -5), Vector2(8, -5), Vector2(8, 7), Vector2(3, 7), Vector2(3, 2), Vector2(-3, 2), Vector2(-3, 7)]
const GATE: PackedVector2Array = [Vector2(-7, 8), Vector2(-7, -1), Vector2(-5, -5.8), Vector2(0, -8), Vector2(5, -5.8), Vector2(7, -1), Vector2(7, 8), Vector2(4, 8), Vector2(4, 0), Vector2(2.8, -2.8), Vector2(0, -4), Vector2(-2.8, -2.8), Vector2(-4, 0), Vector2(-4, 8)]
const CHEST: PackedVector2Array = [Vector2(-7, 6), Vector2(-7, -2), Vector2(-4.6, -5.2), Vector2(4.6, -5.2), Vector2(7, -2), Vector2(7, 6)]
const BATTLE: PackedVector2Array = [Vector2(0, -2.6), Vector2(5.4, -8), Vector2(8, -5.4), Vector2(2.6, 0), Vector2(8, 5.4), Vector2(5.4, 8), Vector2(0, 2.6), Vector2(-5.4, 8), Vector2(-8, 5.4), Vector2(-2.6, 0), Vector2(-8, -5.4), Vector2(-5.4, -8)]
const FOE: PackedVector2Array = [Vector2(0, -5.4), Vector2(5.4, 0), Vector2(0, 5.4), Vector2(-5.4, 0)]
const GOAL: PackedVector2Array = [Vector2(0, -13), Vector2(13, 0), Vector2(0, 13), Vector2(-13, 0)]
const HERO: PackedVector2Array = [Vector2(0, -11), Vector2(8, 8), Vector2(0, 3.4), Vector2(-8, 8)]
const FOE_COLOR: Color = Color(0.80, 0.20, 0.15)
const GOAL_COLOR: Color = Color(0.91, 0.706, 0.275)
const GOAL_LATER: Color = Color(0.66, 0.56, 0.33)
const HERO_COLOR: Color = Color(0.953, 0.918, 0.816)
const COLORS: Dictionary[MiniMap.Kind, Color] = {
	MiniMap.Kind.FIRE: Color(0.90, 0.54, 0.235), MiniMap.Kind.PLACE: Color(0.812, 0.776, 0.682),
	MiniMap.Kind.CHEST: Color(0.78, 0.604, 0.294), MiniMap.Kind.GATE: Color(0.624, 0.706, 0.812),
	MiniMap.Kind.BATTLE: Color(0.88, 0.40, 0.24)}
const SHAPES: Dictionary[MiniMap.Kind, PackedVector2Array] = {
	MiniMap.Kind.FIRE: FIRE, MiniMap.Kind.PLACE: PLACE, MiniMap.Kind.CHEST: CHEST, MiniMap.Kind.GATE: GATE,
	MiniMap.Kind.BATTLE: BATTLE}


static func shape(pen: CanvasItem, points: PackedVector2Array, at: Vector2, size: float, color: Color, turn: float = 0.0) -> void:
	var moved: PackedVector2Array = Transform2D(turn, Vector2.ONE * size, 0.0, at) * points
	var edge: PackedVector2Array = moved.duplicate()
	edge.append(moved[0])
	edge.append(moved[1])
	pen.draw_polyline(edge, EDGE, 4.0, true)
	pen.draw_colored_polygon(moved, color)
	pen.draw_polyline(edge, color, 0.8, true)


static func mark(pen: CanvasItem, kind: MiniMap.Kind, at: Vector2, size: float = 1.0) -> void:
	shape(pen, SHAPES[kind], at, size, COLORS[kind])
	if kind == MiniMap.Kind.CHEST:
		pen.draw_line(at + Vector2(-7, -0.4) * size, at + Vector2(7, -0.4) * size, EDGE, 1.6)
		pen.draw_rect(Rect2(at + Vector2(-1.5, -1.8) * size, Vector2(3, 4) * size), EDGE)


static func goal(pen: CanvasItem, font: Font, at: Vector2, is_first: bool, size: float = 1.0) -> void:
	size *= 1.0 if is_first else 0.78
	shape(pen, GOAL, at, size, GOAL_COLOR if is_first else GOAL_LATER)
	var letter: int = roundi(19.0 * size)
	pen.draw_string_outline(font, at + Vector2(-20.0, 6.5 * size), "!", HORIZONTAL_ALIGNMENT_CENTER, 40.0, letter, 2, Color(0.10, 0.08, 0.04))
	pen.draw_string(font, at + Vector2(-20.0, 6.5 * size), "!", HORIZONTAL_ALIGNMENT_CENTER, 40.0, letter, Color(0.10, 0.08, 0.04))


static func write(pen: CanvasItem, font: Font, foot: Vector2, text: String, letter: int, color: Color = Color(0.93, 0.91, 0.85), align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, wide: float = -1.0) -> void:
	pen.draw_string_outline(font, foot, text, align, wide, letter, 5, Color(0.03, 0.03, 0.028, 0.85))
	pen.draw_string(font, foot, text, align, wide, letter, color)
