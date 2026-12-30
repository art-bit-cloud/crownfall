shader_type canvas_item;
// The small map: dark glass over the game, with a thin pale line where something stops the hero. What he has not seen stays empty.

// r: distance to what is solid (0.5 is its edge, 16 m from end to end), g: water, b: road
uniform sampler2D map : filter_linear, repeat_disable;
uniform sampler2D seen : filter_linear, repeat_disable;
// Middle and side of what is shown, in the measures of the image, and one screen dot in metres.
uniform vec2 middle = vec2(0.5);
uniform vec2 reach = vec2(0.1);
uniform float dot_size = 0.4;
uniform vec4 glass : source_color = vec4(0.010, 0.014, 0.022, 0.46);
uniform vec4 inside : source_color = vec4(0.004, 0.005, 0.012, 0.62);
uniform vec4 line : source_color = vec4(0.62, 0.60, 0.92, 0.95);
uniform vec4 water : source_color = vec4(0.10, 0.27, 0.42, 0.50);

void fragment() {
	vec2 at = middle + (UV - 0.5) * reach;
	vec3 data = texture(map, at).rgb;
	float known = smoothstep(0.15, 0.75, texture(seen, at).r) * step(abs(at.x - 0.5), 0.5) * step(abs(at.y - 0.5), 0.5);
	float edge = (data.r - 0.5) * 16.0;
	vec4 color = glass;
	color = mix(color, water, smoothstep(0.3, 0.7, data.g) * known);
	color = mix(color, inside, smoothstep(-dot_size, dot_size, edge) * known);
	float stroke = 1.0 - smoothstep(dot_size * 0.9, dot_size * 2.0, abs(edge));
	float glow = (1.0 - smoothstep(0.0, dot_size * 7.0, abs(edge))) * 0.26;
	color = mix(color, vec4(line.rgb, max(color.a, line.a)), stroke * known * line.a);
	color.rgb += line.rgb * glow * known;
	// the glass has no hard end
	vec2 rim = smoothstep(vec2(0.0), vec2(0.045), UV) * smoothstep(vec2(0.0), vec2(0.045), 1.0 - UV);
	color.a *= rim.x * rim.y;
	COLOR = color;
}
