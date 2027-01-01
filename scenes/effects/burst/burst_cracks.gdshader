shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_front, shadows_disabled, blend_mix;
// Light that runs inside the floor from the middle to the rim, and cools from gold to charcoal. A box that paints whatever
// ground is inside it, flat or not.

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 heart;
uniform float radius = 6.0;
uniform float age = 0.0;
uniform float wait = 0.5;
uniform float own = 0.0;
uniform float fades = 1.0;
uniform vec3 gold : source_color = vec3(1.0, 0.66, 0.22);
uniform vec3 blue : source_color = vec3(0.50, 0.70, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + own * 13.0) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// How near to a crack: some run from the middle outward, and branches leave them on the way.
float branches(vec2 p, float r, float amount, float shift, float wide) {
	float angle = atan(p.y, p.x) / TAU + shift;
	angle += ((noise(p * 1.1 + shift * 40.0) - 0.5) * 0.9 + (noise(p * 3.6 + shift * 70.0) - 0.5) * 0.32) / (r * TAU + 0.9);
	float turn = fract(angle) * amount;
	float which = floor(turn);
	float side = abs(fract(turn) - 0.5 + (hash(vec2(which, shift)) - 0.5) * 0.5) / amount * TAU * r;
	float long_to = mix(0.45, 1.0, hash(vec2(which, shift + 3.0))) * radius;
	float w = wide * (1.0 - smoothstep(0.0, long_to, r));
	return (1.0 - smoothstep(w * 0.35, w + 0.012, side)) * step(r, long_to);
}

void fragment() {
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_texture, SCREEN_UV).r, 1.0);
	vec3 place = (INV_VIEW_MATRIX * vec4(view.xyz / view.w, 1.0)).xyz;
	vec2 p = place.xz - heart.xz;
	float r = length(p);
	float high = abs(place.y - heart.y);
	if (r > radius || high > 0.45) {
		discard;
	}
	float t = age - wait;
	// Before the blow a little light already looks for a way out, under his feet.
	float before = smoothstep(0.35, 1.0, clamp(age / wait, 0.0, 1.0));
	float front = t < 0.0 ? before * radius * 0.30 : mix(0.30, 1.0, 1.0 - exp(-t * 11.0)) * radius;
	float lit = smoothstep(front + 0.05, front - 0.5, r);
	float line = max(branches(p, r, 9.0, 0.13, 0.17), branches(p, r, 17.0, 0.57, 0.075) * smoothstep(0.5, 1.2, r));
	float halo = max(branches(p, r, 9.0, 0.13, 0.62), 0.0);
	// The rim cools first.
	float cool = t < 0.0 ? 0.85 * before : exp(-max(t - 0.12, 0.0) * (1.1 + 1.5 * r / radius));
	float beat = 0.85 + 0.15 * sin(TIME * 9.0 + noise(p * 2.0) * 9.0);
	vec3 fire = mix(gold * vec3(0.75, 0.32, 0.10), gold, smoothstep(0.05, 0.5, cool)) * cool * 2.7 * beat;
	fire = mix(fire, vec3(1.0, 0.90, 0.70) * 3.2, smoothstep(0.80, 1.0, cool) * line * 0.7);
	// The running edge is blue.
	float edge = t < 0.0 ? 0.0 : smoothstep(0.55, 0.0, abs(r - front)) * exp(-t * 7.0);
	float burnt = line * 0.85;
	float glow = halo * (1.0 - line) * 0.22 * cool * smoothstep(0.2, 1.6, r);
	vec3 body = mix(vec3(0.012, 0.010, 0.009), fire, clamp(cool * 1.3, 0.0, 1.0));
	float solid = clamp((burnt + glow) * lit, 0.0, 1.0);
	float ring = edge * edge * 0.16 * (0.6 + 0.8 * noise(p * 3.0)) * (1.0 - solid);
	ALBEDO = (body * solid + blue * 2.2 * ring) / max(solid + ring, 0.001);
	ALPHA = clamp(solid + ring, 0.0, 1.0) * fades * smoothstep(0.45, 0.25, high);
}
