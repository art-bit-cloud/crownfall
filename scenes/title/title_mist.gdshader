shader_type spatial;
// Mist that crosses the valley between two pictures: two cloths of noise that go at different paces.
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never;

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(0.35, 0.45, 0.58);
uniform float power = 0.6;
uniform vec2 size = vec2(3.0, 1.0);
uniform vec2 pace = vec2(0.004, 0.0);
uniform float seed = 0.0;
// How much of each side fades away.
uniform float side = 0.08;
// 1: only shafts of light that fall from the clouds.
uniform float is_light = 0.0;
// Where the shafts come from, in the picture.
uniform vec2 heart = vec2(0.5, 0.0);

void fragment() {
	float alpha;
	if (is_light > 0.5) {
		vec2 from = UV - heart;
		float fan = from.x / (from.y + 0.35);
		float shaft = texture(noise, vec2(fan * 0.55 + seed, TIME * 0.004)).r * 0.65 + texture(noise, vec2(fan * 1.7 + 0.3, TIME * 0.007 + 0.5)).r * 0.35;
		alpha = smoothstep(0.46, 0.72, shaft) * smoothstep(0.0, 0.16, from.y) * smoothstep(1.0, 0.25, UV.y) * smoothstep(1.15, 0.2, abs(fan));
	} else {
		vec2 at = UV * size + seed;
		vec2 bend = vec2(texture(noise, at * 0.7 + TIME * pace * 0.4).r - 0.5) * 0.12;
		float one = texture(noise, at + bend + TIME * pace).r;
		float two = texture(noise, at * vec2(2.3, 2.0) - bend + TIME * pace * 1.9 + 0.37).r;
		alpha = smoothstep(0.40, 0.68, one * 0.68 + two * 0.32);
		// no edge is seen
		alpha *= smoothstep(0.0, 0.42, UV.y) * smoothstep(1.0, 0.55, UV.y) * smoothstep(0.0, side, UV.x) * smoothstep(1.0, 1.0 - side, UV.x);
	}
	ALBEDO = tint;
	ALPHA = clamp(alpha * power, 0.0, 0.92);
}
