shader_type spatial;
render_mode cull_back;
// Wax: thick and shiny while it is hot, pale and dull when it is hard. Also the rope that goes out of the sleeve.

uniform vec3 hot : source_color = vec3(0.60, 0.45, 0.29);
uniform vec3 cold : source_color = vec3(0.36, 0.31, 0.24);
uniform float hard : hint_range(0.0, 1.0) = 0.0;
uniform bool is_rope = false;
uniform bool is_wave = false;
varying vec3 where;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	if (is_rope) {
		float along = VERTEX.y + 0.5;
		float thick = 0.75 + 0.55 * noise(vec2(UV.y * 9.0 - TIME * 1.6, 1.0)) + 0.35 * noise(vec2(UV.x * 6.0, UV.y * 22.0 - TIME * 2.0));
		// Thin in the middle, where it is pulled.
		VERTEX.xz *= thick * mix(0.62, 1.25, pow(abs(along * 2.0 - 1.0), 1.6));
		vec3 down = (inverse(mat3(MODEL_MATRIX)) * vec3(0.0, -1.0, 0.0));
		VERTEX += down * (sin(along * PI) * 0.22 + 0.10 * max(noise(vec2(along * 26.0 - TIME * 0.8, floor(UV.x * 3.0))) - 0.55, 0.0) * 3.0 * step(NORMAL.y * 0.0 + dot(normalize(down), NORMAL), 2.0) * max(dot(normalize(down), NORMAL), 0.0));
	}
	if (is_wave) {
		// The crest runs, breaks and falls ahead.
		float turn = atan(VERTEX.z, VERTEX.x);
		vec2 at = vec2(cos(turn), sin(turn));
		float crest = 0.35 + 1.1 * noise(at * 5.0 + TIME * 0.7) + 0.7 * noise(at * 14.0 - TIME * 1.3);
		VERTEX.y = max(VERTEX.y, 0.0) * crest * 1.5;
		VERTEX.xz *= 1.0 + 0.5 * VERTEX.y * crest;
	}
	where = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = noise(where.xz * 3.0 + where.y * 2.0 + TIME * 0.25 * (1.0 - hard));
	ALBEDO = mix(hot, cold, hard) * (0.72 + 0.4 * n);
	ROUGHNESS = mix(0.22, 0.75, hard);
	SPECULAR = 0.5;
	EMISSION = hot * vec3(0.55, 0.30, 0.10) * (1.0 - hard) * (0.12 + 0.3 * n);
}
