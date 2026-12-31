shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A crack that runs in the ground: black inside, with light on its broken edges. UV.x crosses it and UV.y goes along, in metres.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0, 0.36, 0.08);
uniform float reach = 0.0;
uniform float fade = 1.0;
/// 0 only the edges shine, 1 the whole crack does.
uniform float heat = 0.0;
/// How much of the heat is seen inside.
uniform float fill = 1.0;
uniform float seed = 0.0;
uniform float wide = 1.4;
uniform float power = 1.0;

float rnd(float n) {
	return fract(sin(n * 91.17) * 4375.85);
}

void fragment() {
	float y = UV.y;
	// Broken lines of stone, not waves.
	float cell = y * 1.7 + seed * 9.0;
	float bend = mix(rnd(floor(cell)), rnd(floor(cell) + 1.0), fract(cell)) - 0.5;
	float tooth = y * 4.3 + step(0.5, UV.x) * 31.0 + seed * 5.0;
	float bite = mix(rnd(floor(tooth)), rnd(floor(tooth) + 1.0), fract(tooth));
	float x = abs((UV.x - 0.5) * wide - bend * 0.42);
	float ends = clamp(min(y / 0.7 + 0.25, (reach - y) / 0.9), 0.0, 1.0);
	float half_wide = (0.13 + 0.20 * bite) * pow(ends, 0.7) * mix(0.75, 1.0, fade);
	float inside = 1.0 - smoothstep(half_wide - 0.035, half_wide + 0.005, x);
	// Thin cracks that leave it.
	float vein = 1.0 - smoothstep(0.0, 0.05, abs(texture(noise, vec2(UV.x * 0.16 + seed, y * 0.10)).r - 0.5));
	vein *= (1.0 - smoothstep(0.12, 0.62, x)) * ends;
	float edge = inside * smoothstep(half_wide - 0.07, half_wide, x);
	float flow = texture(noise, vec2(UV.x * 0.3, y * 0.14 - TIME * 0.07 + seed)).r;
	float glow = exp(-max(x - half_wide, 0.0) * 7.0) * 0.42 * heat * ends;
	// Black crusts over what burns below.
	float below = texture(noise, vec2(UV.x * 0.42 + TIME * 0.02, y * 0.30 + seed)).r;
	float crust = smoothstep(0.62 - 0.30 * heat, 0.80 - 0.22 * heat, below * 0.65 + flow * 0.35);
	// What burns is deep: the broken rim stays black.
	float deep = 1.0 - smoothstep(half_wide * 0.10, half_wide * 0.88, x);
	float hot = edge * (0.30 + 0.45 * heat) * (1.0 - 0.9 * fill) + inside * deep * (0.25 + 0.75 * crust) * heat * fill * 0.9 + vein * (0.03 + 0.30 * heat) + glow;
	float frame = 1.0 - smoothstep(wide * 0.36, wide * 0.5, abs(UV.x - 0.5) * wide);
	vec3 light = (tint * hot + vec3(0.55, 0.38, 0.16) * inside * deep * deep * crust * fill * heat * heat * heat * below) * power * fade;
	ALBEDO = light * 1.25;
	ALPHA = clamp(max(inside * 0.96, max(vein * 0.7, glow * 0.6)), 0.0, 1.0) * fade * frame;
}
