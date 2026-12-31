class_name BloodTrail
extends Node3D
## Blood on the ground, from near the road to a hidden place: drops far from each other at first, and pools at the end.

const LONGEST: float = 78.0
const FROM_ROAD: float = 3.5
const STEP: Vector2 = Vector2(2.6, 1.1)
const SEEN: float = 46.0
const DARK: Color = Color(0.30, 0.012, 0.010)
const PICTURES: int = 3
const DOTS: int = 128

static var _pictures: Array[ImageTexture] = []


## The way over the ground, from the place back to the road or as far as it goes.
static func way(from: Vector2, road: PackedVector2Array) -> PackedVector2Array:
	var nearest: Vector2 = road[0]
	for dot: Vector2 in road:
		if dot.distance_squared_to(from) < nearest.distance_squared_to(from):
			nearest = dot
	var toward: Vector2 = (nearest - from).normalized()
	var long: float = clampf(from.distance_to(nearest) - FROM_ROAD, 12.0, LONGEST)
	var side: Vector2 = toward.orthogonal()
	var phase: float = from.x * 0.7
	var dots: PackedVector2Array = []
	var gone: float = 1.6
	while gone < long:
		var share: float = gone / long
		var sway: float = sin(share * 7.0 + phase) * 2.6 * sin(share * PI)
		dots.append(from + toward * gone + side * sway)
		gone += lerpf(STEP.y, STEP.x, share)
	return dots


func lay(world: OpenWorld, from: Vector2, road: PackedVector2Array) -> void:
	var dots: PackedVector2Array = way(from, road)
	for i: int in dots.size():
		var near: float = 1.0 - float(i) / dots.size()
		var size: float = randf_range(0.55, 0.95) * lerpf(0.9, 1.9, near * near)
		var spot: Decal = Decal.new()
		spot.texture_albedo = picture(i)
		spot.modulate = DARK
		spot.size = Vector3(size, 1.6, size * randf_range(1.0, 1.5))
		spot.upper_fade = 0.2
		spot.lower_fade = 0.2
		spot.distance_fade_enabled = true
		spot.distance_fade_begin = SEEN
		spot.distance_fade_length = 10.0
		# the ground and what grows on it, never the bodies
		spot.cull_mask = 1
		add_child(spot)
		spot.global_position = world.ground_point(dots[i].x + randf_range(-0.3, 0.3), dots[i].y + randf_range(-0.3, 0.3)) + Vector3.UP * 0.1
		spot.rotation.y = randf() * TAU


static func picture(which: int) -> ImageTexture:
	if _pictures.is_empty():
		for i: int in PICTURES:
			_pictures.append(_paint(i))
	return _pictures[which % PICTURES]


## A pool with a ragged edge and some drops around it.
static func _paint(luck: int) -> ImageTexture:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 40 + luck
	noise.frequency = 0.045
	var chance: RandomNumberGenerator = RandomNumberGenerator.new()
	chance.seed = 9 + luck
	var drops: Array[Vector3] = [Vector3(0.0, 0.0, 0.46)]
	for i: int in 9:
		var out: Vector2 = Vector2.from_angle(chance.randf() * TAU) * chance.randf_range(0.5, 0.86)
		drops.append(Vector3(out.x, out.y, chance.randf_range(0.04, 0.12)))
	var image: Image = Image.create(DOTS, DOTS, true, Image.FORMAT_RGBA8)
	for y: int in DOTS:
		for x: int in DOTS:
			var at: Vector2 = (Vector2(x, y) + Vector2.ONE * 0.5) / DOTS * 2.0 - Vector2.ONE
			var full: float = 0.0
			for drop: Vector3 in drops:
				var edge: float = drop.z * (1.0 + noise.get_noise_2d(x, y) * 0.9)
				full = maxf(full, 1.0 - smoothstep(edge * 0.82, edge, at.distance_to(Vector2(drop.x, drop.y))))
			var shade: float = 0.75 + noise.get_noise_2d(y * 2.0, x * 2.0) * 0.35
			image.set_pixel(x, y, Color(shade, shade, shade, full * 0.92))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
