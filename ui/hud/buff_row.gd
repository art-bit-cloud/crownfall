class_name BuffRow
extends Control
## The buffs of one hero, each one with a clock around it. The guard also says how much of it is left.

const FRAME: Color = Color(0.62, 0.58, 0.50, 0.75)
const BACK: Color = Color(0.045, 0.048, 0.056, 0.82)
const COLORS: Dictionary[BuffData.Kind, Color] = {
	BuffData.Kind.GUARD: Color(0.78, 0.88, 1.0), BuffData.Kind.MIGHT: Color(1.0, 0.97, 0.90),
	BuffData.Kind.HASTE: Color(0.45, 0.95, 1.0), BuffData.Kind.MEND: Color(0.50, 1.0, 0.62),
	BuffData.Kind.WARD: Color(1.0, 0.80, 0.38),
}
const NEW_SECONDS: float = 0.3

@export var side: float = 46.0

var status: StatusComponent
var _news: Dictionary[BuffData.Kind, float] = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func follow(p_status: StatusComponent) -> void:
	status = p_status
	status.received.connect(func(buff: BuffData, _from: StatusComponent, _heals: int) -> void: _news[buff.kind] = NEW_SECONDS)


func _process(delta: float) -> void:
	for kind: BuffData.Kind in _news.keys():
		_news[kind] -= delta
		if _news[kind] <= 0.0:
			_news.erase(kind)
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(status):
		return
	var at: float = 0.0
	for kind: BuffData.Kind in COLORS:
		var slot: StatusComponent.Slot = status.slot_of(kind)
		if slot == null:
			continue
		var fresh: float = _news.get(kind, 0.0) / NEW_SECONDS
		_draw_one(Rect2(at, 0.0, side, side).grow(side * 0.14 * fresh), slot, COLORS[kind], fresh)
		at += side + 10.0


func _draw_one(box: Rect2, slot: StatusComponent.Slot, color: Color, fresh: float) -> void:
	var middle: Vector2 = box.get_center()
	var reach: float = box.size.x * 0.5
	var left: float = float(slot.ticks) / maxi(slot.total, 1)
	draw_circle(middle, reach, BACK, true, -1.0, true)
	draw_texture_rect(slot.buff.icon, box.grow(-reach * 0.34), false, color.lerp(Color.WHITE, fresh))
	draw_arc(middle, reach - 2.0, 0.0, TAU, 40, Color(FRAME, 0.35), 3.0, true)
	# The clock empties from the top, as a hand that goes around.
	draw_arc(middle, reach - 2.0, -PI * 0.5 + TAU * (1.0 - left), PI * 1.5, 40, color, 3.5, true)
