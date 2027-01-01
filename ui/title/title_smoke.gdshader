shader_type canvas_item;
// The dark behind the hero of the title: a low fire far away and smoke that crosses it.

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform float speed = 1.0;

void fragment() {
	vec2 at = (UV - vec2(0.5, 0.46)) * vec2(1.0, 0.95);
	float far = length(at);
	vec3 color = mix(vec3(0.080, 0.036, 0.026), vec3(0.018, 0.020, 0.028), smoothstep(0.02, 0.58, far));
	vec2 drift = vec2(TIME * 0.006 * speed, -TIME * 0.003 * speed);
	float smoke = texture(clouds, UV * vec2(0.9, 0.55) + drift).r * 0.6 + texture(clouds, UV * vec2(1.7, 1.0) - drift * 1.6).r * 0.4;
	color += vec3(0.20, 0.105, 0.065) * smoothstep(0.42, 0.85, smoke) * (1.0 - 0.5 * far);
	COLOR = vec4(color, 1.0);
}
