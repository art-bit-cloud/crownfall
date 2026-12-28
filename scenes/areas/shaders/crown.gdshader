shader_type spatial;
// The great crown: black metal with worn gold, still hot where it touches the crater.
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
uniform float hot_height = 2.6;
// Things that stand free open up in front of the lens. Walls do not.
uniform bool opens = false;

varying float tone;
varying vec3 world_up;
varying vec3 place;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	tone = fract(sin(dot(origin.xz, vec2(12.9898, 78.233))) * 43758.5453);
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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
	// soot from the fire climbs the metal, and the lowest part is still red in its cracks
	float soot = smoothstep(9.0, 0.5, place.y + night_noise(place.xz * 0.6 + place.y * 0.3) * 4.0) * step(0.1, hot_height);
	ALBEDO *= mix(1.0, 0.45, soot);
	float vein = 1.0 - smoothstep(0.0, 0.10, abs(night_noise(vec2(place.x + place.z, place.y * 1.4) * 3.2) - 0.5));
	float hot = smoothstep(hot_height, 0.0, place.y + night_noise(place.xz * 1.1) * 1.4) * step(0.1, hot_height);
	EMISSION = vec3(1.0, 0.20, 0.03) * hot * (0.05 + vein * vein * 0.7) * (0.75 + 0.25 * sin(TIME * 1.1 + place.x));
	NORMAL_MAP = texture(normal_map, UV).rgb;
	ROUGHNESS = mix(mix(mix(max(orm.g, 0.72), max(orm.g, 0.46), metal), 0.92, cover), 0.42, wet * 0.75);
	METALLIC = orm.b * metal * (1.0 - cover);
	// Some images came without occlusion (all zero): they would be black out of the moon.
	AO = max(orm.r, 0.4);
	SPECULAR = mix(0.28, 0.5, wet);
}
