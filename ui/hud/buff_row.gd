class_name BuffRow
extends Control
## The buffs of one hero, each one with a clock around it. The guard also says how much of it is left.

const ART: String = "res://assets/ui/crownfall_b/efeitos/"
const GROUNDS: Dictionary[BuffData.Kind, Texture2D] = {
	BuffData.Kind.GUARD: preload(ART + "base_escudo.png"), BuffData.Kind.MIGHT: preload(ART + "base_forca.png"),
	BuffData.Kind.HASTE: preload(ART + "base_pressa.png"), BuffData.Kind.MEND: preload(ART + "base_cura.png"),
	BuffData.Kind.WARD: preload(ART + "base_forca.png"),
}
## The ward has no drawing in this set: it uses its own icon in its color.
const SIGNS: Dictionary[BuffData.Kind, Texture2D] = {
	BuffData.Kind.GUARD: preload(ART + "escudo.png"), BuffData.Kind.MIGHT: preload(ART + "forca.png"),
	BuffData.Kind.HASTE: preload(ART + "pressa.png"), BuffData.Kind.MEND: preload(ART + "cura.png"),
}
const COLORS: Dictionary[BuffData.Kind, Color] = {
	BuffData.Kind.GUARD: Color("a6ddff"), BuffData.Kind.MIGHT: Color("ffdf8d"),
	BuffData.Kind.HASTE: Color("d0b9ff"), BuffData.Kind.MEND: Color("93f4c5"),
	BuffData.Kind.WARD: Color(1.0, 0.80, 0.38),
}
const NEW_SECONDS: float = 0.3

@export var side: float = 40.0

var status: StatusComponent
## The wings of the hero of this computer, before the buffs. Null: not shown.
var wings: WingPowers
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
	if wings != null and wings.pair() != null:
		_draw_wings(Rect2(at, 0.0, side, side))
		at += side + 6.0
	for kind: BuffData.Kind in COLORS:
		var slot: StatusComponent.Slot = status.slot_of(kind)
		if slot == null:
			continue
		var fresh: float = _news.get(kind, 0.0) / NEW_SECONDS
		_draw_one(Rect2(at, 0.0, side, side).grow(side * 0.14 * fresh), slot, COLORS[kind], fresh)
		at += side + 6.0


func _draw_one(box: Rect2, slot: StatusComponent.Slot, color: Color, fresh: float) -> void:
	var kind: BuffData.Kind = slot.buff.kind
	draw_texture_rect(GROUNDS[kind], box, false)
	var room: Rect2 = box.grow(-box.size.x * 0.125)
	if SIGNS.has(kind):
		draw_texture_rect(SIGNS[kind], room, false)
	else:
		draw_texture_rect(slot.buff.icon, room.grow(-2.0), false, color)
	if fresh > 0.0:
		draw_texture_rect(SIGNS.get(kind, slot.buff.icon), room, false, Color(1.0, 1.0, 1.0, fresh))
	# The clock empties from the top, as a hand that goes around the frame.
	var left: float = float(slot.ticks) / maxi(slot.total, 1)
	var line: PackedVector2Array = _rest_of_frame(box.grow(-box.size.x * 0.045), 1.0 - left)
	if line.size() > 1:
		draw_polyline(line, color.lerp(Color.WHITE, 0.35), 2.5, true)


## The frame fills with the charge and, awake, empties with the time.
func _draw_wings(box: Rect2) -> void:
	var tint: Color = wings.pair().tint
	draw_texture_rect(GROUNDS[BuffData.Kind.GUARD], box, false, Color.WHITE if wings.is_awake() else Color(0.6, 0.6, 0.6))
	draw_texture_rect(wings.pair().icon, box.grow(-box.size.x * 0.14), false, Color.WHITE if wings.is_awake() else Color(0.72, 0.72, 0.72))
	var line: PackedVector2Array = _rest_of_frame(box.grow(-box.size.x * 0.045), 1.0 - wings.share())
	if line.size() > 1:
		draw_polyline(line, tint.lerp(Color.WHITE, 0.55 if wings.is_awake() else 0.15), 2.5, true)


## The frame with cut corners, clockwise from the top, without its first part.
func _rest_of_frame(box: Rect2, gone: float) -> PackedVector2Array:
	var cut: float = box.size.x * 0.2
	var a: Vector2 = box.position
	var b: Vector2 = box.end
	var corners: PackedVector2Array = [Vector2((a.x + b.x) * 0.5, a.y), Vector2(b.x - cut, a.y), Vector2(b.x, a.y + cut), Vector2(b.x, b.y - cut),
			Vector2(b.x - cut, b.y), Vector2(a.x + cut, b.y), Vector2(a.x, b.y - cut), Vector2(a.x, a.y + cut), Vector2(a.x + cut, a.y), Vector2((a.x + b.x) * 0.5, a.y)]
	var whole: float = 0.0
	for i: int in corners.size() - 1:
		whole += corners[i].distance_to(corners[i + 1])
	var skip: float = whole * clampf(gone, 0.0, 1.0)
	var line: PackedVector2Array = []
	for i: int in corners.size() - 1:
		var long: float = corners[i].distance_to(corners[i + 1])
		if skip >= long:
			skip -= long
			continue
		if line.is_empty():
			line.append(corners[i].move_toward(corners[i + 1], skip))
			skip = 0.0
		line.append(corners[i + 1])
	return line
