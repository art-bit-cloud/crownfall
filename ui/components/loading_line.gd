class_name LoadingLine
extends Control
## The thin line under the words of the curtain: how much of the place is ready.

const WIDE: float = 420.0
const TALL: float = 3.0
const TRACK: Color = Color(0.55, 0.51, 0.41, 0.25)
const GOLD: Color = Color(0.86, 0.72, 0.43)

var _share: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDE, TALL)


func start() -> void:
	_share = 0.0
	queue_redraw()


## From 0 to 1. It never goes back while the curtain is there.
func reach(share: float) -> void:
	_share = clampf(maxf(share, _share), 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, TALL)), TRACK)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * _share, TALL)), GOLD)
