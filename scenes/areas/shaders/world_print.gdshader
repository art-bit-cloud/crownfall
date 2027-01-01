shader_type spatial;
// The print of a boot in soft ground: pressed in the middle, with a little of the mud pushed to its edge. It closes again after a while.
// Each one says in its custom data when it was made, how deep it is and how long it stays.
render_mode depth_draw_never, shadows_disabled;

global uniform float field_wet;
global uniform float field_pool;
uniform float now = 0.0;

varying flat float deep;
varying flat float own;

void vertex() {
	float age = (now - INSTANCE_CUSTOM.x) / max(INSTANCE_CUSTOM.z, 0.1);
	deep = INSTANCE_CUSTOM.y * (1.0 - smoothstep(0.55, 1.0, age)) * step(0.0, age);
	VERTEX *= step(0.001, deep);
	own = float(INSTANCE_ID) * 3.7;
}

// Below 0 inside: the sole and, after a gap, the heel.
float sole(vec2 p) {
	float front = length((p - vec2(0.0, 0.17)) * vec2(1.0, 0.60)) - 0.155;
	float heel = length((p + vec2(0.0, 0.29)) * vec2(1.0, 0.95)) - 0.120;
	return min(front, heel);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(0.62, 1.0);
	// no edge of mud is even
	p += 0.016 * vec2(sin(p.y * 31.0 + own), sin(p.x * 37.0 + own * 1.7)) + 0.007 * sin(p.yx * 83.0 + own);
	float far = sole(p);
	float lumps = 0.55 + 0.45 * sin(p.x * 26.0 + own) * sin(p.y * 21.0 - own * 2.0);
	float inside = smoothstep(0.018, -0.030, far);
	float rim = smoothstep(0.075, 0.020, far) * (1.0 - inside);
	vec2 slope = vec2(sole(p + vec2(0.01, 0.0)) - far, sole(p + vec2(0.0, 0.01)) - far) / 0.01;
	float wall = smoothstep(0.05, 0.0, abs(far - 0.005));
	NORMAL = normalize(NORMAL - (TANGENT * slope.x + BINORMAL * slope.y) * wall * 1.5 * deep);
	ALBEDO = mix(vec3(0.066, 0.050, 0.036), vec3(0.020, 0.015, 0.011), inside);
	// water gathers in it
	float water = inside * smoothstep(0.35, 0.8, max(field_pool, field_wet * 0.7));
	ROUGHNESS = mix(mix(0.85, 0.5, field_wet), 0.08, water);
	SPECULAR = mix(0.25, 0.7, water);
	ALPHA = (inside * 0.88 + rim * 0.60 * lumps) * deep;
}
