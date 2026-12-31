shader_type spatial;
// Land drowned in wax: smooth skins that ran down over each other, a road of old stone, and rivers that have not set yet.
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// The place of the terrace in the world.
uniform vec2 middle = vec2(0.0);
varying vec3 where;
varying vec3 facing;
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1137)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	where = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(middle.x, 0.0, middle.y);
	facing = NORMAL;
}
void fragment() {
	float steep = 1.0 - clamp(facing.y, 0.0, 1.0);
	// Runs of wax: long down the slope, narrow across it.
	float around = atan(where.z, where.x) * 30.0;
	float runs = noise(vec2(around * 1.6, where.y * 0.35)) * 0.6 + noise(vec2(around * 4.7, where.y * 0.8)) * 0.4;
	float skin = noise(where.xz * 0.16) * 0.45 + noise(where.xz * 0.55) * 0.3 + noise(where.xz * 2.3) * 0.25;
	float tone = mix(skin, runs, smoothstep(0.12, 0.5, steep));
	vec3 wax = mix(vec3(0.050, 0.030, 0.026), vec3(0.30, 0.235, 0.17), smoothstep(0.2, 0.8, tone));
	wax = mix(wax, vec3(0.085, 0.022, 0.022), smoothstep(0.62, 0.82, noise(where.xz * 0.05 + 7.0)) * 0.6);
	vec3 rock = texture(stone, where.xz * 0.22).rgb;
	float road = smoothstep(0.35, 0.65, COLOR.g + (rock.r - 0.5) * 0.35);
	vec3 paved = rock * vec3(0.30, 0.25, 0.21);
	float hot = smoothstep(0.45, 0.85, COLOR.r + (noise(where.xz * 0.35 + TIME * 0.02) - 0.5) * 0.5) * (1.0 - road);
	float crust = smoothstep(0.35, 0.62, noise(where.xz * 0.45 + vec2(TIME * 0.05, 0.0)) * 0.6 + noise(where.xz * 1.6 - TIME * 0.03) * 0.4);
	ALBEDO = mix(mix(wax, paved, road), vec3(0.50, 0.20, 0.05), hot);
	ROUGHNESS = mix(mix(0.42, 0.9, road), 0.18, hot);
	SPECULAR = 0.45;
	// Wax lets the light through: a warm breath against the sun.
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = vec3(0.20, 0.075, 0.025) * (1.0 - road) * (0.01 + 0.10 * rim) + vec3(1.15, 0.30, 0.045) * hot * hot * mix(0.10, 0.75, crust);
}
