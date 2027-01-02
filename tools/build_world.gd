extends "res://tools/build_field.gd"
## Builds the first stretch of the open world: 512 x 512 m to the south of the field, joined to its edge. The field itself is only read.
## One height and one mask image hold the field and the stretch together; the ground, the trees and the paths of the enemies are cut in pieces
## of 128 m that the game loads around the hero. The same seed always gives the same world.
## Usage: godot --path . --windowed --position 6000,200 --resolution 320x180 -s res://tools/build_world.gd   (with a window: the far trees are photographed)
## With "-- check" at the end nothing is saved: it only prints the mark of the heights. With "-- relief" (it may be --headless) it also draws the
## lay of the land, before and after the relief, in build/captures.
## With "-- quick" the masks stay as they are: they do not depend on the heights.
## Then tools/build_fort.gd, because the ways around the fort are made over this ground.

const PLACE: String = "res://assets/map/world/"
const LAND: Rect2i = Rect2i(-512, -512, 1024, 1536)
const STRIP: Rect2i = Rect2i(-256, 512, 512, 512)
const WIDE: int = 513
const LONG: int = 769
const SIDE: int = 257
const PIECE: int = 128
const TRAIL: Array[Vector2] = [Vector2(4, 500), Vector2(3, 516), Vector2(-3, 542), Vector2(-20, 578), Vector2(-31, 614), Vector2(-12, 652), Vector2(9, 686), Vector2(14, 714), Vector2(4, 748), Vector2(-24, 782), Vector2(-20, 812), Vector2(8, 834), Vector2(34, 846)]
const STREAM: Array[Vector2] = [Vector2(-262, 772), Vector2(-206, 758), Vector2(-150, 768), Vector2(-104, 742), Vector2(-52, 722), Vector2(14, 714), Vector2(66, 730), Vector2(112, 706), Vector2(168, 716), Vector2(214, 696), Vector2(262, 702)]
const RUIN: Vector2 = Vector2(40, 864)
const RUIN_TURN: float = 0.16
const CAMP: Vector2 = Vector2(-22, 640)
## Kept open for the two fights: the place and its radius.
const GLADES: Array[Vector3] = [Vector3(-20, 790, 15), Vector3(40, 864, 24), Vector3(-22, 640, 9), Vector3(14, 714, 9), Vector3(3, 520, 12)]
const WATER_WIDE: float = 4.6

var _stream_at: PackedVector2Array = []
## Loaded only when the build runs: it reads the places of the game, and those need the autoloads.
var _relief: RefCounted
## tools/world_flora.gd and what it knows of the ground.
var _flora: GDScript
var _climate: RefCounted
## The heights without the relief: where each plant and each rock stands is still chosen by them, so that none changes its place.
var _before: PackedFloat32Array = []
var _level: PackedFloat32Array = []
var _hills: FastNoiseLite = _noise(91, 0.0085, 4)
var _cliff: FastNoiseLite = _noise(17, 0.021, 3)
var _bend: FastNoiseLite = _noise(63, 0.011, 2)
var _thick: FastNoiseLite = _noise(29, 0.022, 3)
var _ruin_high: float = 0.0
## What stops the hero, for the small map: circles (x, z, radius), and the walls as pairs of points.
var _solid: PackedVector3Array = []
var _walls: PackedVector2Array = []
var _pieces: Dictionary[Vector2i, Node3D] = {}
var _bodies: Dictionary[Vector2i, StaticBody3D] = {}
var _hollows: PackedFloat32Array = []


func _run() -> void:
	_chance.seed = 41
	DirAccess.make_dir_recursive_absolute(PLACE)
	_road_at = _curve(TRAIL)
	_stream_at = _curve(STREAM)
	_measure()
	print("WORLD_HEIGHTS ", _heights.to_byte_array().hex_encode().md5_text())
	if OS.get_cmdline_user_args().has("relief"):
		_draw_relief()
	if OS.get_cmdline_user_args().has("check") or OS.get_cmdline_user_args().has("relief"):
		quit()
		return
	_flora = load("res://tools/world_flora.gd")
	_climate = _flora.Climate.new(self, _relief)
	_world = Node3D.new()
	root.add_child(_world)
	_save_height()
	_save_road()
	_find_hollows()
	if not OS.get_cmdline_user_args().has("quick"):
		_paint_masks()
	_paint_way()
	_start_pieces()
	_ruin()
	_boulders()
	var trees: Array[Array] = _forest()
	_outcrops(trees)
	_undergrowth(trees)
	_fallen(trees)
	_litter()
	await _photograph()
	_far_things(trees)
	_water()
	_draw_map()
	_finish_pieces()
	print("WORLD_DONE")
	quit()


func _curve(points: Array[Vector2]) -> PackedVector2Array:
	var line: PackedVector2Array = []
	for i: int in points.size() - 1:
		var before: Vector2 = points[maxi(i - 1, 0)]
		var after: Vector2 = points[mini(i + 2, points.size() - 1)]
		var steps: int = ceili(points[i].distance_to(points[i + 1]) / 0.8)
		for k: int in steps:
			line.append(points[i].cubic_interpolate(points[i + 1], before, after, float(k) / steps))
	line.append(points[-1])
	return line


static func _near(line: PackedVector2Array, p: Vector2, step: int = 2) -> Vector2:
	var best: float = INF
	var at: int = 0
	for k: int in range(0, line.size(), step):
		var far: float = line[k].distance_squared_to(p)
		if far < best:
			best = far
			at = k
	return Vector2(sqrt(best), at)


## The lay of the land around the stretch, before the water. Where it meets the field it is still the land of the field.
func _lay_of(p: Vector2) -> float:
	var old: float = _raw(p)
	var share: float = smoothstep(512.0, 596.0, p.y) * (1.0 - smoothstep(1040.0, 1400.0, p.y)) * (1.0 - smoothstep(300.0, 620.0, absf(p.x)))
	if share <= 0.0:
		return old
	var q: Vector2 = p + Vector2(_bend.get_noise_2dv(p), _bend.get_noise_2dv(p + Vector2(500, 0))) * 34.0
	var high: float = 3.0 + _hills.get_noise_2dv(q) * 13.0 + _bumps.get_noise_2dv(p) * 0.45
	# two walls of rock hold the valley, and close it at the end
	var aside: float = absf(q.x + 6.0)
	var ridge: float = 1.0 - absf(_cliff.get_noise_2dv(q))
	var wall: float = maxf(smoothstep(104.0, 176.0, aside), smoothstep(906.0, 962.0, q.y))
	high += wall * (15.0 + 13.0 * ridge)
	# shelves: the rock breaks in steps and not in one slope
	var shelf: float = 7.0
	var part: float = high / shelf
	high = lerpf(high, (floorf(part) + smoothstep(0.30, 0.72, part - floorf(part))) * shelf, wall * 0.75)
	return lerpf(old, high, share)


func _at_strip(x: int, z: int) -> int:
	return (z * SIDE) + x


func _measure() -> void:
	_heights.resize(WIDE * LONG)
	var old: PackedFloat32Array = (load(OUT + "height.res") as Texture2D).get_image().get_data().to_float32_array()
	for i: int in old.size():
		_heights[i] = old[i]
	var land: PackedFloat32Array = []
	land.resize(SIDE * SIDE)
	for z: int in SIDE:
		for x: int in SIDE:
			land[_at_strip(x, z)] = _lay_of(Vector2(STRIP.position) + Vector2(x, z) * STEP)
	_rain(land)
	_cut_stream(land)
	_level_places(land)
	for z: int in range(WIDE, LONG):
		for x: int in WIDE:
			var p: Vector2 = Vector2(LAND.position) + Vector2(x, z) * STEP
			_heights[z * WIDE + x] = land[_at_strip((x - 128), z - 512)] if absf(p.x) <= 256.0 else _lay_of(p)
	_before = _heights.duplicate()
	_spikes("before the relief")
	_raise()


## The relief over it all. What the rain takes from the new hills is taken here too, but never from what is kept.
func _raise() -> void:
	_relief = (load("res://tools/world_relief.gd") as GDScript).new()
	_relief.keep(_before, _road_at, _stream_at)
	var land: PackedFloat32Array = []
	land.resize(SIDE * SIDE)
	for z: int in range(1, SIDE):
		for x: int in WIDE:
			var p: Vector2 = Vector2(LAND.position) + Vector2(x, z + 512) * STEP
			var i: int = (z + 512) * WIDE + x
			var far: float = _relief.far_from_kept(p)
			_heights[i] += _relief.rise(p, far) * (1.0 - smoothstep(256.0, 420.0, absf(p.x))) + _relief.mountains(p, far)
			# no hollow goes under the water beside it
			var water: Vector2 = _near(_stream_at, p, 4)
			if water.x < 60.0:
				_heights[i] = maxf(_heights[i], minf(_before[i], _level[int(water.y)] + 0.8))
	for z: int in SIDE:
		for x: int in SIDE:
			land[_at_strip(x, z)] = _heights[(z + 512) * WIDE + 128 + x]
	_spikes("relief")
	_rain(land)
	for z: int in range(1, SIDE):
		for x: int in SIDE:
			var i: int = (z + 512) * WIDE + 128 + x
			var far: float = _relief.kept[z * WIDE + 128 + x]
			_heights[i] = lerpf(_heights[i], land[_at_strip(x, z)], smoothstep(0.0, 10.0, far) * smoothstep(514.0, 530.0, 512.0 + z * STEP))
	_spikes("rain")
	_blunt()
	_open_traps()
	_blunt()
	print("RELIEF places without a way out at the end: ", _relief.traps(_heights, 512).size())
	_spikes("done")


## The drops of _rain leave their earth on single samples, and with one each 2 m that is a pyramid. Here no sample stands much over the ones
## around it, so that the tops become round; the pits are filled less. Of what is kept only the needles
## come down, and never the road, the ruin, the fort or where somebody stands.
func _blunt() -> void:
	const TOP: float = 0.5
	const PIT: float = 0.9
	var hold: PackedFloat32Array = []
	hold.resize(SIDE * SIDE)
	for z: int in range(1, SIDE - 1):
		for x: int in SIDE:
			hold[z * SIDE + x] = smoothstep(0.0, 5.0, _relief.kept[z * WIDE + 128 + x]) * smoothstep(514.0, 530.0, 512.0 + z * STEP)
	# 1 where a needle of what is kept may come down
	var near: PackedFloat32Array = []
	near.resize(SIDE * SIDE)
	var places: Array[Vector3] = _relief.places()
	for z: int in range(1, SIDE - 1):
		for x: int in SIDE:
			if hold[z * SIDE + x] >= 1.0:
				continue
			var p: Vector2 = Vector2(STRIP.position) + Vector2(x, z) * STEP
			var free: float = smoothstep(514.0, 530.0, p.y) * smoothstep(5.0, 9.0, minf(_near(_road_at, p).x, _near(_stream_at, p).x))
			for place: Vector3 in places:
				var clear: float = place.z if place.z > 20.0 else 6.0
				free *= smoothstep(clear, clear + 3.0, p.distance_to(Vector2(place.x, place.y)))
			near[z * SIDE + x] = free
	for turn: int in 90:
		var moved: int = 0
		for z: int in range(1, SIDE - 1):
			for x: int in SIDE:
				if hold[z * SIDE + x] <= 0.0 and near[z * SIDE + x] <= 0.0:
					continue
				var i: int = (z + 512) * WIDE + 128 + x
				var over: float = _heights[i] - (_heights[i - 1] + _heights[i + 1] + _heights[i - WIDE] + _heights[i + WIDE] + _heights[i - WIDE - 1] + _heights[i - WIDE + 1] + _heights[i + WIDE - 1] + _heights[i + WIDE + 1]) * 0.125
				var much: float = maxf(over - TOP, 0.0) + minf(over + PIT, 0.0)
				much = lerpf(maxf(over - TOP * 1.6, 0.0) * near[z * SIDE + x], much, hold[z * SIDE + x])
				if absf(much) > 0.02:
					_heights[i] -= much
					moved += 1
		if moved < 20:
			break


func _spikes(title: String) -> void:
	(load("res://tools/relief_spikes.gd") as GDScript).report(title, _heights)


