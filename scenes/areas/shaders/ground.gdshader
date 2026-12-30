shader_type spatial;
// Ground of the kingdom. Five materials mixed by their heights: the stones come out of the mud instead of fading into it.
// Images: a = color and height, b = normal (xy), roughness and occlusion.

#include "night.gdshaderinc"
#include "scars.gdshaderinc"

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
// Puddles between the stones, where the damp is stronger. 0 leaves only the ones of the image.
uniform float puddles = 0.0;
uniform float saturation = 0.85;
uniform vec3 tint = vec3(0.93, 0.95, 0.97);

varying vec3 place;
varying vec3 up;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL;
	if (scar_count > 0 && scar_at(place).x < 1.3) {
		float here = scar_height(place);
		vec2 way = vec2(scar_height(place + vec3(0.25, 0.0, 0.0)), scar_height(place + vec3(0.0, 0.0, 0.25))) - here;
		VERTEX.y += here;
		NORMAL = normalize(NORMAL + vec3(-way.x, 0.0, -way.y) * 4.0);
	}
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
	// The stones have height: from the side, the near one covers the joint behind it. Only close, where it is seen.
	vec2 on_path = p;
	vec2 on_slab = p;
	vec3 eye = CAMERA_POSITION_WORLD - place;
	float near = 1.0 - smoothstep(9.0, 20.0, length(eye));
	if (near > 0.0 && mask.r + mask.g > 0.05) {
		vec2 lean = eye.xz / max(eye.y, 0.35 * length(eye)) * 0.11 * near;
		for (int i = 0; i < 3; i++) {
			on_path = p - lean * (1.0 - textureLod(path_a, on_path * 0.30, 1.0).a);
			on_slab = p - lean * (1.0 - textureLod(slab_a, on_slab * 0.40, 1.0).a);
		}
	}
	a[3] = textureGrad(path_a, on_path * 0.30, dFdx(p) * 0.30, dFdy(p) * 0.30); b[3] = textureGrad(path_b, on_path * 0.30, dFdx(p) * 0.30, dFdy(p) * 0.30);
	a[4] = textureGrad(slab_a, on_slab * 0.40, dFdx(p) * 0.40, dFdy(p) * 0.40); b[4] = textureGrad(slab_b, on_slab * 0.40, dFdx(p) * 0.40, dFdy(p) * 0.40);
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
	// the joints between the stones hold earth and shade
	color.rgb *= mix(1.0, mix(0.42, 1.16, smoothstep(0.18, 0.62, color.a)), clamp(mask.r + mask.g, 0.0, 1.0));
	extra /= total;
	float grey = dot(color.rgb, vec3(0.30, 0.59, 0.11));
	vec3 albedo = mix(vec3(grey), color.rgb, saturation) * tint;
	albedo *= 0.70 + 0.55 * large;
	// water stays in the low places
	float level = mask.b * 0.72 - color.a * 0.75 - 0.14 * night_noise(p * 1.3);
	float wet = smoothstep(-0.55, 0.0, level) * step(0.01, mask.b);
	float pool = smoothstep(0.0, 0.14, level);
	// Rain that did not dry: it stays in stains, and between the stones more than on top of them.
	float stain = is_far ? 0.0 : soaked(place) * smoothstep(0.85, 0.35, color.a) * (1.0 - steep);
	wet = max(wet, stain);
	pool = max(pool, puddles * smoothstep(0.35, 0.80, stain) * smoothstep(0.62, 0.30, color.a));
	albedo *= mix(1.0, 0.52, wet);
	albedo = mix(albedo, vec3(0.016, 0.018, 0.019), pool * 0.85);
	vec2 slope = extra.xy * 2.0 - 1.0;
	vec2 ripple = (vec2(night_noise(p * 5.0 + TIME * 0.35), night_noise(p * 5.0 + 17.0 - TIME * 0.3)) - 0.5) * 0.05;
	slope = mix(slope, ripple, pool);
	// Broken ground: plates that lean each to its side, black gaps between them and bare earth where the blow fell.
	float ember = 0.0;
	vec4 scar = scar_count > 0 && !is_far ? scar_at(place) : vec4(9.0, 0.0, 0.0, 0.0);
	if (scar.x < 1.45 && scar.y > 0.01) {
		vec2 q = p * 1.55 + scar.z * 7.0 + (vec2(night_noise(p * 2.3), night_noise(p * 2.3 + 31.0)) - 0.5) * 0.35;
		vec2 cell = floor(q);
		vec2 near_way = vec2(0.0);
		vec2 near_cell = vec2(0.0);
		float first = 9.0;
		for (int j = -2; j <= 2; j++) {
			for (int i = -2; i <= 2; i++) {
				vec2 other = vec2(float(i), float(j));
				vec2 way = other + scar_hash(cell + other) * 0.8 + 0.1 - fract(q);
				float far = dot(way, way);
				if (far < first) {
					first = far;
					near_way = way;
					near_cell = cell + other;
				}
			}
		}
		float edge = 9.0;
		for (int j = -2; j <= 2; j++) {
			for (int i = -2; i <= 2; i++) {
				vec2 other = floor(q + near_way) - cell + vec2(float(i), float(j));
				vec2 way = other + scar_hash(cell + other) * 0.8 + 0.1 - fract(q);
				if (dot(way - near_way, way - near_way) > 0.0001) {
					edge = min(edge, dot(0.5 * (near_way + way), normalize(way - near_way)));
				}
			}
		}
		vec2 luck = scar_hash(near_cell + 5.0);
		float broken = scar.y * step(scar.x + luck.x * 0.40, 1.28);
		float gap = (1.0 - smoothstep(0.02, 0.05 + 0.10 * (1.0 - smoothstep(0.3, 1.1, scar.x)), edge)) * broken;
		float crushed = scar.y * smoothstep(0.62, 0.22, scar.x + (night_noise(p * 1.9) - 0.5) * 0.35);
		vec3 earth = a[2].rgb * 1.05;
		albedo = mix(albedo, albedo * (0.80 + 0.60 * luck.y), broken);
		albedo = mix(albedo, earth, crushed * 0.85);
		albedo *= mix(1.0, 0.10, gap * (1.0 - crushed * 0.5));
		ember = gap * gap * scar.w * smoothstep(1.25, 0.3, scar.x) * (0.55 + 0.45 * sin(TIME * 5.0 + luck.x * 6.0));
		// burnt by the blow
		albedo *= mix(1.0, 0.82, scar.y * smoothstep(1.35, 0.35, scar.x));
		slope += (luck - 0.5) * 1.1 * broken * (1.0 - crushed);
		slope = mix(slope, extra.xy * 2.0 - 1.0 + (b[2].xy * 2.0 - 1.0) * 1.2, crushed * 0.7);
		wet *= 1.0 - broken * 0.8;
		pool *= 1.0 - broken;
		extra.z = mix(extra.z, 0.92, broken);
	}
	NORMAL_MAP = vec3(clamp(slope, -0.95, 0.95) * 0.5 + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 1.45;
	ALBEDO = albedo;
	ROUGHNESS = mix(mix(max(extra.z, 0.62), 0.34, wet * 0.8), 0.20, pool);
	SPECULAR = mix(mix(0.30, 0.45, wet * 0.7), 0.22, pool);
	// still water shows the lighter sky at a low angle
	float graze = pow(1.0 - clamp(dot(normalize(VIEW), normalize((VIEW_MATRIX * vec4(ripple.x, 1.0, ripple.y, 0.0)).xyz)), 0.0, 1.0), 3.0);
	EMISSION = vec3(0.016, 0.020, 0.025) * pool * (0.10 + graze) + vec3(1.45, 0.58, 0.13) * ember;
	AO = extra.w;
	AO_LIGHT_AFFECT = 0.4;
}
