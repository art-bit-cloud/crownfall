shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_premul_alpha;
// The cuts of the scythes of the dead: crescents as thin as a thread at the edge, with fine threads behind it.
// Drawn on a flat ring: UV.x goes around it, UV.y from the inner rim to the outer.
// INSTANCE_CUSTOM: a number of its own, its delay, how much of the ring it crosses, and how long it lasts (seconds).

uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap;
uniform float age = 0.0;
uniform float wait = 0.5;
uniform float power = 1.0;
uniform vec3 violet : source_color = vec3(0.50, 0.18, 0.95);
uniform vec3 pale : source_color = vec3(0.95, 0.86, 1.0);

varying flat vec4 own;

void vertex() {
	own = INSTANCE_CUSTOM;
	float t = (age - wait - own.y) / own.w;
	// It opens while it runs.
	VERTEX *= t > 0.0 && t < 1.0 ? mix(0.82, 1.06, 1.0 - pow(1.0 - t, 3.0)) : 0.0;
}

void fragment() {
	float t = clamp((age - wait - own.y) / own.w, 0.0, 1.0);
	float head = own.z * (1.0 - pow(1.0 - clamp(t / 0.40, 0.0, 1.0), 2.4));
	float tail = own.z * smoothstep(0.18, 1.0, t) * 0.95;
	float along = (UV.x - tail) / max(head - tail, 0.01);
	if (along < 0.0 || along > 1.0) {
		discard;
	}
	float blade = pow(along, 1.25) * smoothstep(0.0, 0.22, 1.0 - along);
	float depth = (0.96 - UV.y) / max(0.9 * blade, 0.02);
	float inside = smoothstep(-0.02, 0.03, depth) * (1.0 - smoothstep(0.5, 1.0, depth));
	// Never thinner than what the screen can show.
	float pixel = fwidth(UV.y);
	float line = 1.0 - smoothstep(0.018 * blade + pixel * 0.5, 0.050 * blade + pixel * 1.5, abs(0.955 - UV.y));
	float threads = texture(noise_map, vec2(UV.x * 0.9 + own.x * 7.0 - t * 0.12, UV.y * 5.0 + own.x * 3.0)).r;
	float fine = texture(noise_map, vec2(UV.x * 1.7 - own.x * 5.0, UV.y * 13.0)).r;
	float thread = smoothstep(0.50, 0.72, threads * 0.55 + fine * 0.45);
	float gone = 1.0 - smoothstep(0.45, 1.0, t + (1.0 - threads) * 0.25);
	float halo = pow(clamp(1.0 - depth, 0.0, 1.0), 2.5) * inside;
	vec3 light = mix(violet, pale, smoothstep(0.1, 0.6, blade)) * line * blade * 4.2 + mix(violet, pale, 0.45) * thread * inside * (1.0 - depth * 0.7) * 1.25 + violet * halo * 0.55;
	ALBEDO = light * gone * power;
	// The body takes the light away, so that the thread is seen over a clear floor too.
	ALPHA = clamp((inside * 0.38 * (1.0 - clamp(depth, 0.0, 1.0)) + line * blade * 0.8) * gone, 0.0, 0.9);
}