## Wherever the hero could fall and not walk out, the ground goes back to what it was, a little more each time.
func _open_traps() -> void:
	var old: PackedInt32Array = _relief.traps(_before, 512)
	print("RELIEF places without a way out before: ", old.size())
	for turn: int in 14:
		var shut: PackedInt32Array = _relief.traps(_heights, 512)
		print("RELIEF places without a way out: ", shut.size())
		var share: Dictionary[int, float] = {}
		for i: int in shut:
			if old.has(i):
				continue
			for z: int in range(-6, 7):
				for x: int in range(-6, 7):
					var at: Vector2i = Vector2i(i % SIDE + x, i / SIDE + z)
					if at.x >= 0 and at.y > 0 and at.x < SIDE and at.y < SIDE:
						share[at.y * SIDE + at.x] = maxf(share.get(at.y * SIDE + at.x, 0.0), 0.5 * (1.0 - smoothstep(1.0, 6.5, Vector2(x, z).length())))
		if share.is_empty():
			return
		for i: int in share:
			var k: int = (i / SIDE + 512) * WIDE + 128 + i % SIDE
			_heights[k] = lerpf(_heights[k], _before[k], share[i])


func _draw_relief() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	var now: PackedFloat32Array = _heights
	for turn: int in 2:
		_heights = [_before, now][turn]
		var image: Image = Image.create(1024, 1024, false, Image.FORMAT_RGB8)
		var steep: Array[int] = [0, 0, 0]
		var low: float = INF
		var top: float = -INF
		for z: int in 1024:
			for x: int in 1024:
				var p: Vector2 = Vector2(-256.0, 512.0) + Vector2(x, z) * 0.5
				var up: Vector3 = _slope(p, 1.0)
				var light: float = clampf(up.dot(Vector3(-0.55, 0.62, -0.55)), 0.0, 1.0)
				var color: Color = Color(0.42, 0.55, 0.30).lerp(Color(0.85, 0.80, 0.70), clampf(_high(p) / 60.0, 0.0, 1.0))
				if up.y < 0.72:
					color = Color(0.62, 0.55, 0.52)
				if turn == 1 and _relief.far_from_kept(p) <= 0.0:
					color = color.lerp(Color(0.95, 0.75, 0.25), 0.35)
				if _near(_stream_at, p, 6).x < 4.0:
					color = Color(0.3, 0.5, 0.8)
				image.set_pixel(x, z, color * (0.25 + light))
				steep[0 if up.y > 0.94 else (1 if up.y > 0.72 else 2)] += 1
				low = minf(low, _high(p))
				top = maxf(top, _high(p))
		image.save_png("res://build/captures/relevo_%s.png" % ["antes", "depois"][turn])
		print("RELIEF %s: %.1f to %.1f m; flat %.0f%%, slope %.0f%%, rock %.0f%%" % [["before", "after"][turn], low, top, steep[0] / 10485.76, steep[1] / 10485.76, steep[2] / 10485.76])
	var moved: int = 0
	for z: int in range(1, SIDE):
		for x: int in range(128, 385):
			moved += int(_relief.kept[z * WIDE + x] > 0.0)
			if _relief.kept[z * WIDE + x] <= 0.0 and _before[(z + 512) * WIDE + x] != now[(z + 512) * WIDE + x]:
				print("RELIEF moved what is kept at ", x, " ", z)
				return
	print("RELIEF free for it: %.0f%%" % (moved * 100.0 / (SIDE * SIDE)))


## Drops that run down, take earth from the steep places and leave it in the flat ones. Not at the rims, which meet other land.
func _rain(land: PackedFloat32Array) -> void:
	var drops: RandomNumberGenerator = RandomNumberGenerator.new()
	drops.seed = 77
	for n: int in 52000:
		var p: Vector2 = Vector2(drops.randf_range(3.0, SIDE - 4.0), drops.randf_range(3.0, SIDE - 4.0))
		var way: Vector2 = Vector2.ZERO
		var speed: float = 1.0
		var water: float = 1.0
		var load_now: float = 0.0
		for step: int in 34:
			var x: int = int(p.x)
			var z: int = int(p.y)
			var f: Vector2 = p - Vector2(x, z)
			var i: int = z * SIDE + x
			var a: float = land[i]
			var b: float = land[i + 1]
			var c: float = land[i + SIDE]
			var d: float = land[i + SIDE + 1]
			var slope: Vector2 = Vector2(lerpf(b - a, d - c, f.y), lerpf(c - a, d - b, f.x))
			var here: float = lerpf(lerpf(a, b, f.x), lerpf(c, d, f.x), f.y)
			way = way * 0.12 - slope * 0.88
			if way.length_squared() < 0.000001:
				break
			way = way.normalized()
			p += way
			if p.x < 3.0 or p.y < 3.0 or p.x > SIDE - 4.0 or p.y > SIDE - 4.0:
				break
			var k: int = int(p.y) * SIDE + int(p.x)
			var g: Vector2 = p - Vector2(int(p.x), int(p.y))
			var fall: float = here - lerpf(lerpf(land[k], land[k + 1], g.x), lerpf(land[k + SIDE], land[k + SIDE + 1], g.x), g.y)
			var can: float = maxf(fall, 0.02) * speed * water * 1.5
			var change: float
			if fall < 0.0:
				change = minf(-fall, load_now)
			elif load_now > can:
				change = (load_now - can) * 0.25
			else:
				change = -minf((can - load_now) * 0.22, fall * 0.5)
			load_now -= change
			var edge: float = minf(minf(x, SIDE - 1 - x), minf(z, SIDE - 1 - z))
			change *= smoothstep(4.0, 16.0, edge)
			land[i] += change * (1.0 - f.x) * (1.0 - f.y)
			land[i + 1] += change * f.x * (1.0 - f.y)
			land[i + SIDE] += change * (1.0 - f.x) * f.y
			land[i + SIDE + 1] += change * f.x * f.y
			speed = sqrt(maxf(speed * speed + fall * 0.8, 0.05))
			water *= 0.965


static func _read(land: PackedFloat32Array, p: Vector2) -> float:
	var at: Vector2 = ((p - Vector2(STRIP.position)) / STEP).clampf(0.0, SIDE - 1.001)
	var i: int = int(at.y) * SIDE + int(at.x)
	return lerpf(lerpf(land[i], land[i + 1], fposmod(at.x, 1.0)), lerpf(land[i + SIDE], land[i + SIDE + 1], fposmod(at.x, 1.0)), fposmod(at.y, 1.0))


## The water never climbs: its level at each place is the lowest so far. Its bed is shallow enough to walk.
func _cut_stream(land: PackedFloat32Array) -> void:
	var low: float = INF
	_level.resize(_stream_at.size())
	for i: int in _stream_at.size():
		low = minf(low - 0.002, _read(land, _stream_at[i]) - 0.9)
		_level[i] = low
	for z: int in SIDE:
		for x: int in SIDE:
			var p: Vector2 = Vector2(STRIP.position) + Vector2(x, z) * STEP
			var found: Vector2 = _near(_stream_at, p)
			var far: float = found.x + _bumps.get_noise_2dv(p * 1.6) * 2.0
			var level: float = _level[int(found.y)]
			if far < 46.0:
				var i: int = _at_strip(x, z)
				# the banks open, more where the land is low
				land[i] = lerpf(minf(land[i], level + 0.35 + maxf(far - 5.0, 0.0) * 0.55), land[i], smoothstep(14.0, 46.0, far))
				land[i] = lerpf(level - 0.42, land[i], smoothstep(2.6, 6.4, far))


## Flat where somebody fights, and the road level from side to side.
func _level_places(land: PackedFloat32Array) -> void:
	_ruin_high = _read(land, RUIN) + 1.2
	var from: PackedFloat32Array = land.duplicate()
	for z: int in SIDE:
		for x: int in SIDE:
			var p: Vector2 = Vector2(STRIP.position) + Vector2(x, z) * STEP
			var i: int = _at_strip(x, z)
			land[i] = lerpf(_ruin_high, land[i], smoothstep(18.0, 46.0, p.distance_to(RUIN)))
			for glade: Vector3 in [GLADES[0], GLADES[2]]:
				var middle: Vector2 = Vector2(glade.x, glade.y)
				land[i] = lerpf(lerpf(_read(from, middle), land[i], 0.25), land[i], smoothstep(glade.z * 0.6, glade.z * 1.9, p.distance_to(middle)))
	# the height along the road, without its small steps
	var along: PackedFloat32Array = []
	for p: Vector2 in _road_at:
		along.append(_read(land, p) if p.y > 512.0 else _old_high(p))
	for turn: int in 5:
		var smooth: PackedFloat32Array = along.duplicate()
		for i: int in along.size():
			var sum: float = 0.0
			var many: int = 0
			for k: int in range(maxi(i - 9, 0), mini(i + 10, along.size())):
				sum += along[k]
				many += 1
			smooth[i] = sum / many
		along = smooth
	for z: int in SIDE:
		for x: int in SIDE:
			var p: Vector2 = Vector2(STRIP.position) + Vector2(x, z) * STEP
			var found: Vector2 = _near(_road_at, p)
			if found.x > 11.0:
				continue
			var i: int = _at_strip(x, z)
			var wet: float = 1.0 - smoothstep(6.0, 13.0, _near(_stream_at, p).x)
			var share: float = (1.0 - smoothstep(2.4, 11.0, found.x)) * smoothstep(513.0, 540.0, p.y) * (1.0 - wet)
			land[i] = lerpf(land[i], along[int(found.y)] - 0.10, share)
	# the first line is the last one of the field, to the last bit
	for x: int in SIDE:
		land[x] = _heights[512 * WIDE + 128 + x]


func _old_high(p: Vector2) -> float:
	var at: Vector2 = (p + Vector2.ONE * HALF) / STEP
	return _heights[int(at.y) * WIDE + int(at.x)]


func _high(p: Vector2) -> float:
	var at: Vector2 = ((p - Vector2(LAND.position)) / STEP).clamp(Vector2.ZERO, Vector2(WIDE - 1.001, LONG - 1.001))
	var i: int = int(at.y) * WIDE + int(at.x)
	return lerpf(lerpf(_heights[i], _heights[i + 1], fposmod(at.x, 1.0)), lerpf(_heights[i + WIDE], _heights[i + WIDE + 1], fposmod(at.x, 1.0)), fposmod(at.y, 1.0))


func _save_height() -> void:
	var image: Image = Image.create_from_data(WIDE, LONG, false, Image.FORMAT_RF, _heights.to_byte_array())
	ResourceSaver.save(ImageTexture.create_from_image(image), PLACE + "height.res", ResourceSaver.FLAG_COMPRESS)


## The road as the small map draws it.
func _save_road() -> void:
	var line: Curve2D = Curve2D.new()
	for i: int in range(0, _road_at.size(), 4):
		line.add_point(_road_at[i])
	ResourceSaver.save(line, PLACE + "road.res", ResourceSaver.FLAG_COMPRESS)


