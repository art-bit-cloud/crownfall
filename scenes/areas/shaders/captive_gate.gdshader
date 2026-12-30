shader_type spatial;
// The way out to the hunt: the same sky, pulled into a whirl, with the cold light of the other side in the middle.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.05, 0.03, 0.20);
uniform vec3 violet : source_color = vec3(0.42, 0.20, 1.0);
uniform vec3 cold : source_color = vec3(0.62, 0.88, 1.0);
uniform float power = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float far = length(p);
	if (far > 1.0) {
		discard;
	}
	// the look goes in: the arms seem to fall behind the ring
	vec3 look = normalize(vec3(dot(-VIEW, TANGENT), -dot(-VIEW, BINORMAL), max(abs(dot(VIEW, NORMAL)), 0.25)));
	vec2 q = p + look.xy / look.z * 0.30 * (1.0 - far);
	float away = length(q) + 0.001;
	float around = atan(q.y, q.x) / TAU;
	float fall = log(away) * 0.55;
	float arms = textureLod(noise, vec2(around * 2.0 + fall * 1.1 + TIME * 0.045, fall + TIME * 0.11), 1.0).r;
	float fine = textureLod(noise, vec2(around * 5.0 + fall * 2.2 + TIME * 0.09, fall * 2.0 + TIME * 0.21 + arms * 0.2), 0.6).r;
	float stream = smoothstep(0.46, 0.84, arms * 0.62 + fine * 0.38);
	float spark = pow(smoothstep(0.60, 0.92, fine), 3.0);
	float eye = exp(-away * away * 9.0);
	float rim = smoothstep(0.80, 1.0, far);
	vec3 light = deep * (0.5 + arms) + violet * stream * (0.55 + 0.8 * (1.0 - away)) + cold * (stream * stream * 0.50 * (1.2 - away) + spark * 0.9);
	light += cold * eye * (0.42 + 0.45 * fine);
	light += mix(violet, cold, fine) * rim * 1.1;
	ALBEDO = light * power;
}
