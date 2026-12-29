shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A crack of white light in a body, turned to the camera. It opens from the middle, stays thin, and tears open when it is closed.

uniform float open_part = 1.0;
/// 0 while it waits, 1 when it bursts.
uniform float burst = 0.0;
uniform float light = 1.0;
uniform float seed = 0.0;
/// Metres towards the camera, so that it lies on the front of the body.
uniform float ahead = 0.4;

float rnd(float n) {
	return fract(sin(n * 91.17 + seed * 13.7) * 4375.85);
}

float zig(float y) {
	float cell = floor(y * 9.0);
	float f = fract(y * 9.0);
	return (mix(rnd(cell), rnd(cell + 1.0), f) - 0.5);
}

void vertex() {
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec4 place = MODEL_MATRIX[3];
	place.xyz += normalize(CAMERA_POSITION_WORLD - place.xyz) * ahead;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size.x, INV_VIEW_MATRIX[1] * size.y, INV_VIEW_MATRIX[2], place);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float reach = open_part * 0.92;
	float end = clamp(1.0 - abs(p.y) / max(reach, 0.001), 0.0, 1.0);
	float x = p.x - zig(p.y * 0.5 + 0.5) * 0.42;
	float wide = (0.012 + burst * 0.065) * pow(end, 0.7);
	float core = 1.0 - smoothstep(wide * 0.5, wide + 0.010, abs(x));
	float glow = exp(-abs(x) * (15.0 - burst * 4.0)) * pow(end, 0.8);
	// Branches that leave the trunk.
	for (int i = 0; i < 5; i++) {
		float k = float(i);
		float y0 = rnd(k + 20.0) * 1.2 - 0.6;
		float side = mod(k, 2.0) * 2.0 - 1.0;
		float x0 = zig(y0 * 0.5 + 0.5) * 0.42;
		float along = (p.x - x0) * side;
		float far = (0.22 + rnd(k + 40.0) * 0.40) * open_part * (1.0 + burst * 0.6);
		float yy = p.y - y0 - along * (rnd(k + 60.0) * 1.6 - 0.5) - (rnd(floor(along * 12.0) + k * 9.0) - 0.5) * 0.05;
		float tail = clamp(1.0 - along / far, 0.0, 1.0) * step(0.0, along) * step(abs(y0), reach);
		core = max(core, (1.0 - smoothstep(0.004, 0.016 + burst * 0.03, abs(yy))) * tail);
		glow += exp(-abs(yy) * 26.0) * tail * 0.35;
	}
	float frame = (1.0 - smoothstep(0.75, 1.0, abs(p.x))) * (1.0 - smoothstep(0.88, 1.0, abs(p.y)));
	ALBEDO = (vec3(1.0) * core * 1.5 + vec3(0.62, 0.80, 1.0) * glow * 0.42) * light * frame;
	ALPHA = 1.0;
}
