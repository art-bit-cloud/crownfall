shader_type sky;
// The painted panorama of the owner, turned into a sick late afternoon: old gold where the sun is, dark moss green in the clouds.
#include "marsh.gdshaderinc"
uniform sampler2D panorama : source_color, filter_linear, repeat_enable;
uniform float turn = 0.8055;
uniform float power = 1.0;

void sky() {
	float up = asin(clamp(EYEDIR.y, -1.0, 1.0)) / (PI * 0.5);
	float around = atan(EYEDIR.x, -EYEDIR.z) / TAU + turn;
	// the clouds come lower than in the picture, where the game looks
	vec2 at = vec2(around, clamp(1.0 - max(up, 0.0) * 1.62, 0.012, 0.985));
	vec3 color = textureLod(panorama, at, 0.0).rgb;
	float grey = dot(color, vec3(0.35, 0.50, 0.15));
	// blue is what is open between the clouds: it becomes deep, and the clouds keep the light
	float open = clamp((color.b - color.r) * 2.2, 0.0, 1.0);
	float body = smoothstep(0.12, 0.95, grey);
	vec3 painted = mix(vec3(0.016, 0.027, 0.027), vec3(0.21, 0.235, 0.165), body);
	painted = mix(painted, vec3(0.026, 0.052, 0.052), open * 0.75);
	float near_sun = max(dot(normalize(EYEDIR), normalize(MARSH_SUN)), 0.0);
	painted += MARSH_GLOW * (pow(near_sun, 6.0) * 0.26 * (0.15 + body) + pow(near_sun, 70.0) * 0.75 * (0.15 + body) + pow(near_sun, 900.0) * 1.6 * body);
	vec3 haze = mix(MARSH_HAZE, MARSH_GLOW * 0.46, pow(near_sun, 4.0) * 0.65);
	painted = mix(haze, painted, smoothstep(0.0, 0.20, up));
	COLOR = mix(painted, vec3(0.020, 0.028, 0.018), smoothstep(-0.02, -0.25, up)) * power;
}
