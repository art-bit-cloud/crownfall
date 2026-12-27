shader_type spatial;
render_mode unshaded, fog_disabled, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled;
stencil_mode read, compare_not_equal, 1;

#include "gothic.gdshaderinc"

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	vec3 color = textureLod(screen, SCREEN_UV, 0.0).rgb;
	float away = far(SCREEN_UV, INV_PROJECTION_MATRIX);
	// The sky is a painting that is already right.
	vec3 done = away < 0.0 ? color : gothic(color, away);
	done *= finish_edges(SCREEN_UV);
	done += done * speck(FRAGCOORD.xy, TIME) * grain * 6.0;
	ALBEDO = mix(color, done, strength);
}
