shader_type spatial;
// World-space grid, 1 m lines with a stronger line every 5 m, to judge speed and distance.

uniform vec3 base_color : source_color = vec3(0.36, 0.4, 0.38);
uniform vec3 line_color : source_color = vec3(0.24, 0.27, 0.27);

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float grid(vec2 point, float cell, float width) {
	vec2 scaled = point / cell;
	vec2 distance_to_line = abs(fract(scaled - 0.5) - 0.5) * cell;
	vec2 blur = fwidth(point) + 0.0001;
	vec2 lines = 1.0 - smoothstep(vec2(width), vec2(width) + blur, distance_to_line);
	return max(lines.x, lines.y);
}

void fragment() {
	float strength = max(grid(world_position.xz, 1.0, 0.01) * 0.45, grid(world_position.xz, 5.0, 0.04));
	ALBEDO = mix(base_color, line_color, strength);
	ROUGHNESS = 0.95;
}