## The mask of the field with the stretch below it, and the life of the wood: r damp, g under the trees, b gravel, a how green.
func _paint_masks() -> void:
	var old: Image = (load(OUT + "mask.res") as Texture2D).get_image()
	var mask: Image = Image.create(LAND.size.x, LAND.size.y, false, Image.FORMAT_RGBA8)
	mask.fill(Color(1.0, 0.0, 0.0, 0.0))
	mask.blit_rect(old, Rect2i(0, 0, 1024, 1024), Vector2i.ZERO)
	var life: Image = Image.create(512, 512, false, Image.FORMAT_RGBA8)
	var tall: FastNoiseLite = _noise(51, 0.03, 3)
	var bloom: FastNoiseLite = _noise(77, 0.055, 2)
	var bite: FastNoiseLite = _noise(83, 0.13, 3)
	for z: int in 512:
		for x: int in 512:
			var p: Vector2 = Vector2(STRIP.position) + Vector2(x + 0.5, z + 0.5)
			var road: float = _near(_road_at, p, 3).x
			var water: float = _near(_stream_at, p, 3).x + _bumps.get_noise_2dv(p * 1.6) * 2.0
			var wood: float = _wood_at(p) * smoothstep(3.0, 8.0, road)
			var begin: float = smoothstep(500.0, 540.0, p.y)
			var ruin: float = 1.0 - smoothstep(6.0, 15.0, p.distance_to(RUIN) + _bumps.get_noise_2dv(p * 2.0) * 5.0)
			var camp: float = 1.0 - smoothstep(1.6, 4.0, p.distance_to(CAMP))
			# no hand drew the edge of the road: the grass comes in, and the feet go out
			var edge: float = maxf(road + bite.get_noise_2dv(p) * 1.5 * begin, 0.0)
			var worn: float = maxf(maxf((1.0 - smoothstep(0.8, 2.6, edge)) * lerpf(0.3, 0.95, begin), ruin * 0.62), camp * 0.95)
			var gravel: float = 1.0 - smoothstep(3.6, 7.0, water)
			var high: float = (0.62 + tall.get_noise_2dv(p) * 0.75) * (1.0 - 0.72 * (1.0 - smoothstep(1.6, 4.6, edge)))
			high += (_climate.lush(p) - 0.5) * 0.45 * begin
			high *= lerpf(1.0, 0.42, wood) * (1.0 - ruin * 0.55) * (1.0 - gravel) * (1.0 - _climate.rocky(p) * 0.45)
			high *= 1.0 - 0.85 * smoothstep(0.25, 0.7, _hollow_at(p))
			# where there is a fight the grass stays under the knee
			high = lerpf(minf(high, 0.42), high, lerpf(1.0, _climate.open_at(p), begin))
			if gravel > 0.5:
				worn = 1.0
			var flowers: float = smoothstep(0.20, 0.50, bloom.get_noise_2dv(p)) * (1.0 - worn) * 0.75 * (1.0 - wood) * (1.0 - gravel)
			mask.set_pixel(x + 256, z + 1024, Color(worn, 1.0 - smoothstep(1.5, 7.0, road), clampf(high, 0.0, 1.0), flowers))
			life.set_pixel(x, z, Color(1.0 - smoothstep(3.4, 9.0, water), wood * smoothstep(520.0, 590.0, p.y), gravel, _climate.lush(p)))
	ResourceSaver.save(ImageTexture.create_from_image(mask), PLACE + "mask.res", ResourceSaver.FLAG_COMPRESS)
	life.generate_mipmaps()
	ResourceSaver.save(ImageTexture.create_from_image(life), PLACE + "life.res", ResourceSaver.FLAG_COMPRESS)


## Where water would stay after the rain: every closed hollow of the ground is filled to its brim, and then only its deepest part counts.
## 0 dry, 1 at the bottom. In squares of 2 m, as the heights.
func _find_hollows() -> void:
	var land: PackedFloat32Array = []
	for z: int in SIDE:
		for x: int in SIDE:
			land.append(_heights[_at_strip(x, z)])
	var full: PackedFloat32Array = []
	full.resize(land.size())
	full.fill(INF)
	for i: int in SIDE:
		for k: int in [i, i + (SIDE - 1) * SIDE, i * SIDE, i * SIDE + SIDE - 1]:
			full[k] = land[k]
	var has_changed: bool = true
	var rounds: int = 0
	while has_changed and rounds < 60:
		has_changed = false
		rounds += 1
		for step: int in [1, -1]:
			for n: int in SIDE * SIDE:
				var i: int = n if step == 1 else SIDE * SIDE - 1 - n
				var x: int = i % SIDE
				var z: int = i / SIDE
				if x == 0 or z == 0 or x == SIDE - 1 or z == SIDE - 1 or full[i] <= land[i]:
					continue
				var least: float = minf(minf(minf(full[i - 1], full[i + 1]), minf(full[i - SIDE], full[i + SIDE])), minf(minf(full[i - SIDE - 1], full[i - SIDE + 1]), minf(full[i + SIDE - 1], full[i + SIDE + 1])))
				var next: float = maxf(land[i], least)
				if next < full[i] - 0.0005:
					full[i] = next
					has_changed = true
	_hollows.resize(land.size())
	var seen: PackedByteArray = []
	seen.resize(land.size())
	var many: int = 0
	for from: int in land.size():
		if seen[from] == 1 or full[from] - land[from] < 0.04:
			continue
		var pool: PackedInt32Array = [from]
		seen[from] = 1
		var low: float = INF
		var k: int = 0
		while k < pool.size():
			var i: int = pool[k]
			k += 1
			low = minf(low, land[i])
			for other: int in [i - 1, i + 1, i - SIDE, i + SIDE]:
				if seen[other] == 0 and full[other] - land[other] >= 0.04:
					seen[other] = 1
					pool.append(other)
		many += 1
		var brim: float = minf(full[from], low + 0.30)
		for i: int in pool:
			_hollows[i] = clampf((brim - land[i]) / maxf(brim - low, 0.12), 0.0, 1.0)
	print("WORLD_HOLLOWS %d in %d rounds" % [many, rounds])


func _hollow_at(p: Vector2) -> float:
	var at: Vector2 = ((p - Vector2(STRIP.position)) / STEP).clamp(Vector2.ZERO, Vector2.ONE * (SIDE - 1.001))
	var i: int = int(at.y) * SIDE + int(at.x)
	return lerpf(lerpf(_hollows[i], _hollows[i + 1], fposmod(at.x, 1.0)), lerpf(_hollows[i + SIDE], _hollows[i + SIDE + 1], fposmod(at.x, 1.0)), fposmod(at.y, 1.0))


## What the ground needs to draw the road from near: how far its middle is and on which side, where the water stays, and mud or sand. Two samples to the metre.
func _paint_way() -> void:
	const WIDTH: int = 1024
	var values: PackedFloat32Array = []
	values.resize(WIDTH * WIDTH * 4)
	for z: int in WIDTH:
		for x: int in WIDTH:
			var i: int = (z * WIDTH + x) * 4
			values[i] = 8.0
			values[i + 1] = 8.0
	for k: int in _road_at.size() - 1:
		var a: Vector2 = _road_at[k] - Vector2(STRIP.position)
		var line: Vector2 = _road_at[k + 1] - _road_at[k]
		var middle: Vector2i = Vector2i(a * 2.0)
		for z: int in range(maxi(middle.y - 17, 0), mini(middle.y + 18, WIDTH)):
			for x: int in range(maxi(middle.x - 17, 0), mini(middle.x + 18, WIDTH)):
				var p: Vector2 = Vector2(x + 0.5, z + 0.5) * 0.5 - a
				var off: Vector2 = p - line * clampf(p.dot(line) / line.length_squared(), 0.0, 1.0)
				var i: int = (z * WIDTH + x) * 4
				var far: float = off.length()
				if far < values[i]:
					values[i] = far
					values[i + 1] = far * (1.0 if line.cross(p) >= 0.0 else -1.0)
	# the rest changes slowly: one place in four, and the image is made smooth between them
	var slow: Image = Image.create(256, 256, false, Image.FORMAT_RGF)
	for z: int in 256:
		for x: int in 256:
			var p: Vector2 = Vector2(STRIP.position) + Vector2(x + 0.5, z + 0.5) * 2.0
			var damp: float = _climate.damp(p)
			var water: float = _climate.water(p)
			var muddy: float = smoothstep(0.35, 0.9, damp + _bumps.get_noise_2dv(p * 1.3) * 0.5) + smoothstep(0.35, 0.9, _climate.hollow(p)) * 0.4
			var sandy: float = (1.0 - smoothstep(6.0, 15.0, water)) * 0.8 + smoothstep(0.25, 0.8, _climate.rocky(p)) * 0.5
			slow.set_pixel(x, z, Color(_hollow_at(p), clampf(muddy - sandy, -1.0, 1.0), 0.0))
	slow.resize(WIDTH, WIDTH, Image.INTERPOLATE_BILINEAR)
	for z: int in WIDTH:
		for x: int in WIDTH:
			var i: int = (z * WIDTH + x) * 4
			var one: Color = slow.get_pixel(x, z)
			values[i + 2] = one.r
			values[i + 3] = one.g
	var way: Image = Image.create_from_data(WIDTH, WIDTH, false, Image.FORMAT_RGBAF, values.to_byte_array())
	way.convert(Image.FORMAT_RGBAH)
	ResourceSaver.save(ImageTexture.create_from_image(way), PLACE + "way.res", ResourceSaver.FLAG_COMPRESS)


## What lies on the ground: name, how far it is seen, how many times it is tried.
const LITTER: Array[Array] = [["pebbles", 26.0, 26000], ["stones", 44.0, 9000], ["leaves", 24.0, 30000], ["twigs", 24.0, 9000]]


## Small stones, dry leaves and twigs. They have a chance of their own, so that nothing else changes its place, and nobody stumbles on them.
func _litter() -> void:
	var kit: GDScript = load("res://tools/world_litter.gd")
	var chance: RandomNumberGenerator = RandomNumberGenerator.new()
	chance.seed = 4107
	var paint: ShaderMaterial = _shader("litter", "world_litter", {}, {})
	var meshes: Array[Mesh] = []
	for kind: Array in LITTER:
		meshes.append(_saved(kit.mesh(kind[0], paint), "litter_" + str(kind[0])))
	var spots: Dictionary = {}
	var many: PackedInt32Array = [0, 0, 0, 0]
	for which: int in LITTER.size():
		for i: int in int(LITTER[which][2]):
			var p: Vector2 = Vector2(chance.randf_range(-215, 215), chance.randf_range(530, 1000))
			# half of them are looked for along the road: there no grass hides them
			if i % 2 == 0:
				var k: int = chance.randi_range(20, _road_at.size() - 2)
				p = _road_at[k] + Vector2.from_angle(chance.randf() * TAU) * absf(chance.randfn(1.9, 1.1))
			var road: float = _near(_road_at, p, 4).x
			var water: float = _near(_stream_at, p, 4).x
			if p.y < 530.0 or water < 4.2 or _slope(p).y < 0.80:
				continue
			var group: float = _climate.clump(p, 20.0 + which)
			var edge: float = smoothstep(0.7, 1.7, road) * (1.0 - smoothstep(2.4, 4.4, road))
			var beaten: float = 1.0 - smoothstep(2.0, 3.0, road)
			var wants: float = 0.0
			match which:
				0:
					wants = smoothstep(-0.18, 0.20, group) * maxf(maxf(edge * 0.5, 1.0 - smoothstep(6.0, 9.5, water)), _climate.rocky(p) * 0.6)
				1:
					wants = smoothstep(-0.10, 0.25, group) * maxf(maxf(edge * 0.5, (1.0 - smoothstep(6.0, 10.0, water)) * 0.7), _climate.rocky(p) * 0.6 + 0.03)
				2:
					wants = smoothstep(-0.10, 0.22, group) * maxf(_climate.wood(p) * 0.3, beaten * smoothstep(0.05, 0.4, _climate.wood(p)) * lerpf(0.45, 1.0, edge))
				3:
					wants = smoothstep(-0.05, 0.25, group) * maxf(maxf(_climate.wood(p) * 0.3, _climate.dying(p) * 0.4), beaten * smoothstep(0.05, 0.4, _climate.wood(p)) * lerpf(0.10, 0.5, edge))
			if chance.randf() > wants:
				continue
			many[which] += 1
			var size: float = chance.randf_range(0.7, 1.35)
			_low_spot(spots, which, p, Transform3D((Basis(Quaternion(Vector3.UP, _slope(p, 1.0))) * Basis(Vector3.UP, chance.randf() * TAU)).scaled_local(Vector3.ONE * size), Vector3(p.x, _high(p), p.y)))
	print("WORLD_LITTER ", many)
	for key: Array in spots:
		var middle: Vector2 = Vector2(STRIP.position) + (Vector2(key[0]) + Vector2.ONE * 0.5) * 32.0
		var node: MultiMeshInstance3D = _many(_pieces[_key(middle)], meshes[key[1]], spots[key], middle, "Under_%d_%d_l%d" % [key[0].x, key[0].y, key[1]])
		node.visibility_range_end = float(LITTER[key[1]][1]) + 20.0
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## How thick the wood is.
func _wood_at(p: Vector2) -> float:
	var share: float = _climate.wood(p)
	for glade: Vector3 in GLADES:
		share *= smoothstep(glade.z, glade.z * 1.6, p.distance_to(Vector2(glade.x, glade.y)))
	return share * _climate.open_at(p)


