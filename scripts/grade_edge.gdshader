shader_type canvas_item;
render_mode unshaded;
// The corners lose a little light. It does not read the screen, so it costs almost nothing.

uniform float power = 0.12;

void fragment() {
	vec2 away = (UV - 0.5) * vec2(1.55, 1.25);
	float dark = smoothstep(0.55, 1.05, length(away)) * power;
	// a grain smaller than one step of the screen, so that no band is seen
	float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
	COLOR = vec4(0.0, 0.0, 0.0, max(dark + grain / 200.0 * step(0.002, dark), 0.0));
}
