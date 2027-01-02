shader_type canvas_item;
// Old gold: light above, brown below, with the stains and the small holes of a thing that was buried. A faint light goes by now and then.

uniform float top = 30.0;
uniform float height = 90.0;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float pace = 1.0;
varying vec2 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	float down = clamp((place.y - top) / height, 0.0, 1.0);
	float stain = texture(noise, place * 0.0022).r;
	float grain = texture(noise, place * vec2(0.017, 0.013)).r;
	vec3 gold = mix(vec3(0.97, 0.86, 0.62), vec3(0.74, 0.56, 0.32), smoothstep(0.0, 0.55, down));
	gold = mix(gold, vec3(0.45, 0.31, 0.17), smoothstep(0.50, 1.0, down));
	gold *= 0.74 + 0.55 * smoothstep(0.3, 0.7, grain);
	gold = mix(gold, vec3(0.28, 0.20, 0.13), 0.6 * smoothstep(0.54, 0.70, stain * 0.55 + grain * 0.45));
	// the edge of each letter is worn and takes the light
	float in_here = texture(TEXTURE, UV).a;
	float above = texture(TEXTURE, UV - vec2(0.0, TEXTURE_PIXEL_SIZE.y * 1.6)).a;
	gold += vec3(0.42, 0.34, 0.20) * clamp(in_here - above, 0.0, 1.0);
	float sweep = fract(TIME * pace * 0.045) * 3200.0 - 900.0;
	gold += vec3(0.20, 0.15, 0.07) * exp(-pow((place.x + place.y * 0.5 - sweep) / 90.0, 2.0));
	COLOR.rgb = gold;
}
