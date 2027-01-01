shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
global uniform float field_wet;
// The one wind of the world: how strong it is now, and how far it went.
global uniform float field_wind;
global uniform float field_run;
// Cloth in the wind. UV.x goes away from the pole (or down from the bar, when it hangs), UV.y across it.
// taken 1: the black rag of who holds the fort. 0: the red cloth with a golden edge and a crown.

uniform float taken : hint_range(0.0, 1.0) = 1.0;
uniform bool hangs = false;
uniform float seed = 0.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;

void vertex() {
	float free = UV.x;
	float blow = 1.0 + field_wind;
	float t = TIME * (hangs ? 1.6 : 4.2) + field_run * (hangs ? 0.25 : 0.7) + seed;
	float wave = sin(free * 7.0 - t) * 0.55 + sin(free * 12.0 - t * 1.4 + UV.y * 2.0) * 0.25;
	VERTEX.z += wave * free * (hangs ? 0.10 * blow : 0.34 * mix(0.75, 1.15, clamp(blow * 0.5, 0.0, 1.0)));
	if (hangs) {
		VERTEX.z += free * free * max(field_wind, 0.0) * 0.35;
	}
	if (!hangs) {
		VERTEX.y -= free * free * (0.24 + 0.08 * sin(t * 0.6)) * mix(3.4, 0.4, smoothstep(0.5, 1.9, blow));
	}
	NORMAL = normalize(vec3(-cos(free * 7.0 - t) * free * (hangs ? 0.0 : 0.6), hangs ? cos(free * 7.0 - t) * free * 0.4 : 0.0, 1.0));
}

float crown(vec2 p) {
	// a band and three points
	float band = step(abs(p.x), 0.34) * step(abs(p.y + 0.20), 0.075);
	float teeth = 0.0;
	for (int i = -1; i <= 1; i++) {
		vec2 q = p - vec2(float(i) * 0.235, -0.10);
		float high = i == 0 ? 0.42 : 0.33;
		teeth = max(teeth, step(0.0, q.y) * step(abs(q.x), 0.125 * (1.0 - q.y / high)) * step(q.y, high));
	}
	return max(band, teeth);
}

void fragment() {
	vec2 cloth = hangs ? vec2(UV.y, 1.0 - UV.x) : vec2(UV.x, 1.0 - UV.y);
	float weave = texture(noise, cloth * vec2(3.0, 5.0) + seed).r;
	// torn at the free end, much more when it is the rag
	float torn = texture(noise, vec2(UV.y * 1.7 + seed, 0.3)).r;
	float end = 1.0 - mix(0.05, 0.42, taken) * smoothstep(0.35, 0.75, torn);
	float hole = taken * step(0.72, texture(noise, cloth * 1.3 + seed * 2.0).r);
	if (UV.x > end || hole > 0.5) {
		discard;
	}
	vec2 p = hangs ? (cloth - vec2(0.5, 0.58)) * vec2(1.0, 2.6) : (cloth - vec2(0.46, 0.5)) * vec2(1.55, 1.0);
	float sign_of = crown(p * 1.15);
	float edge = max(step(0.93, abs(cloth.y * 2.0 - 1.0)), step(hangs ? 0.86 : 0.95, abs(cloth.x * 2.0 - 1.0)));
	vec3 red = vec3(0.34, 0.012, 0.016) * (0.7 + 0.5 * weave);
	vec3 gold = vec3(0.72, 0.42, 0.10) * (0.75 + 0.5 * weave);
	vec3 ours = mix(red, gold, max(edge, sign_of));
	// three claw marks, of old bone
	float claws = 0.0;
	for (int i = -1; i <= 1; i++) {
		float x = p.x - float(i) * 0.22 + p.y * 0.35;
		claws = max(claws, step(abs(x), 0.035 * (1.0 - abs(p.y) * 1.9)) * step(abs(p.y), 0.42));
	}
	vec3 theirs = mix(vec3(0.020, 0.018, 0.020) * (0.6 + weave), vec3(0.42, 0.37, 0.28), claws * 0.8);
	ALBEDO = mix(ours, theirs, step(0.5, taken)) * mix(1.0, 0.62, field_wet);
	METALLIC = (1.0 - taken) * max(edge, sign_of) * 0.5;
	ROUGHNESS = mix(0.85, 0.45, METALLIC);
	BACKLIGHT = ALBEDO * 0.35;
}
