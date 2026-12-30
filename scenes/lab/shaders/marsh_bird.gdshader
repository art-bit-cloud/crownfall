shader_type spatial;
// Crows far above, going round. Each one is two triangles that beat.
render_mode unshaded, cull_disabled, shadows_disabled;

void vertex() {
	float seed = float(INSTANCE_ID) * 1.713;
	float turn = TIME * (0.075 + fract(seed) * 0.02) + seed * 0.55;
	float wide = 34.0 + fract(seed * 3.1) * 26.0;
	float beat = sin(TIME * (6.0 + fract(seed) * 2.0) + seed * 9.0) * smoothstep(-0.2, 0.6, sin(TIME * 0.5 + seed * 4.0));
	vec3 own = VERTEX;
	own.y += abs(own.x) * beat * 0.7;
	mat2 face = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn)));
	own.xz = face * own.xz;
	VERTEX = own + vec3(cos(turn) * wide, sin(seed * 5.0 + TIME * 0.2) * 5.0, -sin(turn) * wide);
}

void fragment() {
	ALBEDO = vec3(0.020, 0.024, 0.018);
}
