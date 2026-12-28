shader_type spatial;
// The castle after the last crown fell: the towers are broken by a rough line, and what is left inside shows black.
render_mode cull_disabled, fog_disabled;

#include "night.gdshaderinc"

uniform sampler2D color_map : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap, repeat_enable;
// The blocks of the walls (rock_wall_08 of the game): color and height, then relief, roughness and occlusion.
uniform sampler2D detail_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(0.62, 0.64, 0.70);
// In the space of the mesh: how high the walls still stand, and how much that changes from one tower to the next.
uniform float stands = 26.0;
uniform float uneven = 26.0;
uniform float embers = 1.0;
// Its own haze: thick at the foot, thin at the towers, so that it stands dark against the moon.
uniform vec3 haze = vec3(0.050, 0.057, 0.072);
uniform vec3 rim = vec3(0.10, 0.13, 0.18);

varying vec3 own;
varying vec3 facing;

void vertex() {
	own = VERTEX;
	facing = NORMAL;
}

void fragment() {
	float tower = night_noise(own.xz * 0.085 + 3.7);
	// it breaks along its blocks: steps, not crumbs in the air
	vec2 cell = floor(own.xz / 1.3);
	float jag = night_noise(own.xz * 0.21 + 5.0) * 6.0 + night_hash(cell) * 1.7;
	float cut = stands + (tower - 0.35) * uneven * 1.6 + jag;
	cut = floor(cut / 0.9) * 0.9;
	// breaches in the lower walls
	float hole = night_noise(own.xy * vec2(0.30, 0.22) + own.z * 0.07 + 11.0) * 0.8 + night_noise(own.xy * 1.3) * 0.2;
	if (own.y > cut || (hole > 0.84 && own.y > 5.0 && own.y < cut - 6.0)) {
		discard;
	}
	vec4 image = texture(color_map, UV);
	float grey = dot(image.rgb, vec3(0.30, 0.59, 0.11));
	vec2 wall = abs(facing.x) > abs(facing.z) ? own.zy : own.xy;
	wall = abs(facing.y) > 0.75 ? own.xz : wall;
	vec4 blocks = mix(texture(detail_a, wall * 0.16), texture(detail_a, wall.yx * 0.43 + 0.3), 0.4);
	vec4 relief = mix(texture(detail_b, wall * 0.16), texture(detail_b, wall.yx * 0.43 + 0.3), 0.4);
	float worn = dot(blocks.rgb, vec3(0.30, 0.59, 0.11)) / 0.076;
	// long streaks of soot and rain under the windows
	float streak = night_noise(vec2(wall.x * 0.9, wall.y * 0.07)) * 0.6 + night_noise(wall * 0.12) * 0.4;
	grey *= clamp(worn, 0.3, 2.0) * mix(0.55, 1.25, streak);
	ALBEDO = FRONT_FACING ? vec3(grey) * tint : vec3(0.012);
	vec3 bump = texture(normal_map, UV).rgb;
	bump.xy += (relief.xy - 0.5) * 0.8;
	NORMAL_MAP = clamp(bump, 0.0, 1.0);
	NORMAL_MAP_DEPTH = 1.6;
	ROUGHNESS = mix(1.0, 0.58, smoothstep(0.45, 0.75, streak)) * mix(0.85, 1.0, relief.z);
	AO = relief.w;
	SPECULAR = 0.25;
	// a few places still burn inside
	float fire = smoothstep(0.77, 0.86, hole) * smoothstep(0.60, 0.90, night_noise(own.xy * 5.5 + own.z)) * smoothstep(24.0, 6.0, own.y);
	float low = exp(-own.y * 0.042);
	ALBEDO *= 1.0 - low * 0.8;
	EMISSION = haze * low + rim * 0.42 * grey + vec3(1.0, 0.30, 0.06) * fire * embers * (0.75 + 0.25 * sin(TIME * 3.0 + own.x)) * 0.38;
}
