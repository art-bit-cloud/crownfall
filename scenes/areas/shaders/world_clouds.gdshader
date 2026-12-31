shader_type spatial;
// The clouds that move, over the still picture of the sky. The same clouds throw the shadows on the ground (field_cloud).
// It is one sheet behind everything: the sky is not painted again, and the light that it gives costs nothing more.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled, skip_vertex_transform;
#include "field.gdshaderinc"

uniform float cover = 0.0;
uniform float mist = 0.0;
// 1 when the sky behind has the Fracture of the Crown: the clouds of bad weather let its stain through, as field_sky already does.
uniform float cracked = 0.0;
uniform float power = 1.0;
// The air low in the sky, the same that hides the mountains: in bad weather their tops go into it.
uniform vec3 haze = vec3(0.3);
uniform vec3 to_sun = vec3(0.0, 1.0, 0.0);
uniform vec3 sun_light = vec3(1.0);
// 0: only the large shapes, for weaker cards. 2: all of them.
uniform int detail = 2;
// The light of a bolt over the whole roof, and that of one far away, behind the mountains: where it is and how strong.
uniform float flash = 0.0;
uniform vec3 far_at = vec3(0.0, 0.0, 1.0);
uniform float far_flash = 0.0;
uniform float far_seed = 0.0;

const float HIGH = 420.0;

varying vec3 way;

void vertex() {
	vec4 eye = INV_PROJECTION_MATRIX * vec4(VERTEX.xy * 2.0, 0.5, 1.0);
	way = (INV_VIEW_MATRIX * vec4(eye.xyz / eye.w, 0.0)).xyz;
	POSITION = vec4(VERTEX.xy * 2.0, 0.0000001, 1.0);
}

float heap(vec2 p) {
	float sum = field_cloud(p);
	if (detail > 0) {
		vec2 at = p * 0.031 + field_sail * 0.031 + TIME * vec2(0.020, 0.012);
		float small = field_noise(at) * 0.55 + (detail > 1 ? field_noise(at * 2.6 + 4.0) * 0.29 + field_noise(at * 6.3 - 8.0) * 0.16 : 0.22);
		// round heads above, torn below
		sum = sum * 0.74 + (1.0 - abs(small * 2.0 - 1.0)) * 0.10 + small * 0.16;
	}
	return sum;
}

void fragment() {
	vec3 dir = normalize(way);
	if (dir.y < 0.004) {
		discard;
	}
	vec2 p = CAMERA_POSITION_WORLD.xz - field_at.xz + dir.xz / (dir.y + 0.10) * HIGH;
	float here = heap(p);
	// a cloud where there is little light below it
	float edge = mix(0.455, 0.80, cover);
	float body = smoothstep(edge, edge - mix(0.13, 0.34, cover), here);
	vec3 sun_way = normalize(to_sun);
	float toward = heap(p + sun_way.xz * 46.0);
	float lit = clamp(0.55 + (toward - here) * 3.2, 0.0, 1.0);
	float sunny = max(dot(dir, sun_way), 0.0);
	vec3 bright = mix(vec3(0.62, 0.64, 0.66), sun_light, 0.45) * (0.85 + pow(sunny, 6.0) * 0.9);
	vec3 fair = mix(vec3(0.27, 0.30, 0.34), bright, lit * (1.0 - body * 0.35));
	vec3 foul = mix(vec3(0.070, 0.080, 0.095), vec3(0.34, 0.37, 0.40), smoothstep(0.30, 0.70, here + (lit - 0.5) * 0.20));
	vec3 color = mix(fair, foul, smoothstep(0.15, 0.75, cover)) * power;
	color += vec3(0.62, 0.70, 0.86) * flash * (0.25 + 0.6 * lit);
	float alpha = body * mix(0.62, mix(0.86, 0.42, cracked), cover);

	if (far_flash > 0.001) {
		float side = dot(dir, vec3(far_at.z, 0.0, -far_at.x));
		float ahead = step(0.0, dot(dir.xz, far_at.xz));
		float up = dir.y;
		float glow = exp(-(side * side * 16.0 + up * up * 7.0)) * ahead * (0.35 + 1.1 * smoothstep(0.30, 0.65, here));
		float bend = (field_noise(vec2(up * 42.0, far_seed)) - 0.5) * 0.05 + (field_noise(vec2(up * 170.0, far_seed + 9.0)) - 0.5) * 0.014;
		float line = smoothstep(0.0036, 0.0008, abs(side - bend)) * ahead * smoothstep(0.42, 0.30, up);
		color = mix(color, vec3(0.80, 0.87, 1.0) * 1.6, line * 0.85) + vec3(0.95, 1.08, 1.36) * glow * far_flash;
		alpha = max(alpha, clamp(glow * 0.7 + line, 0.0, 1.0) * far_flash);
	}
	// the air hides what is low in the sky
	float air = smoothstep(0.015, mix(0.13, 0.42, mist), dir.y);
	alpha = clamp(alpha * mix(air, 1.0, clamp(far_flash * 0.6, 0.0, 1.0)), 0.0, 1.0);
	// on the side of the sun the mist is bright, and stands higher
	float bright_side = pow(sunny, 5.0) * mist;
	float veil = max(cover * 0.75, mist) * (1.0 - cracked * 0.35) * smoothstep(0.16 + 0.34 * mist + 0.55 * bright_side + (here - 0.5) * 0.35, 0.03, dir.y) * (1.0 - clamp(far_flash * 0.5, 0.0, 0.5));
	float whole = veil + alpha * (1.0 - veil);
	ALBEDO = mix(color * alpha * (1.0 - veil), (haze + sun_light * bright_side * 0.75) * veil, 0.5) * 2.0 / max(whole, 0.001);
	ALPHA = whole;
}
