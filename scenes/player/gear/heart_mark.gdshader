shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A heart of dark gold with a crack, turned to the camera, that beats.

uniform float beat = 0.0;
uniform float light = 1.0;
uniform float part = 1.0;
uniform float ahead = 0.5;

float heart(vec2 p) {
	p.x = abs(p.x);
	if (p.y + p.x > 1.0) {
		return length(p - vec2(0.25, 0.75)) - 0.35355;
	}
	vec2 a = p - vec2(0.0, 1.0);
	vec2 b = p - 0.5 * max(p.x + p.y, 0.0);
	return sqrt(min(dot(a, a), dot(b, b))) * sign(p.x - p.y);
}

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	vec4 place = MODEL_MATRIX[3];
	place.xyz += normalize(CAMERA_POSITION_WORLD - place.xyz) * ahead;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2], place);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0) * 1.05 + vec2(0.0, 0.55);
	float d = heart(p);
	// The line goes away with the time that is left.
	float turn = atan(p.x, p.y - 0.5) / 6.2831853 + 0.5;
	float line = (1.0 - smoothstep(0.018, 0.045, abs(d))) * step(turn, part);
	float crack = (1.0 - smoothstep(0.012, 0.03, abs(p.x - 0.09 * sign(sin(p.y * 17.0)) * fract(p.y * 2.7)))) * step(d, 0.0) * smoothstep(0.15, 0.5, p.y);
	float inside = step(d, 0.0) * (0.16 + 0.30 * beat) * (1.0 + d * 2.0);
	float glow = exp(-max(d, 0.0) * 9.0) * (0.10 + 0.28 * beat) * (1.0 - smoothstep(0.7, 1.0, max(abs(UV.x * 2.0 - 1.0), abs(UV.y * 2.0 - 1.0))));
	ALBEDO = (vec3(1.0, 0.70, 0.34) * (line * 1.5 + crack) + vec3(1.0, 0.08, 0.06) * (inside + glow) * 1.6) * light;
}
