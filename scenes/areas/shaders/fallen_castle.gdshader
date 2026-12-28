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
	if (own.y > cut) {
		discard;
	}
	vec4 image = texture(color_map, UV);
	float grey = dot(image.rgb, vec3(0.30, 0.59, 0.11));
	vec2 wall = abs(facing.x) > abs(facing.z) ? own.zy : own.xy;
	wall = abs(facing.y) > 0.75 ? own.xz : wall;
	// rows of pointed windows and the piers between them; most are black, in a few something still burns
	bool upright = abs(facing.y) < 0.45;
	vec2 bay = vec2(4.4, 8.5);
	vec2 number = floor(wall / bay);
	vec2 at = (fract(wall / bay) - vec2(0.5, 0.30)) * bay;
	float head = max(0.0, at.y - 1.6);
	float opening = upright && night_hash(number + 3.0) > 0.35 ? smoothstep(0.12, -0.05, max(abs(at.x) + head * head * 0.22 - 0.72, max(-at.y, at.y - 3.6))) : 0.0;
	float frame = upright ? smoothstep(0.30, 0.0, abs(max(abs(at.x) + head * head * 0.22 - 0.98, max(-at.y - 0.3, at.y - 4.0)))) : 0.0;
	float buttress = upright ? smoothstep(1.55, 1.85, abs(at.x)) : 0.0;
	float ledge = upright ? smoothstep(0.35, 0.10, abs(at.y + 2.1)) : 0.0;
	vec4 blocks = mix(texture(detail_a, wall * 0.16), texture(detail_a, wall.yx * 0.43 + 0.3), 0.4);
	vec4 relief = mix(texture(detail_b, wall * 0.16), texture(detail_b, wall.yx * 0.43 + 0.3), 0.4);
	float worn = dot(blocks.rgb, vec3(0.30, 0.59, 0.11)) / 0.076;
	// long streaks of soot and rain under the windows
	float streak = night_noise(vec2(wall.x * 0.9, wall.y * 0.07)) * 0.6 + night_noise(wall * 0.12) * 0.4;
	grey *= clamp(worn, 0.3, 2.0) * mix(0.55, 1.25, streak);
	ALBEDO = FRONT_FACING ? vec3(grey) * tint : vec3(0.012);
	ALBEDO *= (1.0 - opening * 0.97) * (1.0 + frame * 0.7 + ledge * 0.6 + buttress * 0.35);
	vec3 bump = texture(normal_map, UV).rgb;
	bump.xy += (relief.xy - 0.5) * 0.8;
	NORMAL_MAP = clamp(bump, 0.0, 1.0);
	NORMAL_MAP_DEPTH = 1.6;
	ROUGHNESS = 1.0;
	AO = relief.w;
	SPECULAR = 0.0;
	// a few places still burn inside
	float fire = opening * step(0.86, night_hash(number + 8.0)) * smoothstep(3.4, 0.0, at.y) * 0.5;
	float low = exp(-own.y * 0.042);
	ALBEDO *= 1.0 - low * 0.8;
	EMISSION = haze * low * mix(0.42, 1.0, exp(-own.y * 0.14)) * (0.45 + 0.35 * clamp(worn, 0.0, 2.0) + 0.55 * buttress + 0.5 * frame + 0.4 * ledge) * (1.0 - opening * 0.75) + rim * 0.42 * grey + vec3(1.0, 0.30, 0.06) * fire * embers * (0.75 + 0.25 * sin(TIME * 3.0 + own.x)) * 0.38;
}
