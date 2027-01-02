shader_type spatial;
// The stone of the ruin of the title, laid from three sides: moss from above, rain that ran down, and water that lies on the floor.

uniform sampler2D stone_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float scale = 0.5;
uniform vec3 tint = vec3(0.6);
uniform float relief = 1.0;
uniform float moss = 0.5;
// How wet everything is, and how much of a floor is under water.
uniform float wet = 0.5;
uniform float pools = 0.0;
// Everything left of here is deep in the ruin, where no light comes and the words are read: from, to.
uniform vec2 dark = vec2(-9.0, -1.5);
uniform float dark_left = 0.35;

varying vec3 place;
varying vec3 side;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(side);
	vec3 share = pow(abs(n), vec3(5.0));
	share /= share.x + share.y + share.z;
	vec2 x_side = place.zy * scale * vec2(1.0, -1.0);
	vec2 top = place.xz * scale;
	vec2 z_side = place.xy * scale * vec2(1.0, -1.0);
	vec4 a = texture(stone_a, x_side) * share.x + texture(stone_a, top) * share.y + texture(stone_a, z_side) * share.z;
	vec2 bx = texture(stone_b, x_side).xy * 2.0 - 1.0;
	vec2 by = texture(stone_b, top).xy * 2.0 - 1.0;
	vec2 bz = texture(stone_b, z_side).xy * 2.0 - 1.0;
	vec3 bent = vec3(0.0, bx.y, bx.x) * share.x + vec3(by.x, 0.0, by.y) * share.y + vec3(bz.x, bz.y, 0.0) * share.z;
	float grey = dot(a.rgb, vec3(0.30, 0.59, 0.11));
	float large = texture(noise, place.xz * 0.045 + place.y * 0.06).r;
	float fine = texture(noise, place.xz * 0.31 + place.y * 0.13).r;
	vec3 color = mix(vec3(grey), a.rgb, 0.35) * tint * (0.55 + 0.9 * large);
	// the rain ran down the upright faces
	float ran = texture(noise, vec2((place.x + place.z) * 0.35, place.y * 0.025)).r;
	color *= mix(1.0, mix(0.55, 1.1, smoothstep(0.35, 0.62, ran)), 1.0 - abs(n.y));
	float cover = moss * smoothstep(0.35, 0.85, n.y + (fine - 0.5) * 1.1) * smoothstep(0.36, 0.60, large * 0.6 + fine * 0.4);
	color = mix(color, vec3(0.060, 0.075, 0.030) * (0.35 + grey * 1.8 + fine * 0.5), cover);
	// water stays in the low places, and its edge is dark
	float level = (large - 0.5) * 1.5 + (fine - 0.5) * 0.35 - place.y * 9.0 * step(0.001, pools);
	float pool = smoothstep(0.0, 0.10, level - 0.34 + pools * 0.5) * step(0.001, pools) * smoothstep(0.86, 0.97, n.y);
	float damp = clamp(wet + pool, 0.0, 1.0) * (1.0 - cover * 0.6);
	color *= mix(1.0, 0.52, damp);
	color *= mix(dark_left, 1.0, smoothstep(dark.x, dark.y, place.x));
	ALBEDO = color;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * bent * relief * (1.0 - pool * 0.96));
	ROUGHNESS = mix(mix(0.92, 0.42 + 0.25 * (1.0 - grey), damp), 0.15, pool);
	SPECULAR = mix(mix(0.25, 0.5, damp), 1.0, pool);
}
