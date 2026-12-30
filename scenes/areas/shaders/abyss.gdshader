shader_type spatial;
// Sea of fog inside the chasm. It fades where it meets the rock.
render_mode unshaded, cull_back, shadows_disabled, depth_draw_never;

uniform vec3 color : source_color = vec3(0.17, 0.23, 0.31);
uniform float thickness = 3.5;
uniform float speed = 1.0;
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
	vec2 p = place.xz * 0.16 + vec2(TIME * 0.03, -TIME * 0.02) * speed;
	float smoke = noise(p + noise(p * 1.7) * 0.8) * 0.55 + noise(p * 2.6 - TIME * 0.05 * speed) * 0.30 + noise(p * 6.0 + TIME * 0.04) * 0.15;
	float depth = textureLod(depth_texture, SCREEN_UV, 0.0).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float touch = clamp((VERTEX.z - behind.z / behind.w) / thickness, 0.0, 1.0);
	ALBEDO = color * (0.45 + smoke * 1.1);
	// no straight cut where the sheet ends
	vec2 rim = smoothstep(vec2(0.0), vec2(0.32, 0.20), UV) * smoothstep(vec2(1.0), vec2(0.68, 0.80), UV);
	ALPHA = clamp(smoke * 1.55 - 0.15, 0.0, 0.92) * touch * rim.x * rim.y;
}
