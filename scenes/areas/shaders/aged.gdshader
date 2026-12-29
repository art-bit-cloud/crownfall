shader_type spatial;
// Everything that stands on the battlefield. The own image of the thing gives its shape and its colors; a real material (stone, wood or
// iron, with height, relief, roughness and occlusion) is laid over it at real scale, so that no surface is smooth from near.
// Then the place leaves its marks: mud at the foot, moss on top, soot by the forge, rust on iron, old blood, damp.
render_mode cull_disabled;

#include "night.gdshaderinc"

uniform sampler2D color_map : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// occlusion, roughness, metal
uniform sampler2D orm_map : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
// a = color and height, b = normal (xy), roughness and occlusion
uniform sampler2D detail_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_b : filter_linear_mipmap_anisotropic, repeat_enable;
// What the image has on the whole, so that it brings its drawing but not its brightness.
uniform vec4 detail_mean = vec4(0.10, 0.08, 0.06, 0.6);
uniform float detail_size = 0.55;
uniform float detail_color = 0.8;
uniform float detail_relief = 1.0;
uniform float saturation = 0.45;
uniform vec3 tint = vec3(0.80, 0.80, 0.79);
uniform float metal = 0.0;
uniform float rust = 0.0;
uniform float moss = 0.0;
uniform float mud = 0.6;
// furrows of old bark, along the trunk
uniform float furrows = 0.0;
uniform float blood = 0.0;
uniform vec3 moss_color : source_color = vec3(0.17, 0.20, 0.13);
// Where the furnace is; its smoke blackened what stands around. The field is 1000 m from the kingdom when it is in the game.
uniform vec3 fire_place = vec3(-1.9, 1.5, -26.5);
uniform float fire_reach = 0.0;

varying vec3 place;
varying vec3 side;
varying float foot;
varying float tone;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = normalize(mat3(MODEL_MATRIX) * NORMAL);
	foot = place.y - MODEL_MATRIX[3].y;
	tone = night_hash(floor(MODEL_MATRIX[3].xz * 7.0));
}

vec4 around(sampler2D image, vec3 p, vec3 share) {
	return texture(image, p.zy) * share.x + texture(image, p.xz) * share.y + texture(image, p.xy) * share.z;
}