## What the field already has is only used. New materials go to the folder of the world, with the images of the world.
func _shader(title: String, file: String, values: Dictionary, pictures: Dictionary) -> ShaderMaterial:
	if _materials.has(title):
		return _materials[title]
	if ResourceLoader.exists(OUT + title + ".tres"):
		_materials[title] = load(OUT + title + ".tres")
		return _materials[title]
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load(SHADERS + file + ".gdshader")
	material.set_shader_parameter(&"height_map", load(PLACE + "height.res"))
	material.set_shader_parameter(&"mask_map", load(PLACE + "mask.res"))
	material.set_shader_parameter(&"map_middle", Vector2(LAND.get_center()))
	material.set_shader_parameter(&"map_size", Vector2(LAND.size))
	for key: String in values:
		material.set_shader_parameter(key, values[key])
	for key: String in pictures:
		material.set_shader_parameter(key, pictures[key] if pictures[key] is Texture2D else load(pictures[key]))
	ResourceSaver.save(material, PLACE + title + ".tres")
	material.take_over_path(PLACE + title + ".tres")
	_materials[title] = material
	return material


func _world_ground() -> ShaderMaterial:
	return _shader("world_ground", "world_ground", {}, {
		"soil_a": TEXTURES + "forest_leaves_03_a.png", "soil_b": TEXTURES + "forest_leaves_03_b.png",
		"road_a": TEXTURES + "brown_mud_02_a.png", "road_b": TEXTURES + "brown_mud_02_b.png",
		"wood_a": TEXTURES + "mud_forest_a.png", "wood_b": TEXTURES + "mud_forest_b.png",
		"rock_a": TEXTURES + "cliff_a.png", "rock_b": TEXTURES + "cliff_b.png",
		"paving_a": TEXTURES + "grey_stone_path_a.png", "paving_b": TEXTURES + "grey_stone_path_b.png",
		"mud_a": TEXTURES + "mud_a.png", "mud_b": TEXTURES + "mud_b.png", "grit_a": TEXTURES + "grit_a.png", "grit_b": TEXTURES + "grit_b.png",
		"life_map": PLACE + "life.res", "way_map": PLACE + "way.res"})


func _saved(mesh: Mesh, title: String) -> Mesh:
	ResourceSaver.save(mesh, PLACE + title + ".res", ResourceSaver.FLAG_COMPRESS)
	mesh.take_over_path(PLACE + title + ".res")
	return mesh


## step: metres between the samples. rim: how much the edge goes down, to hide the gap to a neighbour with another step.
func _cut_ground(area: Rect2i, step: int, rim: float) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var many: Vector2i = area.size / step
	for z: int in many.y + 1:
		for x: int in many.x + 1:
			var p: Vector2 = Vector2(area.position + Vector2i(x, z) * step)
			tool.set_normal(_slope(p, maxf(step * 0.5, 2.0)))
			tool.add_vertex(Vector3(p.x, _high(p), p.y))
	for z: int in many.y:
		for x: int in many.x:
			var i: int = z * (many.x + 1) + x
			for corner: int in [i, i + 1, i + many.x + 1, i + 1, i + many.x + 2, i + many.x + 1]:
				tool.add_index(corner)
	if rim > 0.0:
		var next: int = (many.x + 1) * (many.y + 1)
		for side: Array in [[area.position, Vector2i(1, 0), many.x], [area.position + Vector2i(area.size.x, 0), Vector2i(0, 1), many.y], [area.end, Vector2i(-1, 0), many.x], [area.position + Vector2i(0, area.size.y), Vector2i(0, -1), many.y]]:
			for k: int in int(side[2]) + 1:
				var p: Vector2 = Vector2((side[0] as Vector2i) + (side[1] as Vector2i) * k * step)
				for low: float in [0.0, rim]:
					tool.set_normal(_slope(p, maxf(step * 0.5, 2.0)))
					tool.add_vertex(Vector3(p.x, _high(p) - low, p.y))
				if k > 0:
					for corner: int in [next - 2, next - 1, next, next, next - 1, next + 1]:
						tool.add_index(corner)
				next += 2
	tool.set_material(_world_ground())
	return tool.commit()


func _start_pieces() -> void:
	for cz: int in 4:
		for cx: int in 4:
			var key: Vector2i = Vector2i(cx, cz)
			var node: Node3D = Node3D.new()
			node.name = "Piece_%d_%d" % [cx, cz]
			_world.add_child(node)
			_pieces[key] = node
			var area: Rect2i = Rect2i(STRIP.position + key * PIECE, Vector2i.ONE * PIECE)
			# the last line of the field goes down: the stretch begins one line before
			var seen: Rect2i = area.grow_individual(0, 2 if cz == 0 else 0, 0, 0)
			_stand(node, _cut_ground(seen, STEP, 0.0), "Ground")
			var body: StaticBody3D = StaticBody3D.new()
			body.name = "Solid"
			body.collision_layer = 1 | CAMERA_LAYER
			body.collision_mask = 0
			node.add_child(body)
			_bodies[key] = body
			var side: int = PIECE / STEP + 1
			var shape: HeightMapShape3D = HeightMapShape3D.new()
			shape.map_width = side
			shape.map_depth = side
			var flat: PackedFloat32Array = []
			for z: int in side:
				for x: int in side:
					flat.append(_high(Vector2(area.position + Vector2i(x, z) * STEP)) / STEP)
			shape.map_data = flat
			var solid: CollisionShape3D = CollisionShape3D.new()
			solid.name = "Floor"
			solid.shape = shape
			solid.scale = Vector3.ONE * STEP
			var middle: Vector2 = Vector2(area.get_center())
			solid.position = Vector3(middle.x, 0.0, middle.y)
			body.add_child(solid)


func _key(p: Vector2) -> Vector2i:
	return Vector2i(((p - Vector2(STRIP.position)) / PIECE).floor()).clampi(0, 3)


func _add_shape(p: Vector2, shape: Shape3D, at: Transform3D) -> void:
	var node: CollisionShape3D = CollisionShape3D.new()
	node.shape = shape
	node.transform = at
	_bodies[_key(p)].add_child(node)


## A watch house of the old guard: laid stone, broken from the top. No pillar stands in it.
func _ruin() -> void:
	for fine: bool in [true, false]:
		var work: CastleMason = CastleMason.new(fine)
		var stone: ShaderMaterial = load(OUT + "field_castle.tres")
		var hollow: StandardMaterial3D = StandardMaterial3D.new()
		hollow.albedo_color = Color(0.012, 0.013, 0.016)
		var turn: Basis = Basis(Vector3.UP, RUIN_TURN)
		# where it begins, along which way, and how high each piece of 1.3 m still is. Negative: the opening of the door
		var sides: Array[Array] = [
			[Vector3(-8.5, 0, 6.5), Vector3.RIGHT, [3.4, 2.7, 1.2, 0.5, -1.0, -1.0, -1.0, 1.0, 2.2, 3.6, 4.7, 5.6, 5.9]],
			[Vector3(8.4, 0, 6.5), Vector3.FORWARD, [6.1, 6.4, 6.0, 5.4, 4.1, 2.6, 2.0, 1.1, 0.6, 0.9]],
			[Vector3(8.4, 0, -6.5), Vector3.LEFT, [0.8, 1.4, 2.9, 3.8, 4.6, 5.8, 6.3, 6.6, 7.0, 6.7, 7.3, 7.1, 6.2]],
			[Vector3(-8.5, 0, -6.5), Vector3.BACK, [6.4, 5.7, 4.4, 4.0, 3.0, 1.6, 0.7, 0.4, 1.5, 2.8]],
		]
		for data: Array in sides:
			_broken_wall(work, data[0], data[1], data[2], fine)
		# what fell from it
		for i: int in 54:
			var p: Vector2 = Vector2(work.chance.randf_range(-13, 13), work.chance.randf_range(-11, 13))
			if absf(p.x + 0.7) < 2.4 and p.y > 0.0:
				continue
			var size: Vector3 = Vector3(work.chance.randf_range(0.35, 0.95), work.chance.randf_range(0.25, 0.5), work.chance.randf_range(0.3, 0.6))
			var lean: Basis = Basis.from_euler(Vector3(work.chance.randf_range(-0.5, 0.5), work.chance.randf() * TAU, work.chance.randf_range(-0.5, 0.5)))
			work.stone(Vector3(p.x, size.y * 0.22, p.y), lean.x, lean.y, size, 0.25)
		var node: MeshInstance3D = _stand(_pieces[_key(RUIN)], _saved(work.finish(stone, hollow), "ruin" if fine else "ruin_far"), "Ruin" if fine else "RuinFar")
		node.transform = Transform3D(turn, Vector3(RUIN.x, _ruin_high, RUIN.y))
		if fine:
			node.visibility_range_end = 95.0
		else:
			node.visibility_range_begin = 95.0
	var fall: Transform3D = Transform3D(Basis(Vector3.UP, 0.7), Vector3(RUIN.x - 3.0, _ruin_high - 0.05, RUIN.y - 3.6))
	var rubble: MeshInstance3D = _stand(_pieces[_key(RUIN)], load(MESHES + "rubble.res"), "Rubble")
	rubble.transform = fall


func _broken_wall(work: CastleMason, at: Vector3, right: Vector3, tops: Array, fine: bool) -> void:
	var out: Vector3 = right.cross(Vector3.UP)
	var step: float = 1.3
	var thick: float = 0.95
	var place: Transform3D = Transform3D(Basis(Vector3.UP, RUIN_TURN), Vector3(RUIN.x, _ruin_high, RUIN.y))
	for i: int in tops.size():
		var high: float = tops[i]
		if high < 0.0:
			continue
		var from: Vector3 = at + right * i * step
		var opens: Array[Dictionary] = []
		if high > 5.6 and i % 3 == 1:
			opens = [CastleMason.window(step * 0.5, 0.36, 2.6, 2.1)]
		work.wall(from, right, step, -1.6, high, opens)
		work.wall(from + right * step - out * thick, -right, step, -1.6, high, [])
		for end: int in [-1, 1]:
			var other: float = tops[i + end] if i + end >= 0 and i + end < tops.size() else -1.6
			other = maxf(other, -1.6)
			if other < high - 0.01:
				var corner: Vector3 = from + right * (step if end > 0 else 0.0)
				work.wall(corner if end > 0 else corner - out * thick, -out if end > 0 else out, thick, other, high, [])
		# the last stones, that hold by habit
		var x: float = 0.0
		while x < step - 0.1:
			var wide: float = work.chance.randf_range(0.34, 0.62)
			var tall: float = work.chance.randf_range(0.18, 0.46)
			var skew: Basis = Basis(Vector3.UP, work.chance.randf_range(-0.12, 0.12))
			work.stone(from + right * (x + wide * 0.5) - out * thick * 0.5 + Vector3.UP * (high + tall * 0.36), skew * right, Vector3.UP, Vector3(wide, tall, thick * work.chance.randf_range(0.7, 1.04)), clampf(high / 7.0, 0.2, 1.0))
			x += wide
		if fine and high > 0.55:
			var box: BoxShape3D = BoxShape3D.new()
			box.size = Vector3(step, high + 1.6, thick)
			var middle: Vector3 = from + right * step * 0.5 - out * thick * 0.5 + Vector3.UP * (high - 1.6) * 0.5
			_add_shape(RUIN, box, place * Transform3D(Basis(right, Vector3.UP, -out).orthonormalized() if right.cross(Vector3.UP).dot(-out) > 0.0 else Basis(right, Vector3.UP, right.cross(Vector3.UP)), middle))
			for k: float in [0.0, 1.0]:
				var end: Vector3 = place * (from + right * step * k - out * thick * 0.5)
				_walls.append(Vector2(end.x, end.z))


## Of the land without the relief: it only chooses where things stand.
func _slope_at(p: Vector2) -> float:
	var now: PackedFloat32Array = _heights
	_heights = _before
	var up: float = _slope(p).y
	_heights = now
	return up


