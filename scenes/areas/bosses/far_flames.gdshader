shader_type spatial;
// Flames seen from afar: drawn by formula, because each one is a few pixels high.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

uniform vec4 color : source_color = vec4(1.0, 0.55, 0.2, 1.0);
uniform float power = 2.0;
varying float seed;
varying float away;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	seed = fract(at.x * 0.37 + at.z * 0.73) * 40.0;
	away = distance(at, CAMERA_POSITION_WORLD);
	// It turns to the camera but stands upright, and never gets thinner than a point of light.
	vec3 to = CAMERA_POSITION_WORLD - at;
	vec3 right = normalize(vec3(to.z, 0.0, -to.x) + vec3(0.0001, 0.0, 0.0));
	float size = length(MODEL_MATRIX[1].xyz) * (1.0 + away * 0.004);
	vec3 place = at + right * VERTEX.x * size + vec3(0.0, VERTEX.y * size, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(place, 1.0);
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y);
	p.x += sin(TIME * 5.0 + seed + p.y * 5.0) * 0.07 * p.y;
	float wide = 0.23 * sqrt(max(p.y, 0.0)) * (1.0 - p.y) * 2.3;
	float body = smoothstep(wide, wide * 0.25, abs(p.x)) * smoothstep(0.0, 0.06, p.y);
	float halo = exp(-dot(p - vec2(0.0, 0.35), p - vec2(0.0, 0.35)) * 26.0) * 0.28;
	float beat = 0.88 + 0.12 * sin(TIME * 9.0 + seed * 3.0);
	halo *= smoothstep(0.5, 0.3, abs(p.x)) * smoothstep(0.0, 0.2, p.y) * smoothstep(1.0, 0.75, p.y);
	ALBEDO = (mix(color.rgb, vec3(1.0, 0.86, 0.55), body * 0.7) * body + color.rgb * halo) * power * beat * exp(-away * 0.0022);
}
