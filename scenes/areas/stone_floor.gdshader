shader_type spatial;
// Worn flagstones in world space: uneven slabs, chipped joints, damp patches.

uniform vec3 base_color : source_color = vec3(0.25, 0.24, 0.245);
uniform vec3 joint_color : source_color = vec3(0.045, 0.042, 0.045);
uniform vec3 moss_color : source_color = vec3(0.12, 0.135, 0.1);
uniform sampler2D stone_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_normal : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 world_position;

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
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// World axes, so the normal map has a known direction.
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, -1.0);
}

void fragment() {
	vec2 p = world_position.xz / vec2(1.45, 1.05);
	float row = floor(p.y);
	p.x += hash(vec2(row, 7.0)) + 0.5 * mod(row, 2.0);
	vec2 slab = vec2(floor(p.x), row);
	vec2 inside = fract(p);
	vec2 edge = min(inside, 1.0 - inside) * vec2(1.45, 1.05);
	float chip = noise(world_position.xz * 7.0) * 0.03 + noise(world_position.xz * 21.0) * 0.012;
	float rim = min(edge.x, edge.y) - chip;
	float joint = 1.0 - smoothstep(0.002, 0.014, rim);
	float worn = 1.0 - smoothstep(0.0, 0.10, rim);
	// Each slab samples another piece of the texture.
	vec2 uv = world_position.xz * 0.55 + vec2(hash(slab), hash(slab + 3.7)) * 5.0;
	float detail = texture(stone_color, uv).r;
	float large = noise(world_position.xz * 0.30) * 0.6 + noise(world_position.xz * 0.9) * 0.4;
	vec3 stone = base_color * (0.72 + 0.46 * hash(slab + 1.3)) * (0.45 + 0.75 * detail) * (0.72 + 0.5 * large);
	stone = mix(stone, moss_color * detail, smoothstep(0.55, 0.85, large) * (0.25 + 0.55 * worn));
	stone *= 1.0 - 0.35 * worn;
	ALBEDO = mix(stone, joint_color, joint);
	vec3 bump = texture(stone_normal, uv).rgb * 2.0 - 1.0;
	vec2 slope = vec2(inside.x < 0.5 ? -1.0 : 1.0, 0.0) * (1.0 - smoothstep(0.0, 0.05, edge.x))
			+ vec2(0.0, inside.y < 0.5 ? 1.0 : -1.0) * (1.0 - smoothstep(0.0, 0.05, edge.y));
	bump.xy += slope * 0.45 + (vec2(hash(slab + 5.1), hash(slab + 9.2)) - 0.5) * 0.10;
	NORMAL_MAP = bump * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
	// Ritual circle carved in the middle: rings and hexagons inlaid in worn brass.
	// It must not glow: only attack warnings on the ground do.
	vec2 c = world_position.xz;
	float far = length(c);
	float angle = atan(c.y, c.x);
	float line = min(min(abs(far - 4.6), abs(far - 4.15)), abs(far - 1.5));
	float wedge = abs(mod(angle + PI / 6.0, PI / 3.0) - PI / 6.0);
	float star = abs(far * cos(wedge) - 2.08) + step(4.15, far) * 9.0;
	float turned = abs(mod(angle, PI / 3.0) - PI / 6.0);
	line = min(line, min(star, abs(far * cos(turned) - 3.58) + step(4.15, far) * 9.0));
	float tick = abs(fract(angle * 36.0 / TAU) - 0.5);
	float runes = smoothstep(4.24, 4.26, far) * smoothstep(4.51, 4.49, far) * smoothstep(0.10, 0.16, tick - 0.22 * step(0.5, hash(vec2(floor(angle * 36.0 / TAU), 3.0))));
	float carved = max((1.0 - smoothstep(0.025, 0.05, line + chip * 0.4)), runes * 0.6);
	carved *= 0.35 + 0.65 * smoothstep(0.25, 0.6, noise(c * 1.7));
	ALBEDO = mix(ALBEDO, vec3(0.34, 0.23, 0.10) * (0.5 + 0.6 * detail), carved);
	METALLIC = carved * 0.75;
	// Dried blood and soot
	float stain = smoothstep(0.62, 0.78, noise(c * 0.55 + 11.0) * 0.7 + noise(c * 2.6) * 0.3);
	ALBEDO = mix(ALBEDO, vec3(0.05, 0.012, 0.010), stain * 0.55);
	float damp = smoothstep(0.35, 0.65, noise(world_position.xz * 0.42 + 40.0));
	ROUGHNESS = mix(0.86, 0.50, damp * (1.0 - joint));
	SPECULAR = 0.4;
}
