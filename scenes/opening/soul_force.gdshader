shader_type spatial;
// What wakes the hero: thin veins of heat that run from the hand to the shoulder. Laid over the armor, it follows the arm by its three joints.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 hand;
uniform vec3 elbow;
uniform vec3 shoulder;
// 0 is still in the fingers, 1 is at the shoulder
uniform float front = 0.0;
uniform float power = 0.0;
uniform vec3 color : source_color = vec3(1.0, 0.42, 0.12);
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float share(vec3 p, vec3 a, vec3 b, out float far) {
	float t = dot(p - a, b - a) / max(dot(b - a, b - a), 0.0001);
	float held = clamp(t, 0.0, 1.0);
	far = distance(p, mix(a, b, held));
	return t;
}

void fragment() {
	float far_low;
	float far_high;
	float low = share(place, hand, elbow, far_low);
	float high = share(place, elbow, shoulder, far_high);
	float along = far_low < far_high ? low * 0.55 : 0.55 + clamp(high, 0.0, 1.0) * 0.45;
	float near = 1.0 - smoothstep(0.10, 0.17, min(far_low, far_high));
	vec3 p = place * 5.5;
	float a = texture(grain, p.xy * 0.45 + p.z * 0.31).r;
	float b = texture(grain, p.zy * 0.80 - p.x * 0.27 + 0.3).r;
	float vein = 1.0 - smoothstep(0.0, 0.055, abs(a - b));
	float wave = exp(-pow((along - front) / 0.16, 2.0));
	float trail = smoothstep(front + 0.02, front - 0.05, along) * 0.22;
	float glow = (vein * (wave * 2.6 + trail) + wave * wave * 0.05) * near * power;
	ALBEDO = mix(color, vec3(1.0, 0.85, 0.6), wave * vein * 0.25) * min(glow, 0.9) * 1.5;
	ALPHA = clamp(glow, 0.0, 1.0);
}
