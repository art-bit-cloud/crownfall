extends RefCounted
## The relief of the open world, laid over the land of tools/build_world.gd: hills, hollows, faces of rock, the mountains that hold the
## valley and the ranges behind them. Where somebody walks, fights, rests or builds, the ground stays as it was, to the last bit.

const STEP: int = 2
const LEFT: int = -512
const TOP: int = 512
const WIDE: int = 513
const DEEP: int = 257
const HALF_STRIP: float = 256.0
## The steepest the enemies climb is 38 degrees; the ways that are kept stay well under it.
const WALKS: float = 0.70

## Distance to what is kept, one for each sample of the height image from z = 512 on.
var kept: PackedFloat32Array = []
## How much room there is around each of them: the longest of those distances nearby. A small gap between two places gets no hill.
var room: PackedFloat32Array = []
var links: Array[PackedVector2Array] = []

var _hill: FastNoiseLite = _noise(211, 0.0105, 3)
var _rocky: FastNoiseLite = _noise(223, 0.0125, 2)
var _bend: FastNoiseLite = _noise(227, 0.006, 2)
var _small: FastNoiseLite = _noise(229, 0.045, 3)
var _low: FastNoiseLite = _noise(233, 0.0031, 2)
var _ridge: FastNoiseLite = _noise(239, 0.0036, 5, true)
var _range: FastNoiseLite = _noise(241, 0.00085, 5, true)
var _gap: FastNoiseLite = _noise(251, 0.0009, 2)


func _init() -> void:
	# broad shoulders and not needles
	_range.fractal_gain = 0.40
	_range.fractal_weighted_strength = 0.35
	_ridge.fractal_gain = 0.44


static func _noise(number: int, often: float, octaves: int, ridged: bool = false) -> FastNoiseLite:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = number
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = often
	noise.fractal_octaves = octaves
	if ridged:
		noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	return noise


## Everything with a fixed place in the open world: x, z and the radius that stays as it was.
static func places() -> Array[Vector3]:
	var all: Array[Vector3] = [Vector3(Expedition.RUIN.x, Expedition.RUIN.y, 28.0), Vector3(Expedition.PASSAGE.x, Expedition.PASSAGE.y, 13.0),
			Vector3(FortPlan.AT.x, FortPlan.AT.y, 32.0), Vector3(Fort.TRIAL.x, Fort.TRIAL.y, 15.0), Vector3(3.0, 520.0, 16.0),
			Vector3(MageErrands.COAL_PLACE.x, MageErrands.COAL_PLACE.y, 14.0), Vector3(MageErrands.CIRCLE_PLACE.x, MageErrands.CIRCLE_PLACE.y, 16.0)]
	for pack: Array in Expedition.PACKS:
		all.append(Vector3(pack[0].x, pack[0].y, 17.0))
	for at: Vector2 in Battles.PLACES:
		all.append(Vector3(at.x, at.y, 17.0))
	for at: Vector2 in MageErrands.HERB_PLACES:
		all.append(Vector3(at.x, at.y, 14.0))
	for at: Vector2 in Secrets.PLACES:
		all.append(Vector3(at.x, at.y, 11.0))
	for at: Vector2 in WorldFires.FIRES:
		all.append(Vector3(at.x, at.y, 11.0))
	for herd: Array in Herds.PLACES:
		all.append(Vector3(herd[0].x, herd[0].y, 12.0))
	return all


static func _at(p: Vector2) -> Vector2i:
	return Vector2i(((p - Vector2(LEFT, TOP)) / STEP).round())


static func _place(x: int, z: int) -> Vector2:
	return Vector2(LEFT + x * STEP, TOP + z * STEP)


