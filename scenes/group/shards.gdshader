shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Pieces that fly from where they were. The whole flight is made here. CUSTOM0: the middle of the piece and a number of its own.

uniform float age = 0.0;
uniform float seconds = 0.7;
uniform float speed = 5.0;
uniform float fall = 9.0;
uniform vec3 middle = vec3(0.0);
uniform vec3 tint = vec3(0.8, 0.9, 1.0);
uniform float shadow = 0.0;
uniform float power = 1.0;

varying float own;
varying float left;

vec3 turned(vec3 v, vec3 axis, float angle) {
	return v * cos(angle) + cross(axis, v) * sin(angle) + axis * dot(axis, v) * (1.0 - cos(angle));
}

void vertex() {
	own = CUSTOM0.w;
	vec3 home = CUSTOM0.xyz;
	vec3 out_way = home - middle;
	out_way = normalize(out_way + vec3(fract(own * 7.3) - 0.5, fract(own * 3.7) * 0.7 - 0.15, fract(own * 5.1) - 0.5) * 0.9);
	float brake = (1.0 - exp(-age * 5.0)) / 5.0;
	float hurry = speed * (0.45 + fract(own * 11.7) * 0.95);
	vec3 axis = normalize(vec3(fract(own * 2.3) - 0.5, fract(own * 4.9) - 0.5, fract(own * 9.1) - 0.5) + 0.001);
	left = 1.0 - smoothstep(0.35 + fract(own * 6.1) * 0.35, 1.0, age / seconds);
	vec3 local = turned(VERTEX - home, axis, age * (6.0 + fract(own * 8.3) * 16.0)) * (0.35 + 0.65 * left);
	NORMAL = turned(NORMAL, axis, age * (6.0 + fract(own * 8.3) * 16.0));
	VERTEX = home + out_way * hurry * brake * 2.2 + vec3(0.0, -fall * age * age * 0.5, 0.0) + local;
}

void fragment() {
	// UV: corners of the piece, so that the edge is lighter than the middle.
	float corner = min(min(UV.x, UV.y), 1.0 - UV.x - UV.y);
	float edge = 1.0 - smoothstep(0.03, 0.10, corner);
	float glint = pow(abs(dot(normalize(NORMAL), normalize(VIEW + vec3(0.3, 0.5, 0.0)))), 9.0);
	float hot = exp(-age * 7.0);
	float light = (0.16 + edge * 0.8 + glint * 2.4 + hot * 0.8) * left;
	vec3 glass = tint * light * power;
	vec3 smoke = vec3(0.006, 0.006, 0.01) * left + vec3(0.62, 0.64, 0.74) * (edge * 0.34 + hot * 0.10) * left * power;
	ALBEDO = mix(glass, smoke, shadow);
	ALPHA = mix(0.30, 0.88, shadow) * left;
}