## Bigger rocks at the foot of the cliffs and along the water, small ones anywhere. Always in groups.
func _boulders() -> void:
	var kinds: Array[String] = ["rock_moss_set_01_a", "rock_moss_set_01_b", "rock_moss_set_01_c", "rock_moss_set_01_d"]
	var spots: Array[Vector3] = []
	# made by hand: what one goes around on the way
	spots.append_array([Vector3(-44, 604, 6.5), Vector3(-15, 604, 4.4), Vector3(16, 640, 7.0), Vector3(-38, 670, 5.2), Vector3(27, 742, 6.0), Vector3(-46, 800, 7.5), Vector3(-2, 806, 4.2), Vector3(5, 862, 5.0), Vector3(70, 838, 6.8), Vector3(66, 884, 5.4), Vector3(18, 560, 5.0), Vector3(-26, 548, 3.6)])
	for i: int in 420:
		var p: Vector2 = Vector2(_chance.randf_range(-190, 190), _chance.randf_range(560, 985))
		var by_water: float = _near(_stream_at, p, 4).x
		var steep: float = _slope_at(p)
		var wants: float = maxf(smoothstep(0.93, 0.80, steep) * 0.9, (1.0 - smoothstep(6.0, 12.0, by_water)) * 0.7)
		if _chance.randf() < maxf(wants, 0.07):
			spots.append(Vector3(p.x, p.y, _chance.randf_range(0.9, 4.2) if wants > 0.3 else _chance.randf_range(0.7, 1.8)))
	for spot: Vector3 in spots:
		var middle: Vector2 = Vector2(spot.x, spot.y)
		var many: int = 1 + (2 if spot.z > 3.4 else int(_chance.randf() < 0.5))
		for k: int in many:
			var size: float = spot.z * (1.0 if k == 0 else _chance.randf_range(0.3, 0.55))
			var p: Vector2 = middle + (Vector2.ZERO if k == 0 else Vector2.from_angle(_chance.randf() * TAU) * (spot.z + size) * 0.42)
			if _near(_road_at, p, 2).x < 2.6 + size * 0.5 or p.distance_to(CAMP) < 4.0 + size * 0.5 or p.distance_to(RUIN) < 15.0 + size * 0.5:
				continue
			if p.distance_to(Vector2(GLADES[0].x, GLADES[0].y)) < 10.0 + size * 0.5:
				continue
			_boulder(kinds[_chance.randi() % kinds.size()], p, size)


## The bigger stones are of two families, chosen by the place so that the dice of the rest do not change.
static func _is_mossy(p: Vector2, size: float) -> bool:
	return size > 1.5 and posmod(int(p.x * 7.0) + int(p.y * 13.0), 5) < 3


func _boulder(kind: String, p: Vector2, size: float) -> void:
	var is_mossy: bool = _is_mossy(p, size)
	var mesh: Mesh = _prop("rock") if is_mossy else load(MESHES + kind + ".res")
	var box: AABB = mesh.get_aabb()
	var share: float = size / maxf(box.size.x, box.size.z)
	var lean: Vector3 = _slope(p)
	var turn: Basis = Basis(Quaternion(Vector3.UP, lean.lerp(Vector3.UP, 0.4).normalized())) * Basis(Vector3.UP, _chance.randf() * TAU)
	var at: Vector3 = Vector3(p.x, _high(p) - box.size.y * share * 0.16, p.y)
	at.y = _seated(at, box, turn.scaled_local(Vector3(share, share * (1.25 if size > 3.0 else 1.0), share)), 0.62)
	var node: MeshInstance3D = _stand(_pieces[_key(p)], mesh, "Rock_%d" % _pieces[_key(p)].get_child_count())
	node.transform = Transform3D(turn.scaled_local(Vector3(share, share * (1.25 if size > 3.0 else 1.0), share)), at)
	if not is_mossy:
		node.set_surface_override_material(0, _grey_stone())
	node.visibility_range_end = 60.0 + size * 32.0
	if size > 1.1:
		var points: PackedVector3Array = (mesh.create_convex_shape(true, true) as ConvexPolygonShape3D).points
		for i: int in points.size():
			points[i] *= Vector3(share, share * (1.25 if size > 3.0 else 1.0), share)
		var shape: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
		shape.points = points
		_add_shape(p, shape, Transform3D(turn, at))
		_solid.append(Vector3(p.x, p.y, size * 0.44))


## Each tree: its place, its kind, its size, its turn, how much taller than wide and how it leans.
## The old ones stand first, far from each other; the others fill the wood between them, and the young ones stay at its edge.
func _forest() -> Array[Array]:
	var trees: Array[Array] = []
	var taken: Dictionary[Vector2i, PackedVector3Array] = {}
	var many: PackedInt32Array = []
	many.resize(_flora.NAMES.size())
	for i: int in 26000:
		var p: Vector2 = Vector2(_chance.randf_range(-252, 252), _chance.randf_range(530, 1020))
		var wood: float = _wood_at(p)
		if _chance.randf() > wood * 0.95 + 0.012 * _climate.open_at(p):
			continue
		var steep: float = _slope(p).y
		if steep < 0.74 or _near(_road_at, p, 4).x < 5.0 + 2.5 * _chance.randf() or _near(_stream_at, p, 4).x < 7.0 or p.distance_to(RUIN) < 19.0 or p.distance_to(CAMP) < 7.0 or _climate.way(p) < 2.8:
			continue
		var kind: int = _climate.kind(p, wood, _chance)
		# only the pine of the rocks holds on to a slope like this
		if steep < 0.84 and kind not in [_flora.Sort.ROCK_PINE, _flora.Sort.YOUNG, _flora.Sort.FIR]:
			kind = _flora.Sort.ROCK_PINE
		var size: float = _chance.randf_range(0.62, 1.0) + 0.45 * pow(_chance.randf(), 2.2) * lerpf(0.5, 1.0, wood)
		var room: float = 1.5 if kind == _flora.Sort.YOUNG else lerpf(2.9, 2.1, wood) * lerpf(0.75, 1.2, clampf(size - 0.4, 0.0, 1.0))
		if kind in [_flora.Sort.SPRUCE, _flora.Sort.OLD_SPRUCE]:
			room += 0.35
		var cell: Vector2i = Vector2i((p / 7.0).floor())
		var is_free: bool = true
		for z: int in range(-1, 2):
			for x: int in range(-1, 2):
				for other: Vector3 in taken.get(cell + Vector2i(x, z), PackedVector3Array()):
					is_free = is_free and Vector2(other.x, other.y).distance_to(p) > other.z + room
		for rock: Vector3 in _solid:
			is_free = is_free and p.distance_to(Vector2(rock.x, rock.y)) > rock.z + 0.8
		if not is_free:
			continue
		if not taken.has(cell):
			taken[cell] = PackedVector3Array()
		taken[cell].append(Vector3(p.x, p.y, room))
		many[kind] += 1
		var lean: Vector3 = _slope(p)
		trees.append([p, kind, size, _chance.randf() * TAU, _chance.randf_range(0.88, 1.18), Vector3(lean.x * 0.12 + _chance.randfn(0.0, 0.022), 1.0, lean.z * 0.12 + _chance.randfn(0.0, 0.022)).normalized()])
		var pole: CylinderShape3D = CylinderShape3D.new()
		pole.radius = maxf(float(_flora.TRUNKS[kind]) * size, 0.12)
		pole.height = 5.0 if kind != _flora.Sort.YOUNG else 2.0
		_add_shape(p, pole, Transform3D(Basis(), Vector3(p.x, _high(p) + pole.height * 0.4, p.y)))
	print("WORLD_TREES %d: " % trees.size(), many)
	return trees


static func _tree_basis(tree: Array) -> Basis:
	return Basis(Quaternion(Vector3.UP, tree[5])) * Basis(Vector3.UP, tree[3]).scaled(Vector3(tree[2], float(tree[2]) * float(tree[4]), tree[2]))


## What breaks out of the ground: faces of rock on the steep sides, stones piled on the tops, and what fell at their feet.
## Only where nobody has to pass, and never on a tree.
func _outcrops(trees: Array[Array]) -> void:
	var chance: RandomNumberGenerator = RandomNumberGenerator.new()
	chance.seed = 97
	var faces: Array[String] = ["rock_face_01", "rock_face_02", "namaqualand_cliff_01"]
	var stones: Array[String] = ["rock_moss_set_01_e", "rock_moss_set_01_f", "rock_moss_set_01_a", "rock_moss_set_01_c"]
	var stand: Dictionary[Vector2i, PackedVector2Array] = {}
	for tree: Array in trees:
		var cell: Vector2i = Vector2i(((tree[0] as Vector2) / 8.0).floor())
		if not stand.has(cell):
			stand[cell] = PackedVector2Array()
		stand[cell].append(tree[0])
	var put: Array[Vector3] = []
	var many: PackedInt32Array = [0, 0]
	for i: int in 9000:
		var p: Vector2 = Vector2(chance.randf_range(-248, 248), chance.randf_range(535, 1016))
		var up: Vector3 = _slope(p, 4.0)
		var rock: float = _relief.rock_at(p)
		var is_face: bool = up.y < 0.70
		var top: float = _high(p) - (_high(p + Vector2(14, 0)) + _high(p - Vector2(14, 0)) + _high(p + Vector2(0, 14)) + _high(p - Vector2(0, 14))) * 0.25
		if not is_face and (up.y < 0.86 or absf(top) < 1.1 or rock < 0.4):
			continue
		var size: float = chance.randf_range(7.0, 17.0) if is_face else chance.randf_range(2.6, 6.5)
		var room: float = size * 0.5 + 2.0
		if _relief.far_from_kept(p) < room or put.any(func(other: Vector3) -> bool: return Vector2(other.x, other.y).distance_to(p) < (other.z + size) * (0.40 if is_face else 0.9)):
			continue
		if not _is_free_of(stand, p, size * 0.40):
			continue
		put.append(Vector3(p.x, p.y, size))
		var yaw: float = atan2(up.x, up.z) + chance.randf_range(-0.35, 0.35)
		if is_face:
			many[0] += 1
			_stone(faces[chance.randi() % 3], p, size, Basis(Vector3.UP, yaw), 0.30, chance.randf_range(0.9, 1.3))
			continue
		many[1] += 1
		_stone(stones[chance.randi() % 4], p, size, Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, chance.randf() * TAU), 0.18, chance.randf_range(1.0, 1.6))
		for k: int in chance.randi_range(1, 3):
			var less: float = size * chance.randf_range(0.25, 0.55)
			var q: Vector2 = p + Vector2.from_angle(chance.randf() * TAU) * (size + less) * 0.45
			if _is_free_of(stand, q, less * 0.5) and _relief.far_from_kept(q) > less:
				_stone(stones[chance.randi() % 4], q, less, Basis(Quaternion(Vector3.UP, _slope(q))) * Basis(Vector3.UP, chance.randf() * TAU), 0.18, 1.0)
	put.sort_custom(func(one: Vector3, other: Vector3) -> bool: return one.z > other.z)
	print("WORLD_OUTCROPS biggest at ", put.slice(0, 6))
	print("WORLD_OUTCROPS %d faces, %d piles" % [many[0], many[1]])


static func _is_free_of(stand: Dictionary[Vector2i, PackedVector2Array], p: Vector2, room: float) -> bool:
	var cell: Vector2i = Vector2i((p / 8.0).floor())
	for z: int in range(-1, 2):
		for x: int in range(-1, 2):
			for tree: Vector2 in stand.get(cell + Vector2i(x, z), PackedVector2Array()):
				if tree.distance_to(p) < room:
					return false
	return true


## sink: how much of its height is under the ground.
func _stone(kind: String, p: Vector2, size: float, turn: Basis, sink: float, tall: float) -> void:
	var mesh: Mesh = _prop("rock") if kind.begins_with("rock_moss") and _is_mossy(p, size) else _light_stone(kind)
	var box: AABB = mesh.get_aabb()
	var share: float = size / maxf(box.size.x, box.size.z)
	var scale: Vector3 = Vector3(share, share * tall, share)
	var at: Vector3 = Vector3(p.x, _high(p) - box.size.y * scale.y * sink, p.y)
	at.y = _seated(at, box, turn.scaled_local(scale), 0.62 if sink < 0.25 else 0.50)
	var node: MeshInstance3D = _stand(_pieces[_key(p)], mesh, "Rock_%d" % _pieces[_key(p)].get_child_count())
	node.transform = Transform3D(turn.scaled_local(scale), at)
	node.visibility_range_end = 70.0 + size * 24.0
	var points: PackedVector3Array = (mesh.create_convex_shape(true, true) as ConvexPolygonShape3D).points
	for i: int in points.size():
		points[i] *= scale
	var shape: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
	shape.points = points
	_add_shape(p, shape, Transform3D(turn, at))
	_solid.append(Vector3(p.x, p.y, size * 0.42))


