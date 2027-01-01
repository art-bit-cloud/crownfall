shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Two smiling eyes, with nobody around them. They turn to the lens, blink, and shut when it comes near.
uniform float shy = 9.0;
uniform float luck = 0.0;
varying float open;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 way = CAMERA_POSITION_WORLD - at;
	float far = length(way.xz);
	vec3 z = normalize(vec3(way.x, 0.0, way.z) + vec3(0.0001));
	vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), z));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(x, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(z, 0.0), vec4(at, 1.0));
	float t = fract(TIME * 0.13 + luck);
	open = smoothstep(shy, shy * 1.35, far) * (1.0 - smoothstep(0.012, 0.0, abs(t - 0.5) - 0.004));
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, 1.0);
	p.x = abs(p.x) - 0.52;
	p.y = -p.y + p.x * 0.10;
	float dome = length(p * vec2(1.0, 1.05)) - 0.34;
	float cut = length(p + vec2(0.0, 0.20)) - 0.34;
	float shape = max(dome, -cut);
	float edge = max(fwidth(shape), 0.004);
	float lit = (1.0 - smoothstep(-edge, edge, shape)) * step(abs(p.y - 0.10), 0.30 * open);
	ALBEDO = vec3(1.0, 0.60, 0.24) * 2.4;
	ALPHA = lit * open;
}
