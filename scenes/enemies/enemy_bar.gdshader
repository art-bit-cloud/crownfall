shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
// Black iron with pointed ends and blood inside. The elite has a gold edge and a notch at each quarter.

uniform vec2 size = vec2(1.6, 0.17);
uniform bool is_elite = true;
uniform float amount : hint_range(0.0, 1.0) = 1.0;
uniform float lost : hint_range(0.0, 1.0) = 1.0;
uniform float seen : hint_range(0.0, 1.0) = 1.0;
uniform vec3 blood : source_color = vec3(0.70, 0.12, 0.14);
uniform vec3 pale : source_color = vec3(0.86, 0.78, 0.68);
uniform vec3 iron : source_color = vec3(0.07, 0.07, 0.08);
uniform vec3 steel : source_color = vec3(0.52, 0.52, 0.54);
uniform vec3 gold : source_color = vec3(0.88, 0.66, 0.28);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 at = (UV - 0.5) * size;
	float tall = size.y * 0.5;
	// Distance to the edge of a long hexagon, positive inside.
	float point = (size.x * 0.5 - abs(at.x) - abs(at.y)) * 0.7071;
	float edge = min(tall - abs(at.y), point);
	float soft = max(fwidth(at.y), 0.0005);
	float line = size.y * 0.11;
	float wall = size.y * 0.24;

	// The blood goes from point to point of the inside.
	float along = (at.x / (size.x - wall * 2.8)) + 0.5;
	float light = mix(0.62, 1.25, smoothstep(tall, -tall, at.y));
	vec3 inside = iron * 0.45;
	inside = mix(inside, pale * 0.8, step(along, lost));
	inside = mix(inside, blood * light, step(along, amount));
	if (is_elite) {
		float notch = abs(fract(along * 4.0 + 0.5) - 0.5) * size.x / 4.0;
		inside *= mix(1.0, 0.35, (1.0 - smoothstep(0.004, 0.004 + soft, notch)) * step(0.1, along) * step(along, 0.9));
	}
	vec3 color = mix(iron, inside, smoothstep(wall - soft, wall + soft, edge));
	color = mix(is_elite ? gold : steel * 0.7, color, smoothstep(line - soft, line + soft, edge));
	ALBEDO = color;
	ALPHA = smoothstep(0.0, soft * 1.5, edge) * 0.95 * seen;
}
