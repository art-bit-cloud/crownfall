shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// The star itself: boiling light, darker and redder at the rim.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float power = 1.0;
varying vec3 spot;

void vertex() {
	spot = normalize(VERTEX);
	VERTEX += NORMAL * (textureLod(noise, spot.xy * 0.7 + TIME * 0.5, 0.0).r - 0.5) * 0.22;
}

void fragment() {
	float boil = texture(noise, spot.xy * 1.1 + vec2(TIME * 0.30, 0.0)).r * 0.5 + texture(noise, spot.zy * 1.7 - vec2(0.0, TIME * 0.45)).r * 0.5;
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 color = mix(vec3(0.75, 0.05, 0.10), vec3(1.0, 0.42, 0.14), smoothstep(0.0, 0.55, face * 0.7 + boil * 0.4));
	color = mix(color, vec3(1.0, 0.90, 0.72), smoothstep(0.55, 1.0, face * 0.75 + boil * 0.45));
	ALBEDO = color * 2.6 * max(power, 0.35);
}
