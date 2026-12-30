shader_type spatial;
// Old black iron of the lock of the sky, and the bones that hold it. The vertices say what each part is:
// red: tone, green: worn gold, blue: signs that shine from inside, alpha: 0 is bone, 1 is iron.
render_mode cull_back;

#include "night.gdshaderinc"

uniform vec3 glow : source_color = vec3(0.36, 0.20, 1.0);
uniform float glow_power = 1.6;
uniform float beat = 1.0;

varying vec3 own;
varying vec3 side;
varying vec4 kind;

void vertex() {
	own = VERTEX;
	kind = COLOR;
	side = NORMAL;
}

float rub(vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(3.0));
	w /= w.x + w.y + w.z;
	return night_noise(p.zy) * w.x + night_noise(p.xz) * w.y + night_noise(p.xy) * w.z;
}

void fragment() {
	float big = rub(own * 1.9, side);
	float fine = rub(own * 13.0 + 5.0, side) * 0.6 + rub(own * 37.0, side) * 0.4;
	float iron = kind.a;
	float gold = kind.g * smoothstep(0.24, 0.50, big * 0.45 + fine * 0.55);
	vec3 metal = mix(vec3(0.055, 0.056, 0.070), vec3(0.115, 0.108, 0.115), fine) * mix(0.7, 1.25, big);
	metal = mix(metal, vec3(0.135, 0.070, 0.042), smoothstep(0.60, 0.85, big * 0.6 + fine * 0.4) * 0.6);
	metal = mix(metal, vec3(0.62, 0.40, 0.15) * (0.65 + 0.5 * fine), gold);
	// long grooves and dark pores on the bone
	float groove = night_noise(vec2(atan(side.z, side.x) * 7.0, own.y * 0.7)) * 0.6 + fine * 0.4;
	vec3 bone = mix(vec3(0.045, 0.040, 0.040), vec3(0.300, 0.265, 0.215), smoothstep(0.25, 0.85, groove)) * mix(0.55, 1.15, big);
	ALBEDO = mix(bone, metal, iron) * kind.r;
	// grooves and pits are felt by the light too
	float high = mix(groove * 0.030, fine * 0.006 + big * 0.012, iron);
	vec3 across = dFdx(VERTEX);
	vec3 down = dFdy(VERTEX);
	vec3 a = cross(down, NORMAL);
	vec3 b = cross(NORMAL, across);
	float turn = dot(across, a);
	vec3 pull = sign(turn) * (dFdx(high) * a + dFdy(high) * b);
	NORMAL = normalize(abs(turn) * NORMAL - pull * smoothstep(30.0, 8.0, length(VERTEX)));
	METALLIC = iron * mix(0.62, 0.92, gold);
	ROUGHNESS = mix(mix(0.62, 0.86, fine), mix(0.36, 0.62, fine) - gold * 0.10, iron);
	SPECULAR = 0.45;
	EMISSION = glow * kind.b * glow_power * (0.8 + 0.2 * sin(TIME * 1.1 + own.x * 0.8 + own.z * 0.6)) * beat;
}
