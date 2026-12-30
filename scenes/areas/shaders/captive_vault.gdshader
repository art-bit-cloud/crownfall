shader_type spatial;
// The hollow under the court: black rock that takes a little of the light of the ground, and the hole that the crown made in the roof, with the true night in it.
render_mode unshaded, cull_front, shadows_disabled, fog_disabled, depth_draw_never;

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 hole = vec3(-0.35, 0.80, -0.48);
uniform float hole_size = 1.15;
uniform vec3 rock = vec3(0.010, 0.009, 0.018);
uniform vec3 below = vec3(0.040, 0.022, 0.095);
uniform vec3 night : source_color = vec3(0.16, 0.24, 0.42);

varying vec3 way;

void vertex() {
	way = VERTEX;
}

void fragment() {
	vec3 d = normalize(way);
	vec3 w = pow(abs(d), vec3(4.0));
	w /= w.x + w.y + w.z;
	float big = texture(noise, d.zy * 0.7).r * w.x + texture(noise, d.xz * 0.7).r * w.y + texture(noise, d.xy * 0.7).r * w.z;
	float fine = texture(noise, d.zy * 2.7).r * w.x + texture(noise, d.xz * 2.7).r * w.y + texture(noise, d.xy * 2.7).r * w.z;
	float shape = big * 0.6 + fine * 0.4;
	vec3 color = mix(rock * 0.35, rock, smoothstep(0.35, 0.7, shape)) + below * exp(-max(d.y, 0.0) * 5.0) * smoothstep(0.25, 0.8, shape);
	vec3 to = normalize(hole);
	float off = acos(clamp(dot(d, to), -1.0, 1.0)) + (big - 0.5) * 0.30 + (fine - 0.5) * 0.12;
	float open = smoothstep(hole_size, hole_size - 0.012, off);
	float edge = smoothstep(hole_size + 0.22, hole_size, off) * (1.0 - open);
	vec3 far = mix(night * 0.45, night * 1.3, smoothstep(0.35, 0.75, texture(noise, d.xz * 1.1 + vec2(TIME * 0.0012, 0.0)).r));
	float star = pow(max(1.0 - length(fract(d.xz / max(d.y, 0.2) * 26.0) - 0.5) * 7.0, 0.0), 2.0) * step(0.93, fract(sin(dot(floor(d.xz / max(d.y, 0.2) * 26.0), vec2(12.9898, 78.233))) * 43758.5453));
	far = far * 0.45 + vec3(0.8, 0.9, 1.0) * star * 0.8;
	color += night * edge * edge * 0.30 * (0.3 + shape);
	ALBEDO = mix(color, far, open);
}
