class_name XpBar
extends HudBar
## The way to the next level: ten links of dark iron that fill with old gold. The burning end is where the hero is, and the seal at the right
## end is the level that he is going to. What came with a kill enters lighter, and a new level runs over all the links as one light.

const LINKS: int = 10
const GAP: float = 3.0
const LEAN: float = 5.0
const SEAL: float = 12.0
const EMPTY: Color = Color(0.085, 0.088, 0.10, 0.95)
const EDGE: Color = Color(0.42, 0.35, 0.24, 0.55)
const OLD_GOLD: Color = Color(0.60, 0.44, 0.20)
const EMBER: Color = Color(1.0, 0.50, 0.16)
const LIGHT: Color = Color(1.0, 0.90, 0.66)
const RISE_SECONDS: float = 1.1
## From here on the last link and the seal breathe: the level is near.
const NEAR: float = 0.9

var next_level: int = 2:
	set(value):
		next_level = value
		queue_redraw()
var is_full: bool = false

var _time: float = 0.0
var _rise: float = RISE_SECONDS


## A new level.
func rise() -> void:
	_rise = 0.0


func _process(delta: float) -> void:
	super(delta)
	_time += delta
	_rise = minf(_rise + delta, RISE_SECONDS)
	# the ember never stops
	set_process(true)


func _draw() -> void:
	var wide: float = size.x - SEAL * 2.0 - 6.0
	var link: float = (wide - GAP * (LINKS - 1)) / LINKS
	var shown: float = 1.0 if is_full else part
	var before: float = shown
	var fresh: float = 0.0
	if _gift_seconds > 0.0 and not is_full:
		shown = minf(part, lerpf(_gift_from, part, smoothstep(0.0, 1.0, _gift_age / _gift_seconds)))
		before = minf(_gift_from, shown)
		fresh = 1.0 - smoothstep(1.0, 1.6, _gift_age / _gift_seconds)
	var breath: float = 0.5 + 0.5 * sin(_time * 3.2)
	var is_near: bool = part >= NEAR or is_full
	for i: int in LINKS:
		var left: float = i * (link + GAP)
		_link(left, left + link, EMPTY, EMPTY.lightened(0.05))
		var own: float = clampf(shown * LINKS - i, 0.0, 1.0)
		if own > 0.0:
			var gold: Color = OLD_GOLD.lerp(LIGHT, 0.16 * breath if is_near else 0.0)
			_link(left, left + link * own, gold, gold.lightened(0.28))
		var old: float = clampf(before * LINKS - i, 0.0, 1.0)
		if fresh > 0.0 and own > old:
			_link(left + link * old, left + link * own, Color(LIGHT, fresh), Color(LIGHT, fresh))
		var run: float = 1.0 - absf(_rise / RISE_SECONDS * (LINKS + 4.0) - i - 2.0) / 2.0
		if _rise < RISE_SECONDS and run > 0.0:
			_link(left, left + link, Color(LIGHT, run), Color(1.0, 1.0, 0.95, run))
		_edge(left, left + link)
	if not is_full and shown > 0.0:
		_ember(floorf(shown * LINKS) * (link + GAP) + fposmod(shown * LINKS, 1.0) * link, 0.75 + 0.25 * breath + fresh * 0.8)
	_seal(Vector2(size.x - SEAL, size.y * 0.5), is_near, breath)


func _shape(from: float, to: float) -> PackedVector2Array:
	return [Vector2(from + LEAN, 0.0), Vector2(to + LEAN, 0.0), Vector2(to, size.y), Vector2(from, size.y)]


func _link(from: float, to: float, low: Color, high: Color) -> void:
	if to - from > 0.3:
		draw_polygon(_shape(from, to), [high, high, low, low])


func _edge(from: float, to: float) -> void:
	var shape: PackedVector2Array = _shape(from, to)
	shape.append(shape[0])
	draw_polyline(shape, EDGE, 1.0, true)


## The end that burns.
func _ember(at: float, power: float) -> void:
	var middle: Vector2 = Vector2(at + LEAN * 0.5, size.y * 0.5)
	for ring: int in 4:
		draw_circle(middle, (11.0 - ring * 2.6) * (0.85 + power * 0.15), Color(EMBER, 0.10 * power), true, -1.0, true)
	draw_line(Vector2(at + LEAN, -1.0), Vector2(at, size.y + 1.0), Color(LIGHT, minf(power, 1.0)), 2.0, true)


func _seal(middle: Vector2, is_near: bool, breath: float) -> void:
	var shape: PackedVector2Array = [middle + Vector2(0.0, -SEAL), middle + Vector2(SEAL, 0.0), middle + Vector2(0.0, SEAL), middle + Vector2(-SEAL, 0.0)]
	draw_colored_polygon(shape, Color(0.05, 0.052, 0.062))
	shape.append(shape[0])
	var flash: float = 1.0 - _rise / RISE_SECONDS
	var line: Color = Color(0.55, 0.45, 0.29).lerp(LIGHT, maxf(flash, breath * 0.7 if is_near else 0.0))
	draw_polyline(shape, line, 1.5, true)
	var font: Font = get_theme_font(&"font", &"HudLabel")
	draw_string(font, middle + Vector2(-SEAL, 5.0), str(next_level), HORIZONTAL_ALIGNMENT_CENTER, SEAL * 2.0, 13, Color(0.91, 0.86, 0.75))
