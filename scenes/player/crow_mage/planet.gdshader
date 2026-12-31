shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_back;
// A small world with its own sun, so that it is round in any light of the game. It is born out of the dark and burns ahead when it falls.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 low = vec3(0.10, 0.07, 0.10);
uniform vec3 high = vec3(0.50, 0.40, 0.42);
uniform vec3 rim = vec3(0.42, 0.10, 1.0);
/// The light inside the cracks. Black has none.
uniform vec3 cracks = vec3(0.0);
/// From 0, a rock, to 1, bands of gas.
uniform float bands = 0.0;
uniform float there = 1.0;
/// How much it burns, and to where it falls, in the world.
uniform float heat = 0.0;
uniform vec3 way = vec3(0.0, -1.0, 0.0);
uniform float power = 1.0;
varying vec3 spot;
varying vec3 out_way;

float cloud(vec3 p) {
	vec3 w = pow(abs(spot), vec3(4.0));
	w /= w.x + w.y + w.z;
	return texture(noise, p.yz).r * w.x + texture(noise, p.xz).r * w.y + texture(noise, p.xy).r * w.z;
}

void vertex() {
	spot = normalize(VERTEX);
	out_way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float rough = cloud(spot * 0.55);
	float fine = cloud(spot * 1.6 + 0.37);
	if (fine * 0.6 + rough * 0.4 > there * 1.1 + 0.02) {
		discard;
	}
	float band = texture(noise, vec2(0.31 + rough * 0.05, spot.y * 0.55 + rough * 0.06)).r;
	float tone = smoothstep(0.30, 0.70, mix(rough * 0.65 + fine * 0.35, band, bands));
	vec3 color = mix(low, high, tone);
	// Holes with a lit edge, only in the rocks.
	float hole = cloud(spot * 0.95 + 0.7);
	color *= mix(1.0, 0.55 + 0.75 * smoothstep(0.30, 0.42, hole), 1.0 - bands);
	vec3 out_dir = normalize(out_way);
	float day = pow(clamp(dot(out_dir, normalize(vec3(0.45, 0.70, 0.55))) * 0.55 + 0.45, 0.0, 1.0), 1.7);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	float vein = smoothstep(0.055, 0.0, abs(rough - 0.5)) + smoothstep(0.035, 0.0, abs(fine - 0.5)) * 0.5;
	float birth = smoothstep(there * 1.1 - 0.10, there * 1.1 + 0.02, fine * 0.6 + rough * 0.4) * step(there, 0.985);
	float front = clamp(dot(out_dir, way) * 0.75 + 0.45 + (fine - 0.5) * 0.7, 0.0, 1.0) * heat;
	ALBEDO = color * day * 1.25 + rim * edge * 1.5 + cracks * vein * 2.4 + vec3(1.0, 0.20, 0.10) * birth * 3.0 + mix(vec3(1.0, 0.16, 0.05), vec3(1.0, 0.72, 0.34), front) * front * 2.6;
	ALBEDO *= mix(0.8, 1.0, power);
}
