shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
// Over the steel of the sword of the title: the heat behind the chosen word.

uniform mat4 to_sword;
// Metres along the blade.
uniform float heat_at = 0.6;
uniform float heat_wide = 0.15;
uniform float power = 1.0;
varying vec3 place;

void vertex() {
	place = (to_sword * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float along = -place.z;
	float up = place.y;
	vec2 off = vec2((along - heat_at) / heat_wide, (up + 0.012) / 0.072);
	float warm = exp(-dot(off, off) * 1.25);
	vec3 color = mix(vec3(0.75, 0.07, 0.005), vec3(1.0, 0.20, 0.02), warm) * warm * power * 0.36;
	ALBEDO = color;
}
