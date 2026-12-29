shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A blade of light, without a sword around it. UV.y 0 is the point.

uniform vec3 tint = vec3(1.0, 0.95, 0.86);
uniform float power = 1.0;
uniform float seen = 1.0;

void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float y = UV.y;
	float wide = 0.34 * smoothstep(0.0, 0.22, y) * mix(1.0, 0.75, y);
	// The guard of the sword, and the handle.
	wide = mix(wide, 0.92, smoothstep(0.70, 0.715, y) * smoothstep(0.76, 0.745, y));
	wide = mix(wide, 0.13, smoothstep(0.75, 0.76, y));
	float inside = smoothstep(wide, wide - 0.07, x) * smoothstep(1.0, 0.94, y);
	float line = smoothstep(0.10, 0.0, abs(x - wide)) * step(0.02, y) * smoothstep(1.0, 0.94, y);
	float core = smoothstep(0.09, 0.0, x) * smoothstep(0.75, 0.6, y);
	float around = exp(-max(x - wide, 0.0) * 6.0) * 0.16 * smoothstep(0.0, 0.2, y) * smoothstep(1.0, 0.7, y) * smoothstep(1.0, 0.7, x);
	ALBEDO = mix(tint, vec3(1.0), core * 0.6) * (inside * 0.45 + line * 0.9 + core * 0.8 + around) * power * seen;
}
