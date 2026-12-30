shader_type spatial;
// Things of the map with their own images. Brings all sources to one palette, with moss on top and small differences of tone.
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
uniform float glow = 0.0;
// Things that stand free open up in front of the lens. Walls do not.
uniform bool opens = true;
// Old masonry: 1 brings the relief of real rock from near, black gaps, worn edges and the water that ran down the wall.
uniform float masonry = 0.0;
uniform sampler2D rock_map : filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec3 turned = vec3(0.0);
	float gap = 0.0;
	float run = 0.0;
	if (masonry > 0.0) {
		float around = dot(textureLod(color_map, UV, 5.0).rgb, vec3(0.30, 0.59, 0.11));
		float relief = clamp(grey / max(around, 0.01), 0.0, 3.0);
		gap = masonry * (1.0 - smoothstep(0.35, 0.95, relief));
		vec3 q = abs(world_up);
		bool lies = q.y > max(q.x, q.z);
		vec2 flat_ = lies ? place.xz : (q.x > q.z ? place.zy : place.xy);
		vec4 rock = texture(rock_map, flat_ * 0.62);
		vec2 slope = (rock.xy * 2.0 - 1.0) * masonry * 1.5;
		turned = lies ? vec3(slope.x, 0.0, slope.y) : (q.x > q.z ? vec3(0.0, slope.y, slope.x) : vec3(slope.x, slope.y, 0.0));
		// blocks of different quarries, and the soot and salt that water leaves in long lines
		float block = night_noise(flat_ * 0.9) * 0.6 + night_noise(flat_ * 3.1) * 0.4;
		albedo *= mix(1.0, mix(0.62, 1.22, block) * mix(0.72, 1.0, rock.w), masonry);
		albedo *= mix(1.0, 0.24, gap) * (1.0 + masonry * 0.45 * smoothstep(1.25, 1.9, relief));
		run = lies ? 0.0 : masonry * smoothstep(0.54, 0.74, night_noise(vec2(flat_.x * 2.6, flat_.y * 0.16)) * 0.75 + night_noise(vec2(flat_.x * 9.0, flat_.y * 0.3)) * 0.25);
		albedo *= mix(1.0, 0.50, run);
	}
	float cover = moss * smoothstep(0.45, 0.85, world_up.y + (grey - 0.3) * 0.5);
	albedo = mix(albedo, moss_color * (0.5 + grey), cover);
	float wet = max(soaked(place) * mix(0.5, 1.0, clamp(world_up.y, 0.0, 1.0)), run * 0.8 * clamp(damp, 0.0, 1.0));
	ALBEDO = albedo * mix(1.0, 0.64, wet * (1.0 - metal * orm.b));
	// the glass of a lantern: its warm and bright part
	EMISSION = vec3(1.0, 0.62, 0.28) * glow * 2.2 * smoothstep(0.35, 0.7, grey);
	if (masonry > 0.0) {
		vec2 carved = (texture(normal_map, UV).xy * 2.0 - 1.0) * 1.3;
		vec3 bent = normalize(TANGENT * carved.x + BINORMAL * carved.y + NORMAL * sqrt(max(1.0 - dot(carved, carved), 0.04)));
		NORMAL = normalize(bent + (VIEW_MATRIX * vec4(turned, 0.0)).xyz);
	} else {
		NORMAL_MAP = texture(normal_map, UV).rgb;
	}
	ROUGHNESS = mix(mix(mix(max(orm.g, 0.72), max(orm.g, 0.30), metal), 0.92, cover), 0.42, wet * 0.75);
	METALLIC = orm.b * metal * (1.0 - cover);
	// Some images came without occlusion (all zero): they would be black out of the moon.
	AO = max(orm.r, 0.4) * (1.0 - gap * 0.7);
	SPECULAR = mix(0.28, 0.5, wet);
}
