// The light on the edge of the body, so that who wears dark comes off a dark ground. It belongs to the characters only: no lamp makes it,
// and the stage does not get it. It comes from above and a little from the left of the lens, whatever way the camera turns, and what is
// under the arms or in a gap stays dark.

// Color and strength. Black turns it off.
global uniform vec3 rim_light;

vec3 rim(vec3 normal, vec3 tangent, vec3 binormal, vec3 view, vec3 bend, float depth, vec3 albedo, float metal, float rough, float open) {
	if (rim_light.r + rim_light.g + rim_light.b <= 0.0) {
		return vec3(0.0);
	}
	vec2 tilt = (bend.xy * 2.0 - 1.0) * 0.6;
	vec3 n = normalize(normal + tangent * tilt.x - binormal * tilt.y);
	// From far the edge has few pixels: it gets wider.
	float edge = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), mix(3.6, 2.0, smoothstep(3.0, 12.0, depth)));
	float side = smoothstep(-0.15, 0.85, n.y * 0.85 - n.x * 0.45);
	// Metal gives it back in its own color; cloth and skin only drink part of it.
	vec3 tint = mix(vec3(0.10) + albedo * 0.9, vec3(0.16) + albedo * 1.3, metal);
	vec3 light = rim_light * tint * edge * side * open * open * mix(1.25, 0.70, rough) * mix(1.0, 1.6, smoothstep(5.0, 12.0, depth));
	// A whole fold seen from the side does not burn out, and pale cloth less than anything.
	float peak = max(light.r, max(light.g, light.b));
	return light / (1.0 + peak * mix(3.0, 0.5, metal));
}
