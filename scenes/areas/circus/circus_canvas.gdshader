shader_type spatial;
// Old striped canvas of the circus: sewn strips, patches, dirt and, on the gate, two eyes cut in it.
// UV.x counts strips, 1 - UV.y is metres; COLOR.r is shade and COLOR.g the width of a strip / 4. Made by art/circus.py.
render_mode cull_disabled;

#include "res://scenes/areas/shaders/night.gdshaderinc"

uniform vec3 wine : source_color = vec3(0.545, 0.268, 0.268);
uniform vec3 cream : source_color = vec3(0.690, 0.680, 0.610);
uniform vec3 patch_brown : source_color = vec3(0.520, 0.440, 0.345);
uniform float patches = 0.16;
uniform float dirt = 1.0;
uniform float thread = 1.0;
uniform bool has_eyes = false;
// Metres that the foot of the canvas is torn, and the lip of the gate.
uniform float torn = 0.9;

varying vec3 local;
varying vec3 place;

// Creases of old cloth that was folded and hung again.
float crease(vec2 p) {
	float bend = night_noise(p * 0.7) * 2.0;
	float a = 1.0 - abs(night_noise(vec2(p.x * 1.6 + p.y * 0.5, p.y * 0.42 - p.x * 0.2) + bend) * 2.0 - 1.0);
	float b = 1.0 - abs(night_noise(vec2(p.x * 2.9 - p.y * 0.9, p.y * 1.1) + 31.0 + bend) * 2.0 - 1.0);
	return pow(a, 4.0) * 0.7 + pow(b, 5.0) * 0.45;
}

float cloth(vec2 p) {
	return crease(p) * 0.42 + night_noise(p * vec2(0.75, 0.50)) * 0.45 + night_noise(p * vec2(2.3, 1.9) + 7.0) * 0.33 + night_noise(p * 7.0) * 0.22;
}

// Below zero inside the eye: a half moon with the round side up, leaning outwards.
float eye(vec2 p, vec2 at, float lean) {
	vec2 q = p - at;
	q = vec2(q.x * cos(lean) + q.y * sin(lean), q.y * cos(lean) - q.x * sin(lean));
	float dome = length(vec2(q.x, q.y + 0.45) * vec2(1.0, 1.10)) - 2.45;
	return max(dome, -(q.y + 0.10 - 0.055 * q.x * q.x)) + (night_noise(p * 3.0) - 0.5) * 0.08;
}

// Short threads across a seam that is off metres away and along metres long.
float stitch(float off, float along, float pixel) {
	float each = abs(fract(along * 2.4) - 0.5) / 2.4;
	return (1.0 - smoothstep(0.030, 0.030 + pixel, each)) * (1.0 - smoothstep(0.15, 0.15 + pixel, abs(off)));
}

void vertex() {
	local = VERTEX;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * sin(TIME * 0.9 + place.x * 0.45 + place.y * 0.3) * 0.035;
}

