shader_type spatial;
// The floor of the ring: old sand combed in circles, trodden dark in the middle, with what is left of a painted star.
#include "res://scenes/areas/shaders/night.gdshaderinc"
uniform sampler2D sand_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_b : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 p;

void vertex() {
	p = VERTEX.xz;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, -1.0);
}

void fragment() {
	vec4 a = texture(sand_a, p * 0.33);
	vec4 b = texture(sand_b, p * 0.33);
	float r = length(p);
	float worn = night_noise(p * 0.7) * 0.6 + night_noise(p * 2.3) * 0.4;
	float grey = dot(a.rgb, vec3(0.3, 0.6, 0.1));
	vec3 color = mix(a.rgb, vec3(grey), 0.35) * vec3(2.1, 1.75, 1.32);
	color = mix(color, a.rgb * vec3(0.9, 0.75, 0.6), smoothstep(13.2, 14.2, r));
	// eight points of wine and cream, almost gone
	float turn = atan(p.x, p.y);
	float ray = abs(fract(turn / 6.28318 * 8.0) - 0.5) * 2.0;
	float point = 4.2 + 5.6 * (1.0 - ray);
	float star = 1.0 - smoothstep(-0.05, 0.05, r - point);
	float rim = 1.0 - smoothstep(0.10, 0.16, abs(r - 10.6));
	float left = smoothstep(0.44, 0.66, worn + (a.a - 0.5) * 0.4);
	vec3 paint = fract(turn / 6.28318 * 8.0) < 0.5 ? vec3(0.300, 0.045, 0.045) : vec3(0.560, 0.480, 0.340);
	color = mix(color, paint * (0.6 + 0.7 * a.a), max(star, rim) * left * 0.8);
	// something dark was spilled here more than once
	float stain = smoothstep(0.60, 0.74, night_noise(p * 0.42 + 9.0) * 0.7 + night_noise(p * 1.9) * 0.3) * (1.0 - smoothstep(8.0, 12.0, r));
	color = mix(color, vec3(0.050, 0.012, 0.010), stain * 0.8);
	float comb = sin(r * 21.0 + night_noise(p * 0.9) * 3.0) * (1.0 - smoothstep(12.5, 13.3, r)) * smoothstep(0.35, 0.6, worn);
	vec2 out_way = p / max(r, 0.01);
	vec2 slope = (b.xy * 2.0 - 1.0) + vec2(out_way.x, -out_way.y) * comb * 0.22;
	NORMAL_MAP = vec3(clamp(slope, -0.95, 0.95) * 0.5 + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 1.2;
	ALBEDO = color;
	ROUGHNESS = mix(0.95, 0.45, stain);
	SPECULAR = 0.2;
	AO = b.w;
}
