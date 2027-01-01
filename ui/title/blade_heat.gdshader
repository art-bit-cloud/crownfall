shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
// Over the steel of the sword of the title: the heat behind the chosen word, and the groove, a seventh of it for each fallen king.

uniform mat4 to_sword;
// Metres along the blade.
uniform float heat_at = 0.6;
uniform float heat_wide = 0.15;
uniform float power = 1.0;
uniform float kings = 0.0;
uniform vec2 groove = vec2(0.66, 1.449);
uniform float groove_up = 0.0873;
varying vec3 place;

void vertex() {
	place = (to_sword * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float along = -place.z;
	float up = place.y;
	vec2 off = vec2((along - heat_at) / heat_wide, (up + 0.012) / 0.072);
	float warm = exp(-dot(off, off) * 1.25);
	vec3 color = mix(vec3(0.75, 0.07, 0.005), vec3(1.0, 0.20, 0.02), warm) * warm * power * 0.62;
	float share = (along - groove.x) / (groove.y - groove.x) * 7.0;
	float lit = step(0.0, share) * step(share, min(kings, 7.0));
	float piece = smoothstep(0.0, 0.05, fract(share)) * smoothstep(1.0, 0.95, fract(share));
	float line = abs(up - groove_up);
	color += lit * piece * smoothstep(0.0078, 0.0055, line) * mix(vec3(1.0, 0.42, 0.10), vec3(1.0, 0.82, 0.48), smoothstep(-0.005, 0.006, up - groove_up));
	// The glow goes out softly after the last one.
	float ends = smoothstep(-0.35, 0.1, share) * smoothstep(min(kings, 7.0) + 0.35, min(kings, 7.0) - 0.1, share) * step(0.5, kings);
	color += ends * exp(-line * line * 3200.0) * vec3(0.42, 0.11, 0.015);
	ALBEDO = color;
}