## The stones of the kingdom in the grey of the cliffs. The first field keeps its own.
func _grey_stone() -> Material:
	if not _materials.has("grey_stone"):
		var stone: ShaderMaterial = (load(OUT + "day_rock_moss_set_01_rock_moss_set_01.tres") as ShaderMaterial).duplicate()
		var was: Variant = stone.get_shader_parameter(&"tint")
		stone.set_shader_parameter(&"tint", (was if was is Vector3 else Vector3.ONE) * Vector3(0.70, 0.76, 0.80))
		stone.set_shader_parameter(&"saturation", 0.35)
		stone.set_shader_parameter(&"moss", 0.45)
		ResourceSaver.save(stone, PLACE + "grey_stone.tres")
		stone.take_over_path(PLACE + "grey_stone.tres")
		_materials["grey_stone"] = stone
	return _materials["grey_stone"]


## How high a stone sits so that no side of its foot hangs over the slope. deepest: the most of it that may go under the ground.
func _seated(at: Vector3, box: AABB, turn: Basis, deepest: float) -> float:
	var y: float = at.y
	for i: int in 12:
		var rim: Vector3 = turn * Vector3(box.get_center().x + cos(TAU * i / 12.0) * box.size.x * 0.42, box.size.y * 0.10, box.get_center().z + sin(TAU * i / 12.0) * box.size.z * 0.42)
		y = minf(y, _high(Vector2(at.x + rim.x, at.z + rim.z)) - rim.y)
	return maxf(y, _high(Vector2(at.x, at.z)) - box.size.y * turn.y.length() * deepest)


## A piece that came from Meshy, made ready by tools/world_props.gd.
func _prop(kind: String) -> Mesh:
	if _materials.has("prop_" + kind):
		return _materials["prop_" + kind]
	var mesh: ArrayMesh = (load("res://tools/world_props.gd") as GDScript).mesh(kind)
	mesh.surface_set_material(0, _shader("prop_skin_" + kind, "world_prop", {"moss": 0.45 if kind == "rock" else 0.3, "opens": 0.0 if kind == "rock" else 1.0},
			{"color_map": TEXTURES + "prop_%s.png" % kind, "normal_map": TEXTURES + "prop_%s_normal.png" % kind}))
	_materials["prop_" + kind] = _saved(mesh, "prop_" + kind)
	return mesh


## The same stone with its simpler shapes for the distance, and by day.
func _light_stone(kind: String) -> Mesh:
	if _materials.has("stone_" + kind):
		return _materials["stone_" + kind]
	var from: Mesh = load(MESHES + kind + ".res")
	var work: ImporterMesh = ImporterMesh.new()
	work.add_surface(Mesh.PRIMITIVE_TRIANGLES, from.surface_get_arrays(0))
	work.generate_lods(60.0, 25.0, [])
	var mesh: ArrayMesh = work.get_mesh()
	mesh.surface_set_material(0, _grey_stone() if kind.begins_with("rock_moss_set_01") else _by_day(from.surface_get_material(0), {"tint": Vector3(0.62, 0.58, 0.54), "saturation": 0.35, "moss": 0.35}))
	print("WORLD_STONE ", kind, ", ", work.get_surface_lod_count(0), " simpler shapes")
	_materials["stone_" + kind] = _saved(mesh, "stone_" + kind)
	return mesh


const CELL: int = 64
const TREE_SIGHT: float = 105.0


## What grows and lies under the trees, by the water and between the stones. Each kind keeps to its own ground and stands in groups.
## Name, size, how far it is seen, and how many times it is tried.
const LOW: Array[Array] = [
	["flora_fern", 1.45, 46.0, 19000], ["flora_small_fern", 1.35, 40.0, 19000], ["fern_02_b", 1.0, 30.0, 0],
	["flora_bush", 1.15, 66.0, 13000], ["flora_low_bush", 1.15, 62.0, 13000], ["shrub_02_c", 0.55, 58.0, 0],
	["flora_juniper", 1.15, 62.0, 13000], ["flora_reeds", 1.25, 66.0, 42000],
	["dry_branches_medium_01_a", 1.7, 28.0, 2600], ["dry_branches_medium_01_b", 1.9, 26.0, 2600],
	["prop_stump", 1.0, 70.0, 700], ["flora_roots", 1.0, 40.0, 0]]


func _undergrowth(trees: Array[Array]) -> void:
	var spots: Dictionary = {}
	var many: PackedInt32Array = []
	many.resize(LOW.size())
	var stand: Dictionary[Vector2i, PackedVector2Array] = {}
	for tree: Array in trees:
		var cell: Vector2i = Vector2i(((tree[0] as Vector2) / 8.0).floor())
		if not stand.has(cell):
			stand[cell] = PackedVector2Array()
		stand[cell].append(tree[0])
	for which: int in LOW.size():
		for i: int in int(LOW[which][3]):
			var p: Vector2 = Vector2(_chance.randf_range(-215, 215), _chance.randf_range(532, 1000))
			var wood: float = _climate.wood(p)
			var open: float = _climate.open_at(p)
			var steep: float = _slope(p).y
			var water: float = _near(_stream_at, p, 4).x
			var road: float = _near(_road_at, p, 4).x
			var group: float = _climate.clump(p, which if which > 2 else which * 0.02)
			if water < (4.6 if which == 7 else 5.4) or steep < 0.72 or road < 2.8 or p.distance_to(RUIN) < 12.0 or p.distance_to(CAMP) < 4.0:
				continue
			var wants: float = 0.0
			var is_tall: bool = false
			match which:
				0, 1, 2:
					# in the shade and where it is damp
					wants = smoothstep(-0.06, 0.18, group) * maxf(wood * 0.75, _climate.damp(p)) * smoothstep(0.78, 0.86, steep) * lerpf(0.25, 1.0, open)
				3, 4, 5:
					# at the edge of the wood
					wants = smoothstep(0.04, 0.24, group) * (0.14 + smoothstep(0.05, 0.4, wood) * smoothstep(1.0, 0.6, wood)) * smoothstep(0.80, 0.88, steep)
					is_tall = true
				6:
					wants = smoothstep(0.0, 0.28, group) * _climate.rocky(p) * (1.0 - _climate.damp(p) * 0.7)
					is_tall = true
				7:
					wants = smoothstep(-0.05, 0.16, group) * (1.0 - smoothstep(7.5, 13.0, water)) * smoothstep(0.80, 0.90, steep)
					is_tall = true
				8, 9:
					wants = maxf(wood * 0.5, _climate.dying(p) * 0.7) * smoothstep(0.80, 0.88, steep)
				10:
					wants = wood * 0.22 + _climate.dying(p) * 0.4
					is_tall = true
			# nothing that hides a fighter, or that one stumbles on, where people fight and pass
			if is_tall:
				wants *= 0.0 if open < 0.95 or road < 4.5 or _climate.way(p) < 2.4 else 1.0
			if _chance.randf() > wants or (is_tall and not _is_free_of(stand, p, 1.3)):
				continue
			var size: float = float(LOW[which][1]) * _chance.randf_range(0.62, 1.32)
			many[which] += 1
			var lean: Basis = Basis(Quaternion(Vector3.UP, _slope(p))) if which != 7 else Basis()
			_low_spot(spots, which, p, Transform3D((lean * Basis(Vector3.UP, _chance.randf() * TAU)).scaled_local(Vector3(size, size * _chance.randf_range(0.8, 1.2), size)), Vector3(p.x, _high(p) - 0.03, p.y)))
			if which == 10:
				var pole: CylinderShape3D = CylinderShape3D.new()
				pole.radius = 0.40 * size
				pole.height = 1.2
				_add_shape(p, pole, Transform3D(Basis(), Vector3(p.x, _high(p) + 0.1, p.y)))
	# the ground went away from under the old trees, more on a slope and near the water
	for tree: Array in trees:
		var p: Vector2 = tree[0]
		if tree[1] in [_flora.Sort.YOUNG, _flora.Sort.FIR] or _chance.randf() > 0.22 + (1.0 - _slope(p).y) * 2.2 + _climate.damp(p) * 0.3:
			continue
		many[11] += 1
		var size: float = float(_flora.TRUNKS[tree[1]]) * float(tree[2]) / 0.30
		_low_spot(spots, 11, p, Transform3D((Basis(Quaternion(Vector3.UP, _slope(p, 1.0))) * Basis(Vector3.UP, _chance.randf() * TAU)).scaled_local(Vector3.ONE * size), Vector3(p.x, _high(p) - 0.04, p.y)))
	print("WORLD_LOW ", many)
	# where each of them is thickest, for the photographs
	for which: int in [0, 3, 6, 7, 10]:
		var best: Array = []
		for key: Array in spots:
			if key[1] == which and (best.is_empty() or spots[key].size() > spots[best].size()):
				best = key
		if not best.is_empty():
			print("WORLD_THICK ", LOW[which][0], " ", spots[best].size(), " at ", (spots[best][spots[best].size() / 2] as Transform3D).origin)
	for key: Array in spots:
		var data: Array = LOW[key[1]]
		var middle: Vector2 = Vector2(STRIP.position) + (Vector2(key[0]) + Vector2.ONE * 0.5) * 32.0
		var node: MultiMeshInstance3D = _many(_pieces[_key(middle)], _low_mesh(data[0]), spots[key], middle, "Under_%d_%d_%d" % [key[0].x, key[0].y, key[1]])
		node.visibility_range_end = float(data[2]) + 20.0
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if key[1] in [3, 4, 5, 6, 10] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _low_spot(spots: Dictionary, which: int, p: Vector2, place: Transform3D) -> void:
	var key: Array = [Vector2i(((p - Vector2(STRIP.position)) / 32.0).floor()), which]
	if not spots.has(key):
		spots[key] = []
	spots[key].append(place)


func _bark() -> ShaderMaterial:
	return _shader("flora_bark", "world_bark", {}, {"bark_a": TEXTURES + "bark_willow_02_a.png", "bark_b": TEXTURES + "bark_willow_02_b.png"})


func _leaf(title: String, picture: String, values: Dictionary) -> ShaderMaterial:
	return _shader(title, "world_leaf", values, {"color_map": picture})


## The plants made here, and those of the kingdom in the light of the day, with simpler shapes for the distance.
func _low_mesh(kind: String) -> Mesh:
	if _materials.has("low_" + kind):
		return _materials["low_" + kind]
	if kind.begins_with("prop_"):
		return _prop(kind.trim_prefix("prop_"))
	var mesh: ArrayMesh
	if kind.begins_with("flora_"):
		var leaf: ShaderMaterial = _leaf("flora_low", _flora.PICTURE, {"wind": 0.0, "flutter": 0.05})
		mesh = _flora.call(kind.trim_prefix("flora_"), _bark(), leaf)
	else:
		var from: Mesh = load(MESHES + kind + ".res")
		var work: ImporterMesh = ImporterMesh.new()
		work.add_surface(Mesh.PRIMITIVE_TRIANGLES, from.surface_get_arrays(0))
		work.generate_lods(60.0, 25.0, [])
		mesh = work.get_mesh()
		var old: ShaderMaterial = from.surface_get_material(0)
		var is_fern: bool = kind.begins_with("fern")
		if is_fern or kind.begins_with("shrub"):
			mesh.surface_set_material(0, _leaf("low_fern" if is_fern else "low_shrub", (old.get_shader_parameter(&"color_map") as Texture2D).resource_path,
					{"tint": Vector3(0.62, 0.70, 0.46) if is_fern else Vector3(0.42, 0.46, 0.30), "wind": 0.0, "flutter": 0.06}))
		else:
			mesh.surface_set_material(0, _by_day(old, {"tint": Vector3(0.80, 0.80, 0.72)}))
	_materials["low_" + kind] = _saved(mesh, "low_" + kind.trim_prefix("flora_"))
	return mesh


