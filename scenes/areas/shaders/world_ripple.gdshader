shader_type spatial;
// Rings that open on the water where a foot came down. Custom data: when, how strong.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float now = 0.0;
varying flat float age;
varying flat float strong;

void vertex() {
	age = (now - INSTANCE_CUSTOM.x) / 1.1;
	strong = INSTANCE_CUSTOM.y * step(0.0, age) * step(age, 1.0);
	VERTEX *= mix(0.25, 1.0, sqrt(clamp(age, 0.0, 1.0))) * step(0.001, strong);
}

void fragment() {
	float far = length(UV - 0.5) * 2.0;
	float ring = smoothstep(0.70, 0.88, far) * smoothstep(1.0, 0.90, far) + 0.6 * smoothstep(0.36, 0.52, far) * smoothstep(0.66, 0.54, far);
	ALBEDO = vec3(0.30, 0.33, 0.35);
	ALPHA = ring * strong * 0.30 * (1.0 - age) * (1.0 - age);
}
