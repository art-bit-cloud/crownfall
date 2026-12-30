shader_type spatial;
// Mud, moss and roots of the whole marsh, from under the feet to the hills. Images: a = colour and height, b = normal, roughness, occlusion.
#include "marsh.gdshaderinc"
uniform sampler2D mud_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaves_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaves_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 wet[4];
varying vec3 place;
varying vec3 up;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, -1.0);
}

void fragment() {
	vec2 p = place.xz;
	const mat2 turn = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82));
	float away = -VERTEX.z;
	float broad = marsh_cloud(p * 0.13);
	float small = marsh_cloud(p * 0.9 + 20.0);
	// two sizes of the same picture hide where it repeats
	float swap = smoothstep(0.35, 0.65, marsh_noise(p * 0.21 + 50.0));
	vec4 mud = mix(texture(mud_a, p * 0.24), texture(mud_a, turn * p * 0.17), swap);
	vec4 mud_n = mix(texture(mud_b, p * 0.24), texture(mud_b, turn * p * 0.17), swap);
	vec4 moss = mix(texture(moss_a, p * 0.33), texture(moss_a, turn * p * 0.22), swap);
	vec4 moss_n = mix(texture(moss_b, p * 0.33), texture(moss_b, turn * p * 0.22), swap);
	vec4 leaves = texture(leaves_a, turn * p * 0.29);
	vec4 leaves_n = texture(leaves_b, turn * p * 0.29);

	float ring = length(p);
	float outside = smoothstep(9.0, 16.0, ring);
	float w_moss = smoothstep(0.42, 0.62, broad + (small - 0.5) * 0.35 + outside * 0.22 + (moss.a - 0.5) * 0.25);
	float w_leaves = smoothstep(0.50, 0.66, marsh_cloud(p * 0.19 + 90.0) + outside * 0.10 + (leaves.a - 0.5) * 0.3) * (1.0 - w_moss * 0.7);
	// painted colours: warm mud against cold moss
	float light = dot(mud.rgb, vec3(0.33));
	vec3 earth = mix(vec3(0.030, 0.022, 0.014), vec3(0.165, 0.125, 0.078), smoothstep(0.02, 0.34, light));
	light = dot(moss.rgb, vec3(0.33));
	vec3 green = mix(vec3(0.014, 0.026, 0.009), vec3(0.100, 0.135, 0.034), smoothstep(0.01, 0.24, light + (small - 0.5) * 0.10));
	light = dot(leaves.rgb, vec3(0.33));
	vec3 dead = mix(vec3(0.028, 0.017, 0.009), vec3(0.195, 0.110, 0.040), smoothstep(0.02, 0.30, light));
	vec3 color = mix(mix(earth, dead, w_leaves), green, w_moss);
	vec4 extra = mix(mix(mud_n, leaves_n, w_leaves), moss_n, w_moss);
	color *= 0.72 + 0.60 * broad;

	// puddles: the low places of the mud drink first
	float low = mix(mud.a, moss.a, w_moss);
	float pool = 0.0;
	float damp = smoothstep(0.42, -0.12, place.y) * step(16.0, ring);
	for (int i = 0; i < 4; i++) {
		float far = distance(p, wet[i].xz) + (small - 0.5) * 2.6 + (low - 0.5) * 0.8;
		pool = max(pool, 1.0 - smoothstep(wet[i].w - 1.5, wet[i].w - 1.15, far));
		damp = max(damp, 1.0 - smoothstep(wet[i].w - 1.2, wet[i].w + 0.6, far));
	}
	color *= mix(1.0, 0.42, damp);
	color = mix(color, vec3(0.010, 0.014, 0.009), pool * 0.9);

	// far away it is only a colour
	float flat_part = smoothstep(35.0, 120.0, away);
	color = mix(color, mix(vec3(0.030, 0.040, 0.014), vec3(0.060, 0.068, 0.024), broad), flat_part);
	vec2 slope = extra.xy * 2.0 - 1.0;
	vec2 ripple = (vec2(marsh_noise(p * 3.0 + TIME * 0.30), marsh_noise(p * 3.0 + 17.0 - TIME * 0.26)) - 0.5) * 0.05;
	slope = mix(slope * (1.0 - flat_part), ripple, pool);
	NORMAL_MAP = vec3(slope * 0.5 + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 1.2;
	ALBEDO = color;
	ROUGHNESS = mix(mix(max(extra.z, 0.78), 0.62, damp * 0.8), 0.07, pool);
	SPECULAR = mix(mix(0.20, 0.22, damp), 0.5, pool);
	AO = mix(extra.w, 1.0, pool);
	AO_LIGHT_AFFECT = 0.4;
}