void fragment() {
	vec3 facing = normalize(side);
	if (!FRONT_FACING) {
		facing = -facing;
	}
	vec3 share = pow(abs(facing), vec3(5.0));
	share /= share.x + share.y + share.z;
	// Two sizes that never meet at the same place, so that the material does not repeat to the eye.
	vec3 p = place * detail_size + tone * 7.0;
	vec3 q = place.zyx * detail_size * 2.7 + 0.37;
	vec4 near_a = around(detail_a, p, share);
	vec4 fine_a = around(detail_a, q, share.zyx);
	float large = night_noise(place.xz * 0.55 + place.y * 0.8 + tone * 30.0);
	float mixed = mix(0.35, 0.65, large);
	float height = clamp(mix(near_a.a, fine_a.a, mixed) - detail_mean.a + 0.5, 0.0, 1.0);

	vec4 image = texture(color_map, UV);
	float grey = dot(image.rgb, vec3(0.30, 0.59, 0.11));
	vec3 orm = texture(orm_map, UV).rgb;
	vec3 albedo = mix(vec3(grey), image.rgb, min(saturation * 1.45, 1.0)) * tint * (0.82 + 0.34 * tone);
	vec3 laid = mix(near_a.rgb, fine_a.rgb, mixed) / detail_mean.rgb;
	float light = dot(laid, vec3(0.30, 0.59, 0.11));
	// Over the mean the thing is worn and pale, under it there is dust in the hollows.
	albedo *= mix(vec3(1.0), clamp(mix(vec3(light), laid, 0.35), 0.25, 2.2), detail_color);
	albedo *= mix(0.80, 1.25, large);
	float bark = 0.5;
	if (furrows > 0.0) {
		float twist = night_noise(place.xy * 0.9) * 0.5;
		bark = night_noise(vec2((place.x + twist) * 13.0 + tone * 9.0, (place.z + twist) * 13.0 + place.y * 1.5)) * 0.65
				+ night_noise(vec2((place.x + twist) * 31.0, (place.z - twist) * 31.0 + place.y * 4.0)) * 0.35;
		albedo *= mix(1.0, mix(0.22, 1.45, smoothstep(0.30, 0.66, bark)), furrows);
	}
	light *= 0.2;

	// relief of the laid material, in the space of the world and then of the lens
	vec3 n = normalize(NORMAL);
	vec4 bx = texture(detail_b, p.zy), by = texture(detail_b, p.xz), bz = texture(detail_b, p.xy);
	vec4 cx = texture(detail_b, q.zy), cy = texture(detail_b, q.xz), cz = texture(detail_b, q.xy);
	vec4 near_b = bx * share.x + by * share.y + bz * share.z;
	vec4 fine_b = cx * share.z + cy * share.y + cz * share.x;
	vec2 sx = bx.xy * 2.0 - 1.0, sy = by.xy * 2.0 - 1.0, sz = bz.xy * 2.0 - 1.0;
	vec2 tx = cx.xy * 2.0 - 1.0, ty = cy.xy * 2.0 - 1.0, tz = cz.xy * 2.0 - 1.0;
	vec3 push = vec3(0.0, sx.y, sx.x) * share.x + vec3(sy.x, 0.0, -sy.y) * share.y + vec3(sz.x, sz.y, 0.0) * share.z;
	// q turns x and z of the world
	push += (vec3(tz.y * 0.0, tz.y, tz.x) * share.x + vec3(-ty.y, 0.0, ty.x) * share.y + vec3(tx.x, tx.y, 0.0) * share.z) * 0.7;
	vec3 own = texture(normal_map, UV).rgb * 2.0 - 1.0;
	own.z = sqrt(max(1.0 - dot(own.xy, own.xy), 0.0));
	vec3 formed = normalize(TANGENT * own.x + BINORMAL * own.y + n * max(own.z, 0.2));

	float rough = clamp(mix(orm.g, mix(near_b.z, fine_b.z, mixed), metal > 0.5 ? 0.0 : 0.45) + (light - 0.2) * 0.8 - (height - 0.5) * 0.45, 0.24, 1.0);
	float shine = orm.b * metal;
	float hollow = mix(near_b.w, fine_b.w, mixed);
	float relief = detail_relief;

	// rust eats from the hollows and in stains; what was rubbed stays bare and brighter
	float eaten = rust * smoothstep(0.42, 0.62, night_noise(place.xy * 9.0 + place.z * 7.0) * 0.35 + (1.0 - height) * 0.45 + large * 0.35);
	eaten *= step(0.01, metal);
	vec3 scale_color = mix(vec3(0.045, 0.026, 0.017), vec3(0.135, 0.070, 0.036), fine_a.a);
	albedo = mix(albedo, scale_color, eaten);
	rough = mix(rough, 0.94, eaten);
	shine *= 1.0 - eaten * 0.9;

	// moss likes what looks up and what stays damp
	float cover = moss * smoothstep(0.35, 0.80, facing.y + (height - 0.5) * 0.8 + (large - 0.5) * 0.7);
	albedo = mix(albedo, moss_color * (0.35 + light * 2.2), cover);
	rough = mix(rough, 0.97, cover);
	shine *= 1.0 - cover;

	// splashed mud
	float splash = mud * smoothstep(0.62, 0.05, foot + (night_noise(place.xz * 3.0 + place.y * 2.0) - 0.5) * 0.7 + (height - 0.5) * 0.35);
	albedo = mix(albedo, vec3(0.050, 0.040, 0.030) * (0.6 + height), splash * 0.85);
	rough = mix(rough, 0.88, splash);
	shine *= 1.0 - splash;

	// soot, where the smoke went: more on high, less where hands and rain rub
	vec3 from_fire = vec3(place.x, place.y, mod(place.z + 500.0, 1000.0) - 500.0) - fire_place;
	float soot = fire_reach <= 0.0 ? 0.0 : smoothstep(fire_reach, fire_reach * 0.25, length(from_fire * vec3(1.0, 0.45, 1.0)) + (large - 0.5) * 1.4 - (height - 0.5) * 0.8);
	albedo *= mix(1.0, 0.24, soot);
	rough = mix(rough, 0.80, soot * 0.7);

	// blood that dried long ago
	float stain = blood * smoothstep(0.60, 0.70, night_noise(place.xy * 2.3 + place.z * 1.9 + 40.0) + (0.5 - height) * 0.22);
	albedo = mix(albedo, vec3(0.055, 0.006, 0.004), stain * 0.9);
	rough = mix(rough, 0.42, stain);
	shine *= 1.0 - stain;

	float wet = soaked(place) * mix(0.35, 1.0, clamp(facing.y, 0.0, 1.0)) * (1.0 - cover);
	ALBEDO = clamp(albedo * mix(1.0, 0.62, wet * (1.0 - shine)), 0.0, 0.9);
	NORMAL = normalize(formed + mat3(VIEW_MATRIX) * push * relief * mix(1.0, 0.55, wet));
	if (furrows > 0.0) {
		// the slope of the furrows, from how they change on the picture
		vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
		vec3 rx = cross(dy, NORMAL), ry = cross(NORMAL, dx);
		float face = dot(dx, rx);
		vec3 climb = sign(face) * (dFdx(bark) * rx + dFdy(bark) * ry) * 0.05;
		NORMAL = normalize(max(abs(face), 1e-9) * NORMAL - climb);
	}
	ROUGHNESS = mix(rough, rough * 0.5, wet * (0.4 + 0.6 * smoothstep(0.6, 0.3, height)));
	METALLIC = shine;
	AO = max(orm.r, 0.35) * mix(1.0, hollow, 0.9);
	AO_LIGHT_AFFECT = 0.45;
	SPECULAR = mix(0.32, 0.5, wet);
}
