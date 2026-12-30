shader_type spatial;
render_mode blend_add, unshaded, cull_back, shadows_disabled;
// The seven parts of the fallen crown. Each one glows from inside after its king fell; the others stay as they are.
uniform float lit[7];
uniform vec3 glow : source_color = vec3(1.0, 0.62, 0.20);
varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float turn = fract(atan(at.x, -at.z) / 6.2831853 + 1.0) * 7.0;
	int part = clamp(int(floor(turn)), 0, 6);
	float inside = smoothstep(0.0, 0.07, fract(turn)) * smoothstep(1.0, 0.93, fract(turn));
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float breath = 0.88 + 0.12 * sin(TIME * 1.3 + float(part));
	ALBEDO = glow * lit[part] * inside * breath * (0.10 + 0.75 * edge);
}
