shader_type spatial;
render_mode depth_draw_never, cull_disabled, shadows_disabled, blend_mix, diffuse_burley, specular_disabled;
// Dust with body: each puff has a round side that takes the light of the place and of the blow, and is eaten by noise as it leaves.
// INSTANCE_CUSTOM: two numbers of its own, the kind (0 pulled to the middle, 1 thrown out along the floor, 2 column), and its delay.

uniform sampler2D puff : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 heart;
uniform float radius = 6.0;
uniform float age = 0.0;
uniform float wait = 0.5;
uniform vec3 tint : source_color = vec3(0.50, 0.44, 0.36);
uniform vec3 gold : source_color = vec3(1.0, 0.62, 0.24);
// How much of a puff the noise leaves alone.
uniform float whole = 0.0;

varying float life;
varying float solid;
varying float lit;
varying vec2 seed;
varying vec3 to_heart;
varying float depth_here;
varying vec2 spin;

void vertex() {
	float a = INSTANCE_CUSTOM.x;
	float b = INSTANCE_CUSTOM.y;
	seed = vec2(a, b);
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 out_way = normalize(vec3(at.x - heart.x, 0.0, at.z - heart.z) + vec3(0.0001));
	float size = length(MODEL_MATRIX[0].xyz);
	float t = age - wait;
	if (INSTANCE_CUSTOM.z < 0.5) {
		float begins = INSTANCE_CUSTOM.w * wait * 0.6;
		life = (age - begins) / (wait - begins + 0.05);
		float s = clamp(life, 0.0, 1.0);
		vec3 side = cross(out_way, vec3(0.0, 1.0, 0.0));
		at = heart + out_way * mix(radius * (0.45 + 0.35 * a), 0.5, s * s) + side * sin(s * 2.4) * 0.9 + vec3(0.0, 0.18 + 0.9 * s * s * b, 0.0);
		size *= mix(0.55, 0.35, s);
		solid = 0.55 * smoothstep(0.0, 0.3, s) * smoothstep(1.0, 0.8, s);
		lit = s * 0.25;
	} else if (INSTANCE_CUSTOM.z < 1.5) {
		t -= INSTANCE_CUSTOM.w * 0.05;
		life = t / (1.5 + 0.9 * a);
		float run = 1.0 - exp(-max(t, 0.0) * (3.4 + 1.2 * b));
		at = heart + out_way * mix(0.7, radius * (0.72 + 0.34 * a), run) + vec3(0.0, 0.25 + (0.55 * b + 0.1) * run + 0.28 * max(t, 0.0) * b, 0.0);
		size *= mix(0.45, 1.25, run) + 0.25 * max(t, 0.0);
		solid = 1.0 * smoothstep(0.0, 0.05, life);
		lit = exp(-max(t, 0.0) * 3.4);
	} else {
		life = t / (1.1 + 0.8 * a);
		float run = 1.0 - exp(-max(t, 0.0) * 4.5);
		at = heart + out_way * (0.3 + 1.0 * a * run) + vec3(0.0, 0.3 + run * (0.8 + 2.2 * b), 0.0);
		size *= mix(0.4, 1.0, run);
		solid = 0.75 * smoothstep(0.0, 0.05, life);
		lit = exp(-max(t, 0.0) * 4.2);
	}
	float shown = life > 0.0 && life < 1.0 ? 1.0 : 0.0;
	float roll = a * TAU + (b - 0.5) * age * 1.1;
	spin = vec2(sin(roll), cos(roll));
	vec3 right = INV_VIEW_MATRIX[0].xyz * spin.y + INV_VIEW_MATRIX[1].xyz * spin.x;
	vec3 up = INV_VIEW_MATRIX[1].xyz * spin.y - INV_VIEW_MATRIX[0].xyz * spin.x;
	vec3 world = at + (right * VERTEX.x + up * VERTEX.y) * size * shown;
	to_heart = (VIEW_MATRIX * vec4(heart + vec3(0.0, 0.5, 0.0) - at, 0.0)).xyz;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	depth_here = -(VIEW_MATRIX * vec4(world, 1.0)).z;
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = dot(q, q);
	float shape = texture(puff, UV).a;
	float n = texture(noise_map, UV * 0.55 + seed * 3.0 + vec2(0.0, life * 0.12)).r;
	float fine = texture(noise_map, UV * 1.3 - seed * 5.0).r;
	float body = smoothstep(0.0, 0.75, shape) * smoothstep(1.0, 0.35, r);
	// It thins as a whole while the noise opens soft holes in it.
	float holes = smoothstep(life * 0.80 - 0.15, life * 0.80 + 0.55, n * 0.7 + fine * 0.3 + 0.20);
	float eaten = mix(1.0, holes, smoothstep(0.0, 0.25, life) * (1.0 - whole)) * (1.0 - smoothstep(0.55, 1.0, life));
	// A ball with lumps, in the directions of the eye.
	vec2 lump = q + (vec2(n, fine) - 0.5) * 0.9;
	lump = vec2(lump.x * spin.y + lump.y * spin.x, -(lump.y * spin.y - lump.x * spin.x));
	vec3 ball = normalize(vec3(lump, sqrt(max(1.0 - dot(lump, lump), 0.08))));
	NORMAL = ball;
	float warm = clamp(dot(ball, normalize(to_heart)) * 0.6 + 0.4, 0.0, 1.0);
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_texture, SCREEN_UV).r, 1.0);
	float near = clamp((-behind.z / behind.w - depth_here) / 0.6, 0.0, 1.0) * smoothstep(0.6, 2.2, depth_here);
	ALBEDO = tint * mix(0.62, 1.1, fine);
	EMISSION = gold * warm * warm * lit * 1.1;
	ROUGHNESS = 1.0;
	ALPHA = body * eaten * solid * near * (1.0 - whole * (0.7 + 0.6 * clamp(life, 0.0, 1.0)));
}
