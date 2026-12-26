shader_type spatial;
// The same finish, only where there is grass: moss green in place of the gray.
render_mode unshaded, fog_disabled, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled;
stencil_mode read, compare_equal, 1;

#include "gothic.gdshaderinc"

uniform vec3 moss = vec3(0.61, 0.73, 0.39);

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	vec3 color = textureLod(screen, SCREEN_UV, 0.0).rgb;
	float away = far(SCREEN_UV, INV_PROJECTION_MATRIX);
	float light = shine(color);
	// The numbers were chosen on the finished picture, so they are brought to light.
	vec3 green = light * pow(moss, vec3(1.7)) / shine(pow(moss, vec3(1.7))) * mix(lift(light), 1.0, 0.25) * 0.72;
	vec3 done = mix(green, gothic(color, away), smoothstep(9.0, 38.0, away));
	done *= finish_edges(SCREEN_UV);
	done += done * speck(FRAGCOORD.xy, TIME) * grain * 6.0;
	ALBEDO = mix(color, done, strength);
}
