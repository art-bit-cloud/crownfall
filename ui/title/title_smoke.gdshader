shader_type canvas_item;
// Behind the hero of the title: ruins in the mist, smoke that crosses them, and a low fire on the left.

uniform sampler2D ruins : source_color, filter_linear_mipmap;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform float speed = 1.0;
// Width over height of the screen.
uniform float shape = 1.7778;
const float PICTURE = 2.6667;

void fragment() {
	vec2 at = UV - 0.5;
	// fills the screen, whatever its shape
	at *= shape < PICTURE ? vec2(shape / PICTURE, 1.0) : vec2(1.0, PICTURE / shape);
	vec3 color = texture(ruins, at + 0.5).rgb;
	vec2 place = vec2(UV.x * shape, UV.y);
	vec2 drift = vec2(TIME * 0.010 * speed, -TIME * 0.003 * speed);
	float smoke = texture(clouds, place * vec2(0.35, 0.5) + drift).r * 0.6 + texture(clouds, place * vec2(0.8, 1.1) - drift * 1.6).r * 0.4;
	float puff = smoothstep(0.38, 0.85, smoke);
	color = mix(color, vec3(0.045, 0.058, 0.076), puff * 0.75);
	float fire = exp(-dot((place - vec2(0.12, 0.86)) * vec2(1.1, 2.4), (place - vec2(0.12, 0.86)) * vec2(1.1, 2.4)) * 2.6);
	color += vec3(0.34, 0.085, 0.018) * fire * (0.35 + 0.9 * puff);
	// the corners go out
	color *= 1.0 - 0.55 * smoothstep(0.32, 0.75, length((UV - vec2(0.5, 0.45)) * vec2(0.95, 1.05)));
	COLOR = vec4(color, 1.0);
}