## Trunks that fell and stayed, where the wood is thick, where it is dying and along the water. They are solid: never where somebody passes.
func _fallen(trees: Array[Array]) -> void:
	var stand: Dictionary[Vector2i, PackedVector2Array] = {}
	for tree: Array in trees:
		var cell: Vector2i = Vector2i(((tree[0] as Vector2) / 8.0).floor())
		if not stand.has(cell):
			stand[cell] = PackedVector2Array()
		stand[cell].append(tree[0])
	# the mesh, its size, how much of it is under the ground, and the middle and the thickness of its body
	var kinds: Array[Array] = [[_low_mesh("flora_log_mesh"), 1.25, -0.04, 0.30, 0.32], [_low_mesh("dead_tree_trunk_02"), 1.35, 0.02, 0.30, 0.0], [_low_mesh("dead_tree_trunk"), 2.3, 0.0, 0.30, 0.0], [_prop("log"), 1.3, 0.27, 0.72, 0.38]]
	var put: PackedVector2Array = []
	for i: int in 9000:
		var p: Vector2 = Vector2(_chance.randf_range(-215, 215), _chance.randf_range(545, 995))
		if _chance.randf() > 0.10 + _climate.wood(p) * 0.3 + _climate.dying(p) * 0.6 or _slope(p, 3.0).y < 0.86 or _relief.far_from_kept(p) < 3.5 or _near(_road_at, p, 4).x < 7.0:
			continue
		var turn: float = _chance.randf() * PI
		var along: Vector2 = Vector2(cos(turn), -sin(turn))
		var is_clear: bool = true
		for other: Vector2 in put:
			is_clear = is_clear and other.distance_to(p) > 17.0
		for k: int in range(-3, 4):
			is_clear = is_clear and _is_free_of(stand, p + along * k * 1.2, 0.9)
		for rock: Vector3 in _solid:
			is_clear = is_clear and p.distance_to(Vector2(rock.x, rock.y)) > rock.z + 3.2
		if not is_clear:
			continue
		put.append(p)
		var kind: Array = kinds[[3, 3, 3, 0, 1, 2][_chance.randi() % 6]]
		var size: float = float(kind[1]) * _chance.randf_range(0.8, 1.2)
		var mesh: Mesh = kind[0]
		# it lies on the ground from end to end
		var half: float = mesh.get_aabb().size.x * size * 0.42
		var a: Vector2 = p + along * half
		var b: Vector2 = p - along * half
		var side: Vector3 = Vector3(a.x - b.x, _high(a) - _high(b), a.y - b.y).normalized()
		var up: Vector3 = (_slope(p, 3.0) - side * _slope(p, 3.0).dot(side)).normalized()
		var turned: Basis = Basis(side, up, side.cross(up)) * Basis(Vector3.RIGHT, _chance.randf_range(-0.5, 0.5))
		var at: Vector3 = Vector3(p.x, minf(_high(p), (_high(a) + _high(b)) * 0.5) - float(kind[2]) * size, p.y)
		var node: MeshInstance3D = _stand(_pieces[_key(p)], mesh, "Log_%d" % _pieces[_key(p)].get_child_count())
		node.transform = Transform3D(turned.scaled_local(Vector3.ONE * size), at)
		node.visibility_range_end = 95.0
		var box: AABB = mesh.get_aabb()
		var points: PackedVector3Array = []
		for x: float in [-0.44, 0.46]:
			for k: int in 6:
				var thick: float = float(kind[4]) if kind[4] > 0.0 else minf(box.size.y, 0.9) * 0.36
				points.append(Vector3(box.get_center().x + box.size.x * x, float(kind[3]) + sin(TAU * k / 6.0) * thick, cos(TAU * k / 6.0) * thick) * size)
		var shape: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
		shape.points = points
		_add_shape(p, shape, Transform3D(turned, at))
	print("WORLD_FALLEN %d, some at " % put.size(), put.slice(0, 8))


## The mesh of the kingdom with its material for the day.
func _day_mesh(kind: String) -> Mesh:
	if ResourceLoader.exists(OUT + "day_" + kind + ".res"):
		return load(OUT + "day_" + kind + ".res")
	if _materials.has("mesh_" + kind):
		return _materials["mesh_" + kind]
	var mesh: Mesh = load(MESHES + kind + ".res").duplicate()
	for s: int in mesh.get_surface_count():
		mesh.surface_set_material(s, _by_day(mesh.surface_get_material(s), {"tint": Vector3(0.80, 0.92, 0.72), "wind": 0.05}))
	_materials["mesh_" + kind] = _saved(mesh, "day_" + kind)
	return mesh


func _many(parent: Node3D, mesh: Mesh, places: Array, middle: Vector2, title: String) -> MultiMeshInstance3D:
	var at: Vector3 = Vector3(middle.x, _high(middle), middle.y)
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = places.size()
	for i: int in places.size():
		var place: Transform3D = places[i]
		place.origin -= at
		many.set_instance_transform(i, place)
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.name = title
	node.multimesh = many
	node.position = at
	parent.add_child(node)
	return node


## One picture with all the kinds of tree side by side, seen from the side and without light.
func _photograph() -> void:
	var kinds: int = _flora.NAMES.size()
	var room: SubViewport = SubViewport.new()
	room.size = Vector2i(kinds * 256, 512)
	room.transparent_bg = true
	room.own_world_3d = true
	room.msaa_3d = Viewport.MSAA_4X
	room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(room)
	for i: int in kinds:
		var mesh: Mesh = _tree_mesh(i)
		var node: MeshInstance3D = MeshInstance3D.new()
		node.mesh = mesh
		var box: AABB = mesh.get_aabb()
		node.scale = Vector3(0.96 / box.size.x, 1.96 / box.size.y, 0.96 / box.size.x)
		node.position = Vector3(i + 0.5 - kinds * 0.5 - box.get_center().x * node.scale.x, 0.02 - box.position.y * node.scale.y, 0.0)
		for s: int in mesh.get_surface_count():
			var paint: StandardMaterial3D = StandardMaterial3D.new()
			paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			paint.cull_mode = BaseMaterial3D.CULL_DISABLED
			paint.vertex_color_use_as_albedo = true
			if mesh.surface_get_material(s) == _bark():
				paint.albedo_color = Color(0.60, 0.60, 0.60)
			elif i == _flora.Sort.BROKEN:
				paint.albedo_texture = (mesh.surface_get_material(s) as ShaderMaterial).get_shader_parameter(&"color_map")
			else:
				paint.albedo_texture = load(_flora.PICTURE)
				paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				paint.alpha_scissor_threshold = 0.4
			node.set_surface_override_material(s, paint)
		room.add_child(node)
	var eye: Camera3D = Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.keep_aspect = Camera3D.KEEP_WIDTH
	eye.size = kinds
	eye.position = Vector3(0.0, 1.0, 6.0)
	room.add_child(eye)
	var air: Environment = Environment.new()
	air.background_mode = Environment.BG_CLEAR_COLOR
	air.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	eye.environment = air
	eye.make_current()
	for i: int in 6:
		await process_frame
	var image: Image = room.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	image.fix_alpha_edges()
	image.save_png("res://build/captures/arvores.png")
	image.generate_mipmaps()
	image.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_SRGB)
	ResourceSaver.save(ImageTexture.create_from_image(image), PLACE + "far_trees.res", ResourceSaver.FLAG_COMPRESS)
	room.queue_free()


func _tree_mesh(kind: int) -> Mesh:
	var title: String = "tree_" + String(_flora.NAMES[kind])
	if not _materials.has(title):
		if kind == _flora.Sort.BROKEN:
			_materials[title] = _prop("snag")
			return _materials[title]
		_materials[title] = _saved(_flora.tree(kind, _bark(), _leaf("flora_leaf", _flora.PICTURE, {"wind": 0.07})), title)
	return _materials[title]


## Near trees go in the pieces; the far ones, the far ground and the hills are always there.
func _far_things(trees: Array[Array]) -> void:
	var folder: Node3D = Node3D.new()
	folder.name = "Far"
	_world.add_child(folder)
	var kinds: int = _flora.NAMES.size()
	var groups: Dictionary[Vector2i, Array] = {}
	for tree: Array in trees:
		var cell: Vector2i = Vector2i((((tree[0] as Vector2) - Vector2(STRIP.position)) / CELL).floor())
		if not groups.has(cell):
			groups[cell] = []
		groups[cell].append(tree)
	var card: ArrayMesh = _tree_card()
	for cell: Vector2i in groups:
		var middle: Vector2 = Vector2(STRIP.position) + (Vector2(cell) + Vector2.ONE * 0.5) * CELL
		var at: Vector3 = Vector3(middle.x, _high(middle), middle.y)
		var near: Array[Array] = []
		for kind: int in kinds:
			near.append([])
		var many: MultiMesh = MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = card
		many.instance_count = groups[cell].size()
		for i: int in groups[cell].size():
			var tree: Array = groups[cell][i]
			var p: Vector2 = tree[0]
			var kind: int = tree[1]
			var size: float = tree[2]
			var foot: Vector3 = Vector3(p.x, _high(p) - 0.15, p.y)
			var box: AABB = _tree_mesh(kind).get_aabb()
			var stands: Basis = _tree_basis(tree)
			near[kind].append(Transform3D(stands, foot))
			var tall: float = size * float(tree[4])
			many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(box.size.x * size / 0.96, box.size.y * tall / 0.98, 1.0)), foot + Vector3.UP * (box.position.y - box.size.y * 0.01) * tall - at))
			many.set_instance_custom_data(i, Color(kind, 0, 0, 0))
		for kind: int in kinds:
			if not near[kind].is_empty():
				var node: MultiMeshInstance3D = _many(_pieces[_key(middle)], _tree_mesh(kind), near[kind], middle, "Pines_%d_%d_%d" % [cell.x, cell.y, kind])
				node.visibility_range_end = TREE_SIGHT
		var far: MultiMeshInstance3D = MultiMeshInstance3D.new()
		far.name = "Trees_%d_%d" % [cell.x, cell.y]
		far.multimesh = many
		far.position = at
		far.visibility_range_begin = TREE_SIGHT
		far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		far.custom_aabb = AABB(Vector3(-CELL * 0.5 - 6.0, -40.0, -CELL * 0.5 - 6.0), Vector3(CELL + 12.0, 100.0, CELL + 12.0))
		folder.add_child(far)
	for key: Vector2i in _pieces:
		var area: Rect2i = Rect2i(STRIP.position + key * PIECE, Vector2i.ONE * PIECE)
		_stand(folder, _saved(_cut_ground(area, 4, 5.0), "far_%d_%d" % [key.x, key.y]), "Ground_%d_%d" % [key.x, key.y])
	_mountains(folder)


func _tree_card() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: Vector2 in [Vector2(-0.5, 0), Vector2(0.5, 1), Vector2(0.5, 0), Vector2(-0.5, 0), Vector2(-0.5, 1), Vector2(0.5, 1)]:
		tool.set_normal(Vector3.BACK)
		tool.set_uv(Vector2(corner.x + 0.5, 1.0 - corner.y))
		tool.add_vertex(Vector3(corner.x, corner.y, 0.0))
	tool.set_material(_shader("far_trees", "world_far_tree", {}, {"color_map": PLACE + "far_trees.res"}))
	return _saved(tool.commit(), "tree_card")


## Everything beyond the ground that is walked, in squares that are cut smaller near the valley: always 32 x 32 steps each.
## Each square has a rim that goes down, which hides the gap to a neighbour with other steps.
func _mountains(folder: Node3D) -> void:
	var stone: Dictionary = {"rock_a": TEXTURES + "cliff_a.png", "rock_b": TEXTURES + "cliff_b.png"}
	var near: ShaderMaterial = _shader("world_mountain", "world_mountain", {}, stone)
	var far: ShaderMaterial = _shader("world_range", "world_range", {}, stone)
	var squares: Array[Rect2i] = []
	var wait: Array[Rect2i] = []
	for z: int in range(-FAR_HALF, FAR_HALF, 1024):
		for x: int in range(-FAR_HALF, FAR_HALF, 1024):
			wait.append(Rect2i(x, z + 512, 1024, 1024))
	var field: Rect2i = Rect2i(-HALF, -HALF, HALF * 2, HALF * 2)
	while not wait.is_empty():
		var area: Rect2i = wait.pop_back()
		if field.encloses(area) or STRIP.encloses(area):
			continue
		var middle: Vector2 = Vector2(area.get_center())
		var away: float = middle.distance_to(middle.clamp(Vector2(STRIP.position), Vector2(STRIP.end)))
		if area.size.x > 256 and (area.intersects(field) or area.intersects(STRIP) or away < area.size.x * 0.95):
			var half: Vector2i = area.size / 2
			for corner: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i.ONE]:
				wait.append(Rect2i(area.position + corner * half, half))
			continue
		squares.append(area)
	var count: int = 0
	for area: Rect2i in squares:
		var middle: Vector2 = Vector2(area.get_center())
		var is_near: bool = middle.distance_to(middle.clamp(Vector2(STRIP.position), Vector2(STRIP.end))) < 420.0
		var title: String = "Mountain_%d" % count
		var node: MeshInstance3D = _stand(folder, _saved(_mountain(area, near if is_near else far), "mountain_%d" % count), title)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		count += 1
	print("WORLD_MOUNTAINS %d squares of 2048 triangles" % count)


