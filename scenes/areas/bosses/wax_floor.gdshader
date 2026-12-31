shader_type spatial;
// Worn slabs in rings around the middle of the terrace, with old wax between them and more of it near the edge.
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// The place of the terrace in the world.
uniform vec2 middle = vec2(0.0);
varying vec3 where;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	where = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(middle.x, 0.0, middle.y);
}
void fragment() {
	float far = length(where.xz);
	float ring = floor(far / 1.35);
	float count = max(floor((ring + 0.5) * 1.35 * TAU / 1.7), 1.0);
	float around = (atan(where.z, where.x) / TAU + 0.5 + hash(vec2(ring, 3.0))) * count;
	vec2 slab = vec2(ring, floor(around));
	float across = min(fract(far / 1.35), 1.0 - fract(far / 1.35)) * 1.35;
	float along = min(fract(around), 1.0 - fract(around)) * (far * TAU / count);
	float seam = smoothstep(0.045, 0.015, min(across, along));
	float tone = 0.72 + 0.5 * hash(slab);
	vec3 rock = texture(stone, where.xz * 0.45 + hash(slab) * 7.0).rgb;
	vec3 color = rock * vec3(0.27, 0.235, 0.21) * tone * (1.0 - 0.75 * seam);
	float spill = noise(where.xz * 0.9) * 0.6 + noise(where.xz * 2.7) * 0.4;
	float wax = smoothstep(0.50, 0.56, spill + smoothstep(11.5, 16.0, far) * 0.42 - 0.27);
	ALBEDO = mix(color, vec3(0.33, 0.215, 0.12) * (0.75 + 0.4 * spill), wax);
	ROUGHNESS = mix(mix(0.62 + 0.25 * rock.r, 0.95, seam), 0.36, wax);
	SPECULAR = 0.4;
}
