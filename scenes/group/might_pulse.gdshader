shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Behind whoever gets the strength: thin lines are pulled into the breast, and then the power rises from the feet in long tongues.
// The card stands on the ground: UV.y is 1 at the feet.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0, 0.93, 0.80);
uniform float power = 1.0;
uniform float t = 0.0;
uniform float seed = 0.0;

void fragment() {
	// Coming in, around the breast.
	vec2 p = (UV - vec2(0.5, 0.66)) * vec2(2.0, 2.0);
	float r = length(p);
	float a = (atan(p.y, p.x) / TAU + 0.5) * 34.0;
	float pick = fract(sin((floor(a) + seed * 61.0) * 91.7) * 437.5);
	float side = abs(fract(a) - 0.5) * r;
	float into = clamp(t / 0.30, 0.0, 1.0);
	float head = mix(0.55 + pick * 0.35, 0.06, into * into);
	float line = smoothstep(0.020, 0.0, side) * smoothstep(head, head + 0.03, r) * smoothstep(head + 0.30, head + 0.03, r);
	line *= step(0.45, pick) * smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.24, 0.32, t));
	// Going up.
	float up = 1.0 - UV.y;
	float go = clamp((t - 0.20) / 0.80, 0.0, 1.0);
	float x = abs(UV.x - 0.5) * 2.0;
	float top = 1.0 - pow(1.0 - min(go / 0.35, 1.0), 3.0);
	float long_one = texture(noise, vec2(UV.x * 0.55 + seed, up * 0.10 - t * 0.55)).r;
	float fine = texture(noise, vec2(UV.x * 1.5 + seed * 3.0, up * 0.16 - t * 1.1)).r;
	float tongue = long_one * 0.65 + fine * 0.35;
	float wide = mix(0.62, 0.20, up) * (0.55 + 0.45 * top);
	float shape = smoothstep(wide, wide * 0.25, x + (0.5 - tongue) * 0.55);
	float high = smoothstep(top * (0.55 + 0.45 * tongue), top * 0.15, up) * smoothstep(0.0, 0.05, up);
	float eaten = smoothstep(go * 1.15 - 0.25, go * 1.15, tongue + 0.12);
	float streak = pow(clamp(tongue * 1.45, 0.0, 1.0), 3.0);
	float surge = shape * high * eaten * streak * step(0.20, t) * (1.0 - go * go);
	ALBEDO = mix(tint, vec3(1.0), clamp(surge - 0.6, 0.0, 0.5)) * (line * 1.0 + surge * 1.7) * power;
}
