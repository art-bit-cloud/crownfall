shader_type spatial;
// The castle after the last crown fell: the towers are broken by a rough line, and what is left inside shows black.
render_mode cull_disabled, fog_disabled;

#include "night.gdshaderinc"

uniform sampler2D color_map : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(0.62, 0.64, 0.70);
// In the space of the mesh: how high the walls still stand, and how much that changes from one tower to the next.
uniform float stands = 26.0;
uniform float uneven = 26.0;
uniform float embers = 1.0;
// Its own haze: thick at the foot, thin at the towers, so that it stands dark against the moon.
uniform vec3 haze = vec3(0.040, 0.048, 0.066);
uniform vec3 rim = vec3(0.10, 0.13, 0.18);

varying vec3 own;

void vertex() {
	own = VERTEX;
}

void fragment() {
	float tower = night_noise(own.xz * 0.085 + 3.7);
	float jag = night_noise(vec2(own.x + own.z, own.x - own.z) * 0.42) * 5.0 + night_noise(vec2(own.x + own.z, own.x - own.z) * 1.7) * 1.6;
	float cut = stands + (tower - 0.35) * uneven * 1.6 + jag;
	// breaches in the lower walls
	float hole = night_noise(own.xy * vec2(0.30, 0.22) + own.z * 0.07 + 11.0) * 0.8 + night_noise(own.xy * 1.3) * 0.2;
	if (own.y > cut || (hole > 0.81 && own.y > 5.0)) {
		discard;
	}
	vec4 image = texture(color_map, UV);
	float grey = dot(image.rgb, vec3(0.30, 0.59, 0.11));
	ALBEDO = FRONT_FACING ? vec3(grey) * tint : vec3(0.012);
	NORMAL_MAP = texture(normal_map, UV).rgb;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	// a few places still burn inside
	float fire = smoothstep(0.62, 0.84, hole) * smoothstep(0.35, 0.85, night_noise(own.xy * 2.6 + own.z)) * smoothstep(24.0, 6.0, own.y);
	float low = exp(-own.y * 0.055);
	ALBEDO *= 1.0 - low * 0.8;
	EMISSION = haze * low + rim * 0.42 * grey + vec3(1.0, 0.30, 0.06) * fire * embers * (0.75 + 0.25 * sin(TIME * 3.0 + own.x)) * 0.55;
}
