shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_front, shadows_disabled, fog_disabled;
// The air around the hot arms and weapon: the same way of the light as in might_glow, seen only outside of the body.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0, 0.95, 0.86);
uniform float heat = 1.0;
/// How far the light has come. The crest runs there.
uniform float front = 3.0;
uniform float crest = 0.0;
uniform float power = 1.0;
/// Length of the weapon from the grip, or zero for the arms.
uniform float reach = 0.0;
/// Only for the arms: the elbow and the hand, in the space of the body.
uniform vec3 elbow_l;
uniform vec3 hand_l;
uniform vec3 elbow_r;
uniform vec3 hand_r;

varying float way;
varying float seen;
varying vec3 place;

// x: how far along the arm. y: how much it belongs to it.
vec2 along_arm(vec3 p, vec3 a, vec3 b) {
	vec3 d = b - a;
	float t = dot(p - a, d) / max(dot(d, d), 0.0001);
	float off = distance(p, a + d * clamp(t, 0.0, 1.6));
	return vec2(t, smoothstep(0.20, 0.13, off) * smoothstep(-0.30, 0.15, t));
}

void vertex() {
	if (reach > 0.0) {
		way = 1.0 + length(VERTEX) / reach;
		seen = 1.0;
	} else {
		vec2 l = along_arm(VERTEX, elbow_l, hand_l);
		vec2 r = along_arm(VERTEX, elbow_r, hand_r);
		vec2 near = l.y > r.y ? l : r;
		way = clamp(near.x, 0.0, 1.0);
		seen = near.y;
	}
	place = VERTEX;
	VERTEX += NORMAL * mix(0.045, 0.06, step(0.001, reach));
}

void fragment() {
	float inside = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.6);
	float lit = smoothstep(front, front - 0.25, way) * seen;
	float at = (way - front) / 0.2;
	float wave = exp(-at * at) * crest * seen;
	float light = inside * (lit * heat * mix(0.08, 0.36, clamp(way, 0.0, 1.0)) + wave * 0.7);
	ALBEDO = tint * light * power;
}
