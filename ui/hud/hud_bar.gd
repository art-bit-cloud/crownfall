class_name HudBar
extends Control
## Bar with a dark inside and a frame, plain or made of pictures. The part just lost stays pale for a moment.

const LOST_WAIT: float = 0.35
const LOST_SPEED: float = 0.6

@export var color: Color = Color("a72b36")
@export var framed: bool = true
## With pictures, the control is only the inside. The ground and the frame go beyond it by the margin.
@export var skin_ground: Texture2D
@export var skin_fill: Texture2D
@export var skin_frame: Texture2D
@export var skin_margin: Vector2 = Vector2(10.0, 6.0)

var part: float = 1.0:
	set(value):
		value = clampf(value, 0.0, 1.0)
		if value < part:
			_wait = LOST_WAIT
		else:
			_lost = minf(_lost, value) if value >= _lost else _lost
		part = value
		set_process(true)
		queue_redraw()

## The guard of the group, as a share of the full health. It lies over the health.
var shield: float = 0.0:
	set(value):
		if not is_equal_approx(shield, value):
			shield = value
			queue_redraw()

## What was healed enters little by little, lighter than the rest.
const GIFT: Color = Color(0.50, 1.0, 0.62)

var gift_color: Color = GIFT

var _lost: float = 1.0
var _gift_from: float = 0.0
var _gift_age: float = 0.0
var _gift_seconds: float = 0.0
var _wait: float = 0.0


## share: how much of the full health came. late: seconds until it begins to enter.
func fill(share: float, late: float, seconds: float) -> void:
	_gift_from = maxf(part - share, 0.0)
	_gift_age = -late
	_gift_seconds = seconds
	set_process(true)
	queue_redraw()


## Like fill, but what comes while the last one still waits enters together with it.
func gather(share: float, late: float, seconds: float) -> void:
	if _gift_seconds > 0.0 and _gift_age < _gift_seconds:
		_gift_from = minf(_gift_from, maxf(part - share, 0.0))
		set_process(true)
		queue_redraw()
	else:
		fill(share, late, seconds)


func _process(delta: float) -> void:
	_wait -= delta
	if _gift_seconds > 0.0:
		_gift_age += delta
		# The light on what came stays a little longer than the movement.
		if _gift_age > _gift_seconds * 1.6:
			_gift_seconds = 0.0
	if _wait <= 0.0:
		_lost = maxf(move_toward(_lost, part, LOST_SPEED * delta), part)
	set_process(_wait > 0.0 or _lost > part or _gift_seconds > 0.0)
	queue_redraw()


func _draw() -> void:
	var inside: Rect2 = Rect2(Vector2.ZERO, size)
	var outside: Rect2 = inside.grow_individual(skin_margin.x, skin_margin.y, skin_margin.x, skin_margin.y)
	if skin_fill != null:
		draw_texture_rect(skin_ground, outside, false)
	else:
		draw_rect(inside, Color(0.03, 0.03, 0.036, 0.82))
	if framed:
		if skin_fill == null:
			inside = inside.grow(-3.0)
		draw_rect(Rect2(inside.position, Vector2(inside.size.x * _lost, inside.size.y)), Color(0.86, 0.78, 0.68, 0.55))
	var shown: float = part
	if _gift_seconds > 0.0:
		shown = minf(part, lerpf(_gift_from, part, smoothstep(0.0, 1.0, _gift_age / _gift_seconds)))
	var filled: Rect2 = Rect2(inside.position, Vector2(inside.size.x * shown, inside.size.y))
	if skin_fill != null:
		draw_texture_rect_region(skin_fill, filled, Rect2(Vector2.ZERO, skin_fill.get_size() * Vector2(shown, 1.0)))
	else:
		draw_rect(filled, color)
	if shown > _gift_from and _gift_seconds > 0.0:
		var come: Rect2 = Rect2(inside.position + Vector2(inside.size.x * _gift_from, 0.0), Vector2(inside.size.x * (shown - _gift_from), inside.size.y))
		draw_rect(come, Color(gift_color, 1.0 - smoothstep(1.0, 1.6, _gift_age / _gift_seconds)))
	if skin_fill == null:
		draw_rect(Rect2(filled.position, Vector2(filled.size.x, inside.size.y * 0.35)), Color(1, 1, 1, 0.10))
	elif shown > 0.0 and shown < 1.0:
		draw_rect(Rect2(maxf(filled.end.x - 2.0, 0.0), 0.0, 2.0, size.y), Color(1.0, 0.93, 0.85, 0.85))
	if shield > 0.0:
		var wide: float = inside.size.x * minf(shield, 1.0)
		var from: float = minf(filled.end.x, inside.end.x - wide)
		draw_rect(Rect2(from, inside.position.y, wide, inside.size.y), Color(0.80, 0.89, 1.0, 0.92))
		draw_rect(Rect2(from, inside.position.y, wide, inside.size.y * 0.35), Color(1, 1, 1, 0.5))
	if skin_frame != null:
		draw_texture_rect(skin_frame, outside, false)
	elif framed and skin_fill == null:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.60, 0.60, 0.61, 0.8), false, 1.5)
