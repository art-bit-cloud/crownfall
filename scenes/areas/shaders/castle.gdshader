shader_type spatial;
// The castle over the court: its own image is thin for its size, so that worked stone is laid over it from the three sides of the world. Its windows are lit.
render_mode cull_back;

#include "night.gdshaderinc"

uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_map : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float saturation = 0.45;
uniform vec3 tint = vec3(0.80, 0.80, 0.79);
uniform float moss = 0.0;
uniform float metal = 0.0;
uniform vec3 moss_color : source_color = vec3(0.17, 0.20, 0.13);
uniform sampler2D stone_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float stone_scale = 0.16;
uniform float glow = 1.0;
// Things that stand free open up in front of the lens. Walls do not.
uniform bool opens = false;

varying float tone;
varying vec3 world_up;
varying vec3 place;
varying vec3 world_up_full;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	tone = fract(sin(dot(origin.xz, vec2(12.9898, 78.233))) * 43758.5453);
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_up_full = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	world_up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float dots = screen_dots(FRAGCOORD.xy);
	if (opens && !IN_SHADOW_PASS && (length(VERTEX) < mix(1.6, 3.4, dots) || covers_hero(place, CAMERA_POSITION_WORLD, dots, 0.7, 0.8))) {
		discard;
	}
	vec4 image = texture(color_map, UV);
	float grey = dot(image.rgb, vec3(0.30, 0.59, 0.11));
	vec3 albedo = mix(vec3(grey), image.rgb, min(saturation * 1.45, 1.0)) * tint * (0.82 + 0.34 * tone);
	vec3 orm = texture(orm_map, UV).rgb;
	float cover = moss * smoothstep(0.45, 0.85, world_up.y + (grey - 0.3) * 0.5);
	albedo = mix(albedo, moss_color * (0.5 + grey), cover);
	float wet = soaked(place) * mix(0.5, 1.0, clamp(world_up.y, 0.0, 1.0));
	ALBEDO = albedo * mix(1.0, 0.64, wet * (1.0 - metal * orm.b));
	vec3 n = normalize(world_up_full);
	vec3 q = abs(n);
	vec2 uv = q.y > max(q.x, q.z) ? place.xz : (q.x > q.z ? place.zy : place.xy);
	vec4 stone = texture(stone_a, vec2(uv.x, -uv.y) * stone_scale);
	vec3 relief = texture(stone_b, vec2(uv.x, -uv.y) * stone_scale).xyz;
	ALBEDO *= mix(1.0, clamp(dot(stone.rgb, vec3(0.33)) * 3.6, 0.35, 1.9), 0.85);
	float lit = smoothstep(0.10, 0.30, image.r - image.b);
	EMISSION = vec3(1.0, 0.42, 0.12) * lit * glow * (0.8 + 0.2 * sin(TIME * 2.0 + place.x * 3.0));
	NORMAL_MAP = vec3(clamp(texture(normal_map, UV).rg + (relief.xy - 0.5) * 0.8, 0.0, 1.0), 1.0);
	ROUGHNESS = mix(mix(mix(max(orm.g, 0.72), max(orm.g, 0.30), metal), 0.92, cover), 0.42, wet * 0.75);
	METALLIC = orm.b * metal * (1.0 - cover);
	// Some images came without occlusion (all zero): they would be black out of the moon.
	AO = max(orm.r, 0.4);
	SPECULAR = mix(0.28, 0.5, wet);
}