## before: the heights of the whole image. It finds how far each sample is from what stays, with a way from each place to the road.
func keep(before: PackedFloat32Array, road: PackedVector2Array, stream: PackedVector2Array) -> void:
	kept.resize(WIDE * DEEP)
	kept.fill(999.0)
	for p: Vector2 in road:
		_mark(p, 10.0)
	for p: Vector2 in stream:
		_mark(p, 10.0)
	var grid: AStarGrid2D = AStarGrid2D.new()
	grid.region = Rect2i(129, 0, 255, DEEP)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for z: int in range(0, DEEP - 1):
		for x: int in range(129, 384):
			var i: int = (z + 256 * 2) * WIDE + x
			var steep: float = maxf(absf(before[i + 1] - before[i - 1]), absf(before[mini(i + WIDE, before.size() - 1)] - before[i - WIDE])) / (STEP * 2.0)
			grid.set_point_solid(Vector2i(x, z), steep > WALKS)
			grid.set_point_weight_scale(Vector2i(x, z), 1.0 + steep * 6.0)
	for place: Vector3 in places():
		var from: Vector2 = Vector2(place.x, place.y)
		var to: Vector2 = Vector2.INF
		for p: Vector2 in road:
			if p.y > 514.0 and p.distance_to(from) < to.distance_to(from):
				to = p
		var start: Vector2i = _at(from).clamp(Vector2i(130, 1), Vector2i(382, DEEP - 3))
		grid.set_point_solid(start, false)
		var way: Array[Vector2i] = grid.get_id_path(start, _at(to))
		if way.is_empty():
			print("RELIEF no way from ", from)
		var line: PackedVector2Array = []
		for cell: Vector2i in way:
			line.append(_place(cell.x, cell.y))
		links.append(line)
	for place: Vector3 in places():
		_mark(Vector2(place.x, place.y), place.z)
	for line: PackedVector2Array in links:
		for p: Vector2 in line:
			_mark(p, 4.5)
	for z: int in range(0, DEEP):
		for x: int in WIDE:
			var i: int = z * WIDE + x
			var best: float = kept[i]
			if x > 0:
				best = minf(best, kept[i - 1] + 2.0)
			if z > 0:
				best = minf(best, kept[i - WIDE] + 2.0)
				if x > 0:
					best = minf(best, kept[i - WIDE - 1] + 2.828)
				if x < WIDE - 1:
					best = minf(best, kept[i - WIDE + 1] + 2.828)
			kept[i] = best
	for z: int in range(DEEP - 1, -1, -1):
		for x: int in range(WIDE - 1, -1, -1):
			var i: int = z * WIDE + x
			var best: float = kept[i]
			if x < WIDE - 1:
				best = minf(best, kept[i + 1] + 2.0)
			if z < DEEP - 1:
				best = minf(best, kept[i + WIDE] + 2.0)
				if x > 0:
					best = minf(best, kept[i + WIDE - 1] + 2.828)
				if x < WIDE - 1:
					best = minf(best, kept[i + WIDE + 1] + 2.828)
			kept[i] = best

	room = kept.duplicate()
	for turn: int in 11:
		var last: PackedFloat32Array = room.duplicate()
		for z: int in range(1, DEEP - 1):
			for x: int in range(1, WIDE - 1):
				var i: int = z * WIDE + x
				room[i] = maxf(maxf(maxf(last[i], last[i - 1]), maxf(last[i + 1], last[i - WIDE])), last[i + WIDE])


func _mark(p: Vector2, radius: float) -> void:
	var reach: int = ceili(radius / STEP) + 2
	var middle: Vector2i = _at(p)
	for z: int in range(maxi(middle.y - reach, 0), mini(middle.y + reach + 1, DEEP)):
		for x: int in range(maxi(middle.x - reach, 0), mini(middle.x + reach + 1, WIDE)):
			var i: int = z * WIDE + x
			kept[i] = minf(kept[i], maxf(_place(x, z).distance_to(p) - radius, 0.0))


func far_from_kept(p: Vector2) -> float:
	return _read(kept, p)


static func _read(from: PackedFloat32Array, p: Vector2) -> float:
	var at: Vector2i = _at(p)
	return from[at.y * WIDE + at.x] if at.x >= 0 and at.y >= 0 and at.x < WIDE and at.y < DEEP else 999.0


## 1 where the rock breaks out of the ground.
func rock_at(p: Vector2) -> float:
	return smoothstep(-0.02, 0.24, _rocky.get_noise_2dv(p))


## How much the ground of the valley goes up or down. far: metres to what is kept.
func rise(p: Vector2, far: float) -> float:
	if far <= 0.0:
		return 0.0
	var rock: float = rock_at(p)
	var lump: float = _hill.get_noise_2dv(p + Vector2(_bend.get_noise_2dv(p), _bend.get_noise_2dv(p + Vector2(700, 0))) * 30.0)
	var up: float = smoothstep(-0.20, 0.40, lump) * 21.0 + _small.get_noise_2dv(p) * 2.6
	up -= smoothstep(0.10, 0.42, -lump) * 7.0
	# where the rock is, the hill ends in a face; elsewhere it comes down slowly
	# a hill needs room, or it is a molehill: its top stays under half of the way to what is kept
	var space: float = _read(room, p)
	up *= smoothstep(12.0, 28.0, space)
	up = minf(up, space * 0.5) if rock < 0.5 else up
	up *= smoothstep(0.0, lerpf(clampf(up * 2.4, 14.0, 44.0), 11.0, rock), far)
	up = clampf(up, -far * 0.42, far * lerpf(0.58, 1.9, rock))
	if up > 0.0:
		var shelf: float = 5.2 + _low.get_noise_2dv(p * 3.0) * 2.0
		var part: float = up / shelf + _small.get_noise_2dv(p * 0.6) * 0.25
		up = lerpf(up, maxf((floorf(part) + smoothstep(0.38, 0.74, part - floorf(part))) * shelf, 0.0), rock * 0.85 * smoothstep(1.0, 8.0, far))
	return up * smoothstep(514.0, 552.0, p.y)


