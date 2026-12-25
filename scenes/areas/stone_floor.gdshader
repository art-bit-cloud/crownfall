shader_type spatial;
// Worn flagstones in world space: 1.5 m slabs, shifted rows, each with its own tone.

uniform vec3 base_color : source_color = vec3(0.27, 0.28, 0.32);
uniform vec3 joint_color : source_color = vec3(0.09, 0.09, 0.11);
uniform vec3 moss_color : source_color = vec3(0.15, 0.2, 0.18);

varying vec3 world_position;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_position.xz / 1.5;
	p.x += mod(floor(p.y), 2.0) * 0.5;
	vec2 slab = floor(p);
	vec2 edge = min(fract(p), 1.0 - fract(p));
	float wobble = (noise(world_position.xz * 5.0) - 0.5) * 0.03;
	float joint = 1.0 - smoothstep(0.018, 0.045, min(edge.x, edge.y) + wobble);
	float grain = noise(world_position.xz * 9.0) * 0.5 + noise(world_position.xz * 2.3) * 0.5;
	vec3 stone = base_color * (0.78 + 0.34 * hash(slab)) * (0.82 + 0.32 * grain);
	stone = mix(stone, moss_color, smoothstep(0.62, 0.8, noise(world_position.xz * 0.45)) * 0.55);
	ALBEDO = mix(stone, joint_color, joint);
	ROUGHNESS = 0.92;
}
