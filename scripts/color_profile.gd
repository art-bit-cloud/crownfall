class_name ColorProfile
extends RefCounted
## How the picture of a place is finished: light, contrast, the seven colours of the game and what shines. A profile is a mix of numbers, so
## two of them may be mixed half way. The direction (one of the three proposals) gives the base, and each place only says what it changes.
## Colours here are those of the screen, after the tone curve of the engine.

## Steps on each side of the table of colours.
const SIDE: int = 17
const KINDS: Array[StringName] = [&"day", &"night", &"inside", &"dungeon", &"storm", &"cursed", &"boss"]

## ev: light of the picture, in stops. contrast: 0 is none. sat: all colours. low, mid, high: a push of colour in the darks, middle and lights.
## red, gold, green, blue: how much of each colour stays. turn: how far each colour goes to the one of the palette (wine, old gold, moss, grey blue).
## black, white: the darkest and the lightest of the picture. glow, glow_from: what shines and from which light on. edge: the dark of the corners.
const DIRECTIONS: Array[Dictionary] = [
	{"title": "1. Ouro e Cinza", "ev": 0.0, "contrast": 0.20, "sat": 0.94,
			"low": Vector3(-0.012, 0.0, 0.020), "mid": Vector3(0.006, 0.002, -0.006), "high": Vector3(0.014, 0.009, -0.030),
			"red": 0.98, "gold": 0.92, "green": 0.72, "blue": 0.60, "turn": 0.75, "black": 0.010, "white": 0.985, "glow": 0.26, "glow_from": 1.5, "edge": 0.13},
	{"title": "2. Ferro e Musgo", "ev": 0.05, "contrast": 0.10, "sat": 0.74,
			"low": Vector3(-0.014, 0.006, 0.016), "mid": Vector3(-0.012, 0.006, 0.004), "high": Vector3(-0.004, 0.004, 0.006),
			"red": 1.05, "gold": 0.84, "green": 0.84, "blue": 0.66, "turn": 0.90, "black": 0.016, "white": 0.960, "glow": 0.18, "glow_from": 1.8, "edge": 0.10},
	{"title": "3. Vinho e Carvão", "ev": -0.44, "contrast": 0.42, "sat": 0.90,
			"low": Vector3(0.016, -0.007, 0.002), "mid": Vector3(0.016, 0.000, -0.016), "high": Vector3(0.022, 0.010, -0.034),
			"red": 1.24, "gold": 0.78, "green": 0.50, "blue": 0.42, "turn": 1.0, "black": 0.006, "white": 0.985, "glow": 0.34, "glow_from": 1.35, "edge": 0.17},
]
## Over the direction. ev, contrast, pushes, black and edge are added; the others multiply.
const CHANGES: Dictionary[StringName, Dictionary] = {
	&"day": {},
	&"night": {"ev": 0.24, "contrast": -0.14, "sat": 0.88, "low": Vector3(-0.006, 0.0, 0.014), "mid": Vector3(-0.008, 0.0, 0.010), "high": Vector3(-0.008, 0.0, 0.010), "gold": 1.08, "glow": 1.1, "edge": 0.02},
	&"inside": {"ev": 0.18, "contrast": -0.14, "sat": 1.02, "mid": Vector3(0.008, 0.001, -0.008), "high": Vector3(0.006, 0.002, -0.006), "blue": 0.85, "glow": 1.1, "edge": 0.02},
	&"dungeon": {"ev": 0.26, "contrast": -0.14, "sat": 0.90, "low": Vector3(-0.008, 0.005, 0.002), "mid": Vector3(-0.006, 0.005, -0.002), "gold": 1.06, "glow": 1.05, "edge": 0.05},
	&"storm": {"contrast": 0.06, "sat": 1.06, "low": Vector3(-0.004, 0.0, 0.006), "mid": Vector3(-0.006, 0.0, 0.006), "high": Vector3(-0.016, 0.0, 0.018), "glow": 0.9, "edge": 0.03},
	&"cursed": {"ev": -0.06, "contrast": 0.04, "sat": 0.80, "low": Vector3(0.012, -0.008, 0.002), "mid": Vector3(0.002, 0.004, -0.008), "red": 1.35, "green": 0.75, "blue": 0.70, "glow": 1.15, "edge": 0.05},
	&"boss": {"contrast": 0.08, "sat": 1.02, "low": Vector3(0.008, -0.005, 0.0), "high": Vector3(0.006, 0.0, -0.006), "red": 1.18, "gold": 1.08, "glow": 1.15, "edge": 0.04},
}
const ADDED: Array[String] = ["ev", "contrast", "low", "mid", "high", "black", "edge"]
## Hue, half of the width and where it goes, in turns of the circle.
const HUES: Dictionary[String, Vector3] = {
	"red": Vector3(0.0, 0.055, -0.022), "gold": Vector3(0.140, 0.060, -0.008), "green": Vector3(0.300, 0.115, -0.085), "blue": Vector3(0.590, 0.130, -0.012),
}