## What stands around the valley and is never walked: its own walls, a range behind them and the great mountains at the end of the sight.
func mountains(p: Vector2, far: float) -> float:
	var q: Vector2 = p + Vector2(_bend.get_noise_2dv(p * 0.7), _bend.get_noise_2dv(p * 0.7 + Vector2(300, 90))) * 70.0
	var high: float = 0.0
	var side: float = absf(q.x)
	var south: float = smoothstep(1012.0, 1230.0, q.y) * (1.0 - smoothstep(1560.0, 1950.0, q.y))
	var walls: float = smoothstep(212.0, 390.0, side) * (1.0 - smoothstep(640.0, 1050.0, side)) * smoothstep(548.0, 760.0, p.y) * (1.0 - smoothstep(1500.0, 1950.0, q.y))
	walls = maxf(walls, south * (1.0 - smoothstep(560.0, 1050.0, side)))
	if walls > 0.0:
		var crest: float = 0.5 + 0.5 * _ridge.get_noise_2dv(q)
		# some of it is low, and there the ranges behind are seen
		var tall: float = lerpf(0.30, 1.0, smoothstep(-0.30, 0.30, _low.get_noise_2dv(p)))
		# the valley goes on to the south between two shoulders
		tall *= lerpf(1.0, 0.22, (1.0 - smoothstep(70.0, 190.0, absf(q.x + 30.0))) * smoothstep(980.0, 1060.0, p.y))
		high += walls * tall * (26.0 + 128.0 * crest) * smoothstep(0.0, 34.0, far)
	var out: float = (p - p.clamp(Vector2(-512, -512), Vector2(512, 1024))).length()
	if out > 150.0:
		var line: float = 0.5 + 0.5 * _range.get_noise_2dv(p + Vector2(_bend.get_noise_2dv(p * 0.2), _bend.get_noise_2dv(p * 0.2 + Vector2(60, 0))) * 160.0)
		var second: float = 0.5 + 0.5 * _ridge.get_noise_2dv(p * 0.55 + Vector2(4000, 0))
		var open: float = lerpf(0.35, 1.0, smoothstep(-0.25, 0.25, _gap.get_noise_2dv(p)))
		high += smoothstep(250.0, 900.0, out) * (1.0 - smoothstep(1300.0, 1900.0, out)) * open * (50.0 + 270.0 * second * lerpf(0.6, 1.0, line))
		high += smoothstep(1500.0, 2700.0, out) * lerpf(0.55, 1.0, open) * (150.0 + 700.0 * smoothstep(0.0, 1.05, line))
	return high


## The height of a place out of the height image. raw: the land there without mountains.
func beyond(p: Vector2, raw: float) -> float:
	var aside: float = (1.0 - smoothstep(256.0, 420.0, absf(p.x))) * (1.0 - smoothstep(1024.0, 1200.0, p.y))
	return raw + (rise(p, 999.0) * aside if aside > 0.0 and p.y > TOP else 0.0) + mountains(p, 999.0)


## Places where the hero can fall into and never walk out of, as samples of the strip (257 x 257). He walks up to 45 degrees.
static func traps(heights: PackedFloat32Array, first: int) -> PackedInt32Array:
	const SIDE: int = 257
	var steep: PackedByteArray = []
	steep.resize(SIDE * SIDE)
	var high: PackedFloat32Array = []
	high.resize(SIDE * SIDE)
	for z: int in SIDE:
		for x: int in SIDE:
			high[z * SIDE + x] = heights[(z + first) * WIDE + 128 + x]
	for z: int in range(1, SIDE - 1):
		for x: int in range(1, SIDE - 1):
			var i: int = z * SIDE + x
			steep[i] = int(Vector2(high[i + 1] - high[i - 1], high[i + SIDE] - high[i - SIDE]).length() / (STEP * 2.0) > 0.95)
	# from the road outwards, with every step that he can take; then again against the steps, for who can come back
	var seen: Array[PackedByteArray] = [PackedByteArray(), PackedByteArray()]
	for turn: int in 2:
		seen[turn].resize(SIDE * SIDE)
		var line: PackedInt32Array = [8 * SIDE + 129]
		seen[turn][line[0]] = 1
		var next: int = 0
		while next < line.size():
			var i: int = line[next]
			next += 1
			var x: int = i % SIDE
			var z: int = i / SIDE
			if x < 2 or z < 1 or x > SIDE - 3 or z > SIDE - 3:
				continue
			for other: int in [i - 1, i + 1, i - SIDE, i + SIDE]:
				if seen[turn][other] == 1:
					continue
				var from: int = i if turn == 0 else other
				var to: int = other if turn == 0 else i
				if high[to] <= high[from] or (steep[from] == 0 and steep[to] == 0):
					seen[turn][other] = 1
					line.append(other)
	var found: PackedInt32Array = []
	for i: int in SIDE * SIDE:
		if seen[0][i] == 1 and seen[1][i] == 0 and i % SIDE > 3 and i % SIDE < SIDE - 4 and i / SIDE > 1 and i / SIDE < SIDE - 5:
			found.append(i)
	return found
