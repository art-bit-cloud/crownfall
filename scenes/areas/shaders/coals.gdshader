shader_type spatial;
render_mode unshaded;
// Burning coal: grey ash outside, and the heat breathes in the hollows.
#include "night.gdshaderinc"

uniform vec3 heat : source_color = vec3(1.0, 0.26, 0.05);
uniform float power = 2.4;

varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float a = night_noise(at.xy * 22.0 + at.z * 17.0);
	float b = night_noise(at.zy * 47.0 + at.x * 31.0);
	float slow = 0.75 + 0.25 * sin(TIME * 1.7 + at.x * 9.0 + at.z * 7.0);
	float hot = smoothstep(0.38, 0.80, a * 0.7 + (1.0 - b) * 0.35) * slow * mix(0.35, 1.0, COLOR.r);
	vec3 ash = mix(vec3(0.022, 0.020, 0.019), vec3(0.13, 0.12, 0.115), smoothstep(0.5, 0.8, b));
	ALBEDO = ash * vec3(0.9, 0.35, 0.14) + mix(heat, vec3(1.0, 0.52, 0.16), hot * hot) * hot * power;
}
