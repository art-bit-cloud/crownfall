shader_type spatial;
// The ground tears open under whoever rises: a black ragged hole, cold light in the cracks around it, and it closes again.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

const float CRACKS = 11.0;

uniform vec3 tint = vec3(0.10, 0.85, 0.62);
uniform float power = 1.0;
// 0 is the first instant, 1 is gone.
uniform float progress = 0.0;
uniform float luck = 0.0;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;

float hash(float n) {
	return fract(sin(n * 91.7 + luck * 13.1) * 43758.5453);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0);
	float r = length(p);
	vec2 way = p / max(r, 0.001);
	float angle = atan(p.y, p.x);
	float opens = 1.0 - pow(1.0 - clamp(progress / 0.16, 0.0, 1.0), 3.0);
	float closes = smoothstep(0.50, 0.92, progress);
	float light = opens * (1.0 - smoothstep(0.45, 0.85, progress));
	// Torn edge: big bites and small teeth.
	float bites = textureLod(noise, way * 0.05 + luck, 4.0).r - 0.5;
	float teeth = textureLod(noise, p * 0.55 + luck, 2.0).r - 0.5;
	float edge = 0.44 * opens * (1.0 - closes) * (1.0 + bites * 0.6 + teeth * 0.30);
	float d = r - edge;
	// Without the teeth, for what is far from the edge.
	float calm = r - 0.44 * opens * (1.0 - closes);
	float hole = 1.0 - smoothstep(-0.015, 0.012, d);
	// Cracks that run outwards, each with its own length, thinner to the end.
	float crack = 0.0;
	float bleed = 0.0;
	float bend = (textureLod(noise, p * 0.22 + luck, 2.5).r - 0.5) * 0.55 * r;
	for (float i = 0.0; i < CRACKS; i++) {
		float to = (i + hash(i) * 0.8) / CRACKS * TAU;
		float turn = mod(angle + bend - to + PI, TAU) - PI;
		float reach = mix(0.55, 0.96, hash(i + 40.0)) * opens;
		float left = clamp((reach - r) / 0.45, 0.0, 1.0);
		float off = abs(turn) * r;
		float wide = 0.024 * left;
		crack = max(crack, (1.0 - smoothstep(wide * 0.6, wide + 0.004, off)) * step(0.001, left));
		bleed = max(bleed, exp(-off * 26.0) * left);
	}
	crack *= 1.0 - hole;
	float mist = textureLod(noise, p * 0.25 + vec2(progress * 0.12, luck), 2.5).r;
	float rim = exp(-abs(d) * 48.0) * step(0.02, edge);
	float deep = hole * smoothstep(-0.05, -0.40, calm) * mist * mist * 0.10;
	float around = (1.0 - hole) * exp(-max(calm, 0.0) * 7.0) * mist * mist * 0.12;
	float glow = rim * (0.10 + 0.75 * mist * mist) + crack * 0.50 + bleed * 0.07 * (1.0 - hole) + deep + around;
	float dark = max(max(hole * 0.97, crack * 0.9), exp(-max(calm, 0.0) * 7.0) * 0.6 * opens);
	float stays = 1.0 - smoothstep(0.80, 1.0, progress);
	float inside = 1.0 - smoothstep(0.85, 1.0, r);
	ALBEDO = (tint + vec3(0.25) * rim * mist) * glow * light * power * inside;
	ALPHA = dark * stays * inside * step(0.001, opens);
}
