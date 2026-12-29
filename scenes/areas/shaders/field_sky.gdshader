shader_type sky;
// The panorama of the owner. The picture has the horizon below its middle: here it comes to the horizon of the world.
uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_enable;
// Where the picture begins, in turns, so that its sun is in the place of the light.
uniform float turn = 0.0;
uniform float power = 1.0;
uniform vec3 haze : source_color = vec3(0.60, 0.70, 0.82);

void sky() {
	float up = asin(clamp(EYEDIR.y, -1.0, 1.0)) / (PI * 0.5);
	float around = atan(EYEDIR.x, -EYEDIR.z) / TAU + turn;
	// half a pixel inside, so that the top does not meet the bottom
	vec2 at = vec2(around, clamp(1.0 - max(up, 0.0), 0.001, 0.985));
	vec3 color = textureLod(panorama, at, AT_CUBEMAP_PASS ? 3.0 : 0.0).rgb;
	// the picture has no more than white: what is near it shines again
	float bright = max(color.r, max(color.g, color.b));
	color *= 1.0 + 1.6 * smoothstep(0.70, 1.0, bright);
	color = mix(haze, color, smoothstep(-0.005, 0.085, up));
	if (AT_CUBEMAP_PASS && up < 0.0) {
		color = mix(haze, vec3(0.09, 0.10, 0.05), smoothstep(0.0, -0.12, up));
	}
	COLOR = color * power;
}