void fragment() {
	if (!IN_SHADOW_PASS && covers_hero(place, CAMERA_POSITION_WORLD, screen_dots(FRAGCOORD.xy), 1.0, 0.8)) {
		discard;
	}
	// torn foot: long rags between deep cuts
	float rag = night_noise(vec2((place.x + place.z) * 1.9, 3.0)) * 0.62 + night_noise(vec2((place.x - place.z) * 6.5, 9.0)) * 0.38;
	if (place.y < torn * smoothstep(0.42, 0.85, rag) * 1.6 || (has_eyes && 1.0 - UV.y > 8.0 - 1.1 * smoothstep(0.40, 0.80, rag))) {
		discard;
	}
	float wide = COLOR.g * 4.0;
	float strip = floor(UV.x + 0.0001);
	float inside = fract(UV.x + 0.0001);
	// measured inside its own strip: the strips get narrower on the way up
	vec2 p = vec2(inside * wide + strip * 7.3, 1.0 - UV.y);
	float pixel = max(length(fwidth(vec2(UV.x * wide, UV.y))), 0.004);
	float edge = min(inside, 1.0 - inside) * wide;
	float is_wine = step(0.5, fract(strip * 0.5));
	float luck = night_hash(vec2(strip, 3.0));
	vec3 color = mix(cream, wine, is_wine) * (0.86 + 0.26 * luck);
	// patches: a piece of another cloth over part of a strip
	float tall = 1.9;
	float row = floor(p.y / tall + luck * 5.0);
	float in_row = fract(p.y / tall + luck * 5.0) * tall;
	vec2 dice = vec2(night_hash(vec2(strip + 0.5, row * 1.7)), night_hash(vec2(row + 7.0, strip * 2.3)));
	float has = step(dice.x, patches);
	vec2 hole = vec2(0.10 + 0.10 * dice.y, 0.12) * vec2(wide, tall);
	float rim = min(min(inside * wide - hole.x, wide - hole.x * 0.4 - inside * wide), min(in_row - hole.y, tall - hole.y - in_row));
	float on = has * smoothstep(0.0, pixel, rim);
	vec3 other = dice.y < 0.45 ? patch_brown : (dice.y < 0.75 ? mix(wine, patch_brown, 0.35) : cream * 0.72);
	color = mix(color, other * (0.85 + 0.3 * dice.x / max(patches, 0.01)), on);
	// thread: along the strips and around the patches
	float near = 1.0 - smoothstep(0.03, 0.09, pixel);
	float sewn = stitch(edge, p.y + luck, pixel) * (1.0 - on);
	float by_side = min(inside * wide - hole.x, wide - hole.x * 0.4 - inside * wide);
	sewn = max(sewn, has * step(-0.12, rim) * stitch(rim, by_side < min(in_row - hole.y, tall - hole.y - in_row) ? p.y : p.x, pixel));
	sewn *= near * thread;
	float seam = (1.0 - smoothstep(0.0, 0.045 + pixel, edge)) * (1.0 - on) + has * (1.0 - smoothstep(0.0, 0.05 + pixel, abs(rim)));
	// years of rain and mud
	float fold = cloth(p);
	float streak = night_noise(vec2(p.x * 3.1, p.y * 0.22)) * 0.6 + night_noise(vec2(p.x * 9.0, p.y * 0.5)) * 0.4;
	color *= 0.58 + 0.62 * fold;
	color *= mix(1.0, 0.52, dirt * smoothstep(0.42, 0.80, streak));
	color = mix(color, vec3(dot(color, vec3(0.3, 0.59, 0.11))), 0.14);
	float low = smoothstep(2.6, 0.0, place.y + (fold - 0.5) * 1.8);
	color = mix(color, vec3(0.055, 0.045, 0.036), low * 0.72 * dirt);
	color *= 1.0 - 0.55 * clamp(seam, 0.0, 1.0);
	color = mix(color, vec3(0.085, 0.062, 0.040), sewn * 0.95);
	float glow = 0.0;
	if (has_eyes) {
		float cut = min(eye(local.xy, vec2(-3.75, 12.60), 0.20), eye(local.xy, vec2(3.75, 13.10), -0.24));
		if (cut < 0.0) {
			discard;
		}
		float hem = 1.0 - smoothstep(0.17, 0.17 + pixel, cut);
		color = mix(color, cream * (0.60 + 0.3 * fold), hem);
		vec2 round_eye = local.xy - vec2(sign(local.x) * 3.75, 12.6);
		float around = atan(round_eye.y, round_eye.x) * 2.0;
		float spoke = abs(fract(around * 1.9) - 0.5) / 1.9;
		float sew = (1.0 - smoothstep(0.022, 0.022 + pixel * 0.6, spoke)) * smoothstep(0.03, 0.05, cut) * (1.0 - smoothstep(0.32, 0.36, cut));
		color = mix(color, vec3(0.10, 0.075, 0.05), sew * near);
		color *= mix(1.0, 0.55, (1.0 - smoothstep(0.0, 0.035, abs(cut - 0.17))));
		glow = exp(-cut * 1.5);
	}
	float wet = soaked(place) * 0.5;
	ALBEDO = color * mix(0.10, 1.0, COLOR.r) * mix(1.0, 0.75, wet);
	// light that goes through the cloth
	BACKLIGHT = color * 0.55 * (1.0 - 0.6 * seam) * (1.0 - on * 0.5);
	EMISSION = color * vec3(1.0, 0.50, 0.18) * glow * 0.6;
	float weave = near * (sin(p.x * 260.0) * sin(p.y * 260.0));
	float s = 0.05;
	vec2 slope = vec2(cloth(p + vec2(s, 0.0)) - fold, cloth(p + vec2(0.0, s)) - fold) / s;
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 along = normalize(cross(up, n) + vec3(0.0001));
	NORMAL = normalize(n - along * slope.x * 0.24 - up * slope.y * 0.24 + along * weave * 0.02);
	ROUGHNESS = mix(0.95, 0.62, wet);
	SPECULAR = 0.18;
}
