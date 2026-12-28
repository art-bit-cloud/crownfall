shader_type spatial;
// Ground of the battlefield: the one of the kingdom (ground.gdshader) with a second, small size of earth for the pictures from near.
// Ground of the kingdom. Five materials mixed by their heights: the stones come out of the mud instead of fading into it.
// Images: a = color and height, b = normal (xy), roughness and occlusion.

#include "night.gdshaderinc"

uniform sampler2D masks : filter_linear_mipmap, repeat_disable;
uniform sampler2D leaves_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaves_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slab_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slab_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 area = vec4(-80.0, -94.0, 160.0, 160.0);
uniform bool is_far = false;
uniform float saturation = 0.85;
uniform vec3 tint = vec3(0.93, 0.95, 0.97);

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
	vec4 mask = is_far ? vec4(0.0, 0.0, 0.0, 0.6) : texture(masks, (p - area.xy) / area.zw);
	float large = night_noise(p * 0.11) * 0.6 + night_noise(p * 0.37) * 0.4;
	vec4 a[5];
	vec4 b[5];
	a[0] = texture(leaves_a, p * 0.27); b[0] = texture(leaves_b, p * 0.27);
	a[1] = texture(mud_a, p * 0.31); b[1] = texture(mud_b, p * 0.31);
	// steep banks: earth projected from the sides
	float steep = smoothstep(0.80, 0.55, up.y);
	vec2 wall = abs(up.x) > abs(up.z) ? place.zy : place.xy;
	vec2 dirt_uv = mix(p, wall, step(0.5, steep)) * 0.36;
	a[2] = texture(dirt_a, dirt_uv); b[2] = texture(dirt_b, dirt_uv);
	a[3] = texture(path_a, p * 0.30); b[3] = texture(path_b, p * 0.30);
	a[4] = texture(slab_a, p * 0.40); b[4] = texture(slab_b, p * 0.40);
	// brings all of them to a similar brightness
	a[0].rgb = mix(a[0].rgb, vec3(0.13, 0.11, 0.08), 0.35) * 0.9;
	a[1].rgb *= 1.35;
	// old stone, not chalk: darker, with earth and a little moss in it
	float aged = night_noise(p * 0.45 + 9.0) * 0.6 + night_noise(p * 2.1) * 0.4;
	vec3 age = mix(vec3(0.62, 0.60, 0.54), vec3(0.54, 0.555, 0.49), smoothstep(0.35, 0.70, aged));
	a[3].rgb *= age;
	a[4].rgb *= age * 1.06;
	float w[5];
	float bare = max(1.0 - mask.r - mask.g, 0.0);
	w[0] = mask.a * bare * (1.0 - steep);
	w[1] = (1.0 - mask.a) * smoothstep(0.35, 0.6, large) * bare * (1.0 - steep);
	w[2] = (1.0 - mask.a) * smoothstep(0.65, 0.4, large) * bare + steep;
	w[3] = mask.r;
	w[4] = mask.g;
	float top = 0.0;
	for (int i = 0; i < 5; i++) {
		w[i] = w[i] > 0.01 ? w[i] + a[i].a * 0.55 * smoothstep(0.0, 0.25, w[i]) : 0.0;
		top = max(top, w[i]);
	}
	vec4 color = vec4(0.0);
	vec4 extra = vec4(0.0);
	float total = 0.0;
	for (int i = 0; i < 5; i++) {
		float share = max(w[i] - top + 0.16, 0.0);
		color += a[i] * share;
		extra += b[i] * share;
		total += share;
	}
	color /= total;
	extra /= total;
	// the same earth again, five times smaller and turned, where the lens is near
	float near = is_far ? 0.0 : smoothstep(7.0, 1.2, length(VERTEX));
	vec2 q = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * p;
	vec4 fine_a = mix(texture(dirt_a, q * 1.55), texture(mud_a, q * 1.15 + 0.4), smoothstep(0.35, 0.65, night_noise(p * 2.3)));
	vec4 fine_b = mix(texture(dirt_b, q * 1.55), texture(mud_b, q * 1.15 + 0.4), smoothstep(0.35, 0.65, night_noise(p * 2.3)));
	vec4 grit_b = texture(dirt_b, q.yx * 4.7);
	near *= clamp(1.0 - mask.g, 0.0, 1.0);
	color.rgb = mix(color.rgb, color.rgb * clamp(fine_a.rgb / vec3(0.052, 0.043, 0.034), 0.35, 2.1), near * 0.75);
	color.a = mix(color.a, color.a * 0.5 + fine_a.a * 0.5, near);
	extra.xy += ((fine_b.xy - 0.5) * 1.1 + (grit_b.xy - 0.5) * 0.6) * near;
	extra.zw = mix(extra.zw, extra.zw * 0.4 + fine_b.zw * 0.6, near);
	float grey = dot(color.rgb, vec3(0.30, 0.59, 0.11));
	vec3 albedo = mix(vec3(grey), color.rgb, saturation) * tint;
	albedo *= 0.70 + 0.55 * large;
	// water stays in the low places
	float level = mask.b * 0.72 - color.a * 0.75 - 0.14 * night_noise(p * 1.3) - 0.07;
	float wet = smoothstep(-0.55, 0.0, level) * step(0.01, mask.b);
	float pool = smoothstep(0.0, 0.20, level);
	// Rain that did not dry: it stays in stains, and between the stones more than on top of them.
	float stain = is_far ? 0.0 : soaked(place) * smoothstep(0.85, 0.35, color.a) * (1.0 - steep);
	wet = max(wet, stain);
	albedo *= mix(1.0, 0.52, wet);
	// the bottom shows at the rim and is lost in the middle
	albedo = mix(albedo, albedo * 0.22 + vec3(0.003), smoothstep(0.0, 0.05, level));
	albedo = mix(albedo, vec3(0.006, 0.007, 0.008), smoothstep(0.03, 0.16, level) * 0.8);
	// the hills behind the field are wet too, but must not shine like snow
	float far_off = smoothstep(16.0, 34.0, abs(place.x)) ;
	albedo *= mix(1.0, 0.42, far_off);
	vec2 slope = extra.xy * 2.0 - 1.0;
	vec2 ripple = (vec2(night_noise(p * 5.0 + TIME * 0.35), night_noise(p * 5.0 + 17.0 - TIME * 0.3)) - 0.5) * 0.05;
	slope = mix(slope, ripple, pool);
	NORMAL_MAP = vec3(slope * 0.5 + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 1.1;
	ALBEDO = albedo;
	ROUGHNESS = mix(mix(max(extra.z, 0.72), 0.55, wet * 0.8), 0.14, pool);
	SPECULAR = mix(mix(0.20, 0.14, wet), 0.10, pool);
	// still water shows the lighter sky at a low angle
	float graze = pow(1.0 - clamp(dot(normalize(VIEW), normalize((VIEW_MATRIX * vec4(ripple.x, 1.0, ripple.y, 0.0)).xyz)), 0.0, 1.0), 3.0);
	// the broken clouds, upside down
	vec3 seen = reflect(-normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz), normalize(vec3(ripple.x, 1.0, ripple.y)));
	vec2 cloud = seen.xz / max(seen.y, 0.08);
	float sky = smoothstep(0.42, 0.80, night_noise(cloud * 1.6 + 3.0) * 0.65 + night_noise(cloud * 5.0) * 0.35);
	EMISSION = vec3(0.060, 0.070, 0.086) * pool * (0.12 + graze) * (0.08 + sky);
	ROUGHNESS = mix(ROUGHNESS, 0.95, far_off);
	SPECULAR = mix(SPECULAR, 0.08, far_off);
	AO = extra.w;
	AO_LIGHT_AFFECT = 0.4;
}
