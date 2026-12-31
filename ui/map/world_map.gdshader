shader_type canvas_item;
// The large map: the whole valley from straight above, with the north up.
#include "map_land.gdshaderinc"

// The part of the world that is shown, in metres.
uniform vec4 shown = vec4(-256.0, 474.0, 512.0, 550.0);

void fragment() {
	vec2 p = shown.xy + UV * shown.zw;
	vec3 color = ground_color(p);
	float lay = height(p - 2.0) - height(p + 2.0);
	color *= 1.0 + clamp(-lay * 0.16, -0.5, 0.45);
	// a thin light around what is solid
	color += 0.10 * rock(p) * (1.0 - smoothstep(0.50, 0.62, what(p).r));
	color = lay_road(color, p);
	COLOR = vec4(mix(vec3(0.062, 0.060, 0.054), color, 0.17 + 0.83 * known(p)), 1.0);
}
