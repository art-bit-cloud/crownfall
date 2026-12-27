shader_type spatial;
// Ground of the kingdom. Five materials mixed by their heights: the stones come out of the mud instead of fading into it.
// Images: a = color and height, b = normal (xy), roughness and occlusion.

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
uniform float saturation = 0.55;
uniform vec3 tint = vec3(0.86, 0.94, 1.06);

varying vec3 place;
varying vec3 up;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, -1.0);
}

void fragment() {
	vec2 p = place.xz;
	vec4 mask = is_far ? vec4(0.0, 0.0, 0.0, 0.6) : texture(masks, (p - area.xy) / area.zw);
	float large = noise(p * 0.11) * 0.6 + noise(p * 0.37) * 0.4;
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
	a[3].rgb *= 0.82;
	a[4].rgb *= 0.86;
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
	float grey = dot(color.rgb, vec3(0.30, 0.59, 0.11));
	vec3 albedo = mix(vec3(grey), color.rgb, saturation) * tint;
	albedo *= 0.70 + 0.55 * large;
	// water stays in the low places
	float level = mask.b * 0.72 - color.a * 0.75 - 0.14 * noise(p * 1.3);
	float wet = smoothstep(-0.55, 0.0, level) * step(0.01, mask.b);
	float pool = smoothstep(0.0, 0.14, level);
	albedo *= mix(1.0, 0.45, wet);
	albedo = mix(albedo, vec3(0.012, 0.016, 0.020), pool * 0.85);
	vec2 slope = extra.xy * 2.0 - 1.0;
	vec2 ripple = (vec2(noise(p * 5.0 + TIME * 0.35), noise(p * 5.0 + 17.0 - TIME * 0.3)) - 0.5) * 0.05;
	slope = mix(slope, ripple, pool);
	NORMAL_MAP = vec3(slope * 0.5 + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 1.1;
	ALBEDO = albedo;
	ROUGHNESS = mix(mix(extra.z, 0.42, wet * 0.7), 0.05, pool);
	SPECULAR = mix(0.35, 0.5, pool);
	// still water shows the lighter sky at a low angle
	float graze = pow(1.0 - clamp(dot(normalize(VIEW), normalize((VIEW_MATRIX * vec4(ripple.x, 1.0, ripple.y, 0.0)).xyz)), 0.0, 1.0), 3.0);
	EMISSION = vec3(0.050, 0.066, 0.092) * pool * (0.10 + graze);
	AO = extra.w;
	AO_LIGHT_AFFECT = 0.4;
}
