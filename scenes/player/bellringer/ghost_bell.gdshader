shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_opaque, shadows_disabled, fog_disabled;
// The great bell that is not there: the relief of the bronze seen as light, and it comes and goes from under to the top.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D albedo_map : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0, 0.76, 0.36);
/// From 0 to 1: how much of it is there.
uniform float there = 1.0;
uniform float flash = 0.0;
uniform float power = 1.0;

varying vec3 own;

void vertex() {
	own = VERTEX;
}

void fragment() {
	float grain = texture(noise, own.xy * 3.0 + own.z * 2.0).r;
	float left = there * 1.15 - grain * 0.65 - own.z * 0.0;
	if (left < 0.0) {
		discard;
	}
	float burn = 1.0 - smoothstep(0.0, 0.10, left);
	float relief = dot(texture(albedo_map, UV).rgb, vec3(0.34));
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	float light = rim * 0.75 + relief * 0.40 + burn * 1.1 * (1.0 - smoothstep(0.9, 1.0, there)) + flash * (0.35 + rim);
	float cover = (0.30 + relief * 0.35) * min(there * 1.5, 1.0);
	ALBEDO = tint * light * power * min(there * 1.5, 1.0);
	ALPHA = clamp(cover, 0.0, 1.0);
}
