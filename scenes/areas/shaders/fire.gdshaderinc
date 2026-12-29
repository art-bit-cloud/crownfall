// A real fire, simulated in Blender (art/props/fire.py): 64 frames that loop, 30 for each second. The sheet has only its heat, the color is made here.
uniform sampler2D sheet : filter_linear_mipmap, repeat_disable, hint_default_black;

const vec2 CELLS = vec2(8.0, 8.0);

float still(vec2 uv, float number) {
	vec2 cell = vec2(mod(number, CELLS.x), floor(number / CELLS.x));
	return texture(sheet, (cell + clamp(uv, vec2(0.012), vec2(0.988, 0.994))) / CELLS).r;
}

float moment(vec2 uv, float number) {
	float last = CELLS.x * CELLS.y;
	number = mod(number, last);
	return mix(still(uv, floor(number)), still(uv, mod(floor(number) + 1.0, last)), fract(number));
}

// Light in rgb, how much it covers in a. uv: the card, with the foot of the fire at 1. number: the frame, whole or not.
vec4 burn(vec2 uv, float number) {
	float y = 1.0 - uv.y;
	// the fire breathes and at times almost dies: another moment of it, seen from behind, holds it up
	float heat = max(moment(uv, number), moment(vec2(1.0 - uv.x, uv.y), number + 22.0) * 0.88);
	heat *= smoothstep(0.0, 0.10, y);
	// the thin veils stay dark and the folds shine: that contrast is what draws the tongues. It cools on the way up.
	float glow = smoothstep(0.30, 0.95, heat) * mix(1.10, 0.75, y);
	vec3 color = mix(vec3(0.55, 0.045, 0.004), vec3(1.0, 0.19, 0.014), smoothstep(0.0, 0.30, glow));
	color = mix(color, vec3(1.0, 0.40, 0.065), smoothstep(0.30, 0.68, glow));
	color = mix(color, vec3(1.0, 0.62, 0.22), smoothstep(0.75, 1.10, glow));
	float cover = smoothstep(0.16, 0.50, heat);
	return vec4(color * cover * (0.16 + glow * 1.05), cover);
}
