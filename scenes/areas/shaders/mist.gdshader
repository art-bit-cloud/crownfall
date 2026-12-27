shader_type spatial;
// Curtain of cold mist that closes the way during a fight. Soft where it touches things.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec3 color : source_color = vec3(0.20, 0.25, 0.31);
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;

varying vec3 place;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = vec2(place.x + place.z, place.y);
	float smoke = noise(p * vec2(0.8, 0.5) + vec2(TIME * 0.12, -TIME * 0.22)) * 0.55
			+ noise(p * vec2(1.9, 1.1) + vec2(-TIME * 0.18, -TIME * 0.35)) * 0.30 + noise(p * 4.2 - vec2(0.0, TIME * 0.6)) * 0.15;
	float body = smoothstep(0.0, 0.16, UV.x) * smoothstep(1.0, 0.84, UV.x) * smoothstep(0.05, 0.95, UV.y + (smoke - 0.5) * 0.35);
	float depth = textureLod(depth_texture, SCREEN_UV, 0.0).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float touch = clamp((VERTEX.z - behind.z / behind.w) / 0.8, 0.0, 1.0);
	float near = smoothstep(0.6, 2.4, -VERTEX.z);
	ALBEDO = color * (0.20 + smoke * 1.15);
	ALPHA = clamp((smoke * 1.5 - 0.25) * body, 0.0, 0.85) * touch * near * strength * smoothstep(0.0, 0.35, UV.y);
}