func _beyond(p: Vector2) -> float:
	if Rect2(LAND).has_point(p) or (p.y == LAND.end.y and absf(p.x) <= HALF):
		return _high(p)
	return _relief.beyond(p, _lay_of(p))


func _mountain(area: Rect2i, paint: ShaderMaterial) -> ArrayMesh:
	const MANY: int = 32
	const ROW: int = MANY + 3
	var step: float = float(area.size.x) / MANY
	var high: PackedFloat32Array = []
	for z: int in range(-1, MANY + 2):
		for x: int in range(-1, MANY + 2):
			high.append(_beyond(Vector2(area.position) + Vector2(x, z) * step))
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z: int in range(-1, MANY + 2):
		for x: int in range(-1, MANY + 2):
			# the outer ring is the rim, right under the edge
			var at: Vector2i = Vector2i(x, z).clampi(0, MANY)
			var i: int = (at.y + 1) * ROW + at.x + 1
			var is_rim: bool = at != Vector2i(x, z)
			tool.set_normal(Vector3(high[i - 1] - high[i + 1], step * 2.0, high[i - ROW] - high[i + ROW]).normalized())
			tool.add_vertex(Vector3(area.position.x + at.x * step, high[i] - (step * 1.5 if is_rim else 0.0), area.position.y + at.y * step))
	_weave(tool, ROW, func(_x: int, _z: int) -> bool: return true)
	tool.set_material(paint)
	return tool.commit()


func _water() -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gone: float = 0.0
	var rows: int = 0
	for i: int in range(0, _stream_at.size(), 3):
		var p: Vector2 = _stream_at[i]
		var way: Vector2 = (_stream_at[mini(i + 3, _stream_at.size() - 1)] - _stream_at[maxi(i - 3, 0)]).normalized()
		if i > 0:
			gone += p.distance_to(_stream_at[i - 3])
		for k: int in 5:
			var share: float = k / 4.0
			var spot: Vector2 = p + way.orthogonal() * (share - 0.5) * 2.0 * (WATER_WIDE + 2.2)
			tool.set_normal(Vector3.UP)
			tool.set_uv(Vector2(share, gone))
			tool.add_vertex(Vector3(spot.x, _level[i], spot.y))
		rows += 1
	for r: int in rows - 1:
		for k: int in 4:
			var i: int = r * 5 + k
			for corner: int in [i, i + 5, i + 1, i + 1, i + 5, i + 6]:
				tool.add_index(corner)
	tool.set_material(_shader("stream", "world_water", {}, {}))
	var node: MeshInstance3D = _stand(_world.get_node(^"Far"), _saved(tool.commit(), "stream"), "Stream")
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The image of the small map, one dot for each metre of the stretch and of the end of the field.
## r: how far the edge of what stops the hero is (0.5 is the edge, more is inside, 16 m from end to end), g: water, b: road.
func _draw_map() -> void:
	var wide: int = 1024
	var tall: int = 1536
	var solid: PackedByteArray = []
	solid.resize(wide * tall)
	for z: int in tall:
		for x: int in wide:
			var p: Vector2 = Vector2(LAND.position) + Vector2(x + 0.5, z + 0.5)
			if p.y >= 512.0 and absf(p.x) > 256.0:
				solid[z * wide + x] = 1
			elif _slope(p, 2.5).y < 0.80:
				solid[z * wide + x] = 1
	# small dots of slope are only noise
	_drop_small(solid, wide, tall, 26)
	var field: Node = (load("res://scenes/areas/field.tscn") as PackedScene).instantiate()
	for node: Node in field.get_node(^"Rocks").get_children():
		if node is StaticBody3D:
			_solid.append(Vector3((node as Node3D).position.x, (node as Node3D).position.z, 1.1))
	field.free()
	for rock: Vector3 in _solid:
		if rock.z > 0.8:
			_dot(solid, wide, tall, Vector2(rock.x, rock.y), rock.z)
	for i: int in range(0, _walls.size(), 2):
		for k: int in 5:
			_dot(solid, wide, tall, _walls[i].lerp(_walls[i + 1], k / 4.0), 0.95)
	var inside: PackedFloat32Array = _far_from(solid, wide, tall, 0)
	var outside: PackedFloat32Array = _far_from(solid, wide, tall, 1)
	var data: PackedByteArray = []
	data.resize(wide * tall * 3)
	for i: int in solid.size():
		data[i * 3] = int(clampf(0.5 + (inside[i] - outside[i]) / 16.0, 0.0, 1.0) * 255.0)
	for line: Array in [[_stream_at, 1, 4.2], [_road_at, 2, 1.6]]:
		for p: Vector2 in line[0]:
			var reach: float = line[2]
			var middle: Vector2 = p - Vector2(LAND.position)
			for z: int in range(maxi(floori(middle.y - reach), 0), mini(ceili(middle.y + reach), tall)):
				for x: int in range(maxi(floori(middle.x - reach), 0), mini(ceili(middle.x + reach), wide)):
					if Vector2(x + 0.5, z + 0.5).distance_to(middle) < reach:
						data[(z * wide + x) * 3 + int(line[1])] = 255
	var image: Image = Image.create_from_data(wide, tall, false, Image.FORMAT_RGB8, data)
	ResourceSaver.save(ImageTexture.create_from_image(image), PLACE + "map.res", ResourceSaver.FLAG_COMPRESS)


func _dot(solid: PackedByteArray, wide: int, tall: int, p: Vector2, reach: float) -> void:
	var middle: Vector2 = p - Vector2(LAND.position)
	for z: int in range(maxi(floori(middle.y - reach), 0), mini(ceili(middle.y + reach) + 1, tall)):
		for x: int in range(maxi(floori(middle.x - reach), 0), mini(ceili(middle.x + reach) + 1, wide)):
			if Vector2(x + 0.5, z + 0.5).distance_to(middle) <= reach:
				solid[z * wide + x] = 1


func _drop_small(solid: PackedByteArray, wide: int, tall: int, least: int) -> void:
	var seen: PackedByteArray = []
	seen.resize(solid.size())
	for start: int in solid.size():
		if solid[start] == 0 or seen[start] == 1:
			continue
		var group: PackedInt32Array = [start]
		seen[start] = 1
		var next: int = 0
		while next < group.size():
			var i: int = group[next]
			next += 1
			var x: int = i % wide
			for other: int in [i - 1 if x > 0 else -1, i + 1 if x < wide - 1 else -1, i - wide, i + wide]:
				if other >= 0 and other < solid.size() and solid[other] == 1 and seen[other] == 0:
					seen[other] = 1
					group.append(other)
		if group.size() < least:
			for i: int in group:
				solid[i] = 0


## Metres to the nearest dot of that kind, up to 9, in two passes.
func _far_from(solid: PackedByteArray, wide: int, tall: int, kind: int) -> PackedFloat32Array:
	var far: PackedFloat32Array = []
	far.resize(solid.size())
	for i: int in solid.size():
		far[i] = 0.0 if solid[i] == kind else 9.0
	for z: int in range(1, tall - 1):
		for x: int in range(1, wide - 1):
			var i: int = z * wide + x
			if far[i] > 0.0:
				far[i] = minf(far[i], minf(minf(far[i - 1], far[i - wide]) + 1.0, minf(far[i - wide - 1], far[i - wide + 1]) + 1.414))
	for z: int in range(tall - 2, 0, -1):
		for x: int in range(wide - 2, 0, -1):
			var i: int = z * wide + x
			if far[i] > 0.0:
				far[i] = minf(far[i], minf(minf(far[i + 1], far[i + wide]) + 1.0, minf(far[i + wide + 1], far[i + wide - 1]) + 1.414))
	return far


## The paths of the enemies, piece by piece, and then each piece to its file.
func _finish_pieces() -> void:
	for key: Vector2i in _pieces:
		var area: Rect2 = Rect2(STRIP.position + key * PIECE, Vector2.ONE * PIECE)
		var source: NavigationMeshSourceGeometryData3D = NavigationMeshSourceGeometryData3D.new()
		var faces: PackedVector3Array = []
		var grown: Rect2 = area.grow(4.0)
		for z: int in int(grown.size.y / 2.0):
			for x: int in int(grown.size.x / 2.0):
				var p: Vector2 = grown.position + Vector2(x, z) * 2.0
				var corners: Array[Vector3] = []
				for off: Vector2 in [Vector2.ZERO, Vector2(2, 0), Vector2(2, 2), Vector2(0, 2)]:
					var spot: Vector2 = (p + off).clamp(Vector2(LAND.position), Vector2(LAND.end))
					corners.append(Vector3(spot.x, _high(spot), spot.y))
				for c: int in [0, 2, 1, 0, 3, 2] if (corners[1] - corners[0]).cross(corners[2] - corners[0]).y > 0.0 else [0, 1, 2, 0, 2, 3]:
					faces.append(corners[c])
		source.add_faces(faces, Transform3D())
		for other: Vector2i in _pieces:
			if maxi(absi(other.x - key.x), absi(other.y - key.y)) > 1:
				continue
			for node: Node in _bodies[other].get_children():
				var shape: CollisionShape3D = node
				if shape.shape is HeightMapShape3D or not grown.has_point(Vector2(shape.position.x, shape.position.z)):
					continue
				var outline: PackedVector2Array = []
				# from under the ground to over its top: the faces of rock are taller than a man
				var top: float = 5.0
				if shape.shape is CylinderShape3D:
					for k: int in 6:
						outline.append(Vector2.from_angle(k * TAU / 6.0) * (shape.shape as CylinderShape3D).radius + Vector2(shape.position.x, shape.position.z))
				else:
					var flat: PackedVector2Array = []
					for point: Vector3 in shape.shape.get_debug_mesh().get_faces():
						var spot: Vector3 = shape.transform * point
						flat.append(Vector2(spot.x, spot.z))
						top = maxf(top, spot.y - shape.position.y + 1.0)
					outline = Geometry2D.convex_hull(flat)
				var ring: PackedVector3Array = []
				for point: Vector2 in outline:
					ring.append(Vector3(point.x, 0.0, point.y))
				source.add_projected_obstruction(ring, shape.position.y - 4.0, 4.0 + top, false)
		var paths: NavigationMesh = NavigationMesh.new()
		paths.cell_size = 0.25
		paths.cell_height = 0.25
		paths.agent_height = 1.75
		paths.agent_radius = 0.75
		paths.agent_max_climb = 0.5
		paths.agent_max_slope = 38.0
		paths.region_min_size = 24.0
		paths.border_size = 2.0
		paths.filter_baking_aabb = AABB(Vector3(area.position.x - 2.0, -80.0, area.position.y - 2.0), Vector3(PIECE + 4.0, 200.0, PIECE + 4.0))
		NavigationServer3D.bake_from_source_geometry_data(paths, source)
		var region: NavigationRegion3D = NavigationRegion3D.new()
		region.name = "Paths"
		region.navigation_mesh = paths
		_pieces[key].add_child(region)
		_give(_pieces[key], _pieces[key])
		var packed: PackedScene = PackedScene.new()
		packed.pack(_pieces[key])
		var file: String = PLACE + "piece_%d_%d.scn" % [key.x, key.y]
		var saved: int = ResourceSaver.save(packed, file, ResourceSaver.FLAG_COMPRESS)
		print("PIECE %s saved %d, %d nodes, %d paths, %d KB" % [key, saved, _pieces[key].get_child_count(), paths.get_polygon_count(), FileAccess.get_file_as_bytes(file).size() / 1024])
	var far: Node3D = _world.get_node(^"Far")
	_give(far, far)
	var rest: PackedScene = PackedScene.new()
	rest.pack(far)
	ResourceSaver.save(rest, PLACE + "far.scn", ResourceSaver.FLAG_COMPRESS)


func _give(node: Node, owner_of: Node) -> void:
	for child: Node in node.get_children():
		child.owner = owner_of
		_give(child, owner_of)