var numbers: Dictionary
## Three bytes for each step: red goes fastest, then green, then blue.
var table: PackedByteArray


static func of(direction: int, kind: StringName) -> ColorProfile:
	var made: ColorProfile = ColorProfile.new()
	made.numbers = DIRECTIONS[direction].duplicate()
	var change: Dictionary = CHANGES[kind]
	for what: String in change:
		if what in ADDED:
			made.numbers[what] += change[what]
		else:
			made.numbers[what] *= change[what]
	made._paint()
	return made


func _paint() -> void:
	table.resize(SIDE * SIDE * SIDE * 3)
	var at: int = 0
	for b: int in SIDE:
		for g: int in SIDE:
			for r: int in SIDE:
				var out: Color = color_of(Color(r, g, b) / float(SIDE - 1))
				table[at] = out.r8
				table[at + 1] = out.g8
				table[at + 2] = out.b8
				at += 3


## What a colour of the screen becomes.
func color_of(from: Color) -> Color:
	from.a = 1.0
	var hue: float = from.h
	var keep: float = numbers["sat"]
	var turned: float = 0.0
	# near grey there is no hue to trust
	var strong: float = smoothstep(0.03, 0.25, from.s)
	for name_of: String in HUES:
		var spot: Vector3 = HUES[name_of]
		var far: float = absf(wrapf(hue - spot.x, -0.5, 0.5))
		var share: float = (1.0 - smoothstep(spot.y * 0.5, spot.y * 1.5, far)) * strong
		keep *= lerpf(1.0, numbers[name_of], share)
		turned += spot.z * share * float(numbers["turn"])
	var light: float = _light(from)
	# fire and candles keep their own hue: turned, they would be pink
	turned *= 1.0 - smoothstep(0.35, 0.70, light) * 0.8
	var color: Color = Color.from_hsv(fposmod(hue + turned, 1.0), from.s, from.v)
	# another hue weighs another light: it is given back
	color *= light / maxf(_light(color), 0.0001)
	# what is very strong comes nearer to the others, so that nothing screams
	keep *= 1.0 - 0.22 * smoothstep(0.55, 1.0, from.s) * smoothstep(0.15, 0.5, light)
	var rgb: Vector3 = Vector3(light, light, light).lerp(Vector3(color.r, color.g, color.b), keep)
	var curved: float = _curve(light)
	rgb *= curved / maxf(light, 0.0001)
	# pure black and pure white keep no colour
	var dark: float = pow(1.0 - curved, 3.0) * smoothstep(0.0, 0.14, curved)
	var bright: float = smoothstep(0.45, 0.95, curved) * (1.0 - smoothstep(0.96, 1.0, curved) * 0.6)
	var middle: float = smoothstep(0.03, 0.35, curved) * (1.0 - smoothstep(0.45, 0.9, curved))
	rgb += (numbers["low"] as Vector3) * dark + (numbers["mid"] as Vector3) * middle + (numbers["high"] as Vector3) * bright
	var low: float = numbers["black"]
	var high: float = numbers["white"]
	rgb = Vector3.ONE * low + rgb * (high - low)
	# a channel that passes the top takes the others to the light, and does not change the colour
	var most: float = maxf(rgb.x, maxf(rgb.y, rgb.z))
	if most > high:
		var mean: float = rgb.x * 0.30 + rgb.y * 0.59 + rgb.z * 0.11
		if mean < high:
			rgb = (Vector3.ONE * mean).lerp(rgb, (high - mean) / maxf(most - mean, 0.0001))
	return Color(rgb.x, rgb.y, rgb.z).clamp()


## Darks go down and lights go up around a low middle, and the two ends stay open: the foot never falls to black.
func _curve(light: float) -> float:
	const MIDDLE: float = 0.36
	var power: float = 1.0 + float(numbers["contrast"])
	var out: float
	if light < MIDDLE:
		out = MIDDLE * pow(light / MIDDLE, power)
		out = lerpf(maxf(out, light * 0.72), out, smoothstep(0.02, 0.30, light))
	else:
		out = 1.0 - (1.0 - MIDDLE) * pow((1.0 - light) / (1.0 - MIDDLE), power)
		out = lerpf(out, light, smoothstep(0.55, 1.0, light) * 0.55)
	return out


static func _light(color: Color) -> float:
	return color.r * 0.30 + color.g * 0.59 + color.b * 0.11
