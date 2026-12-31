// The mountains around the open world: the grass and the woods of the valley where the ground is gentle, bare rock in layers where it is steep.
// Nobody walks there. world_mountain uses the fog of the scene, like the valley that it touches; world_range has a haze of its own, which
// parts the ranges from each other where the fog would make them one.
#include "field.gdshaderinc"

uniform sampler2D rock_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_b : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 place;
varying vec3 up;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - field_at;
#ifdef OPENS_TO_THE_CROWN
	// a wide pass between the far ranges, seen from the valley, where the heart of the Fracture of the Crown stands low in the sky (fracture_heart in field_sky)
	float aside = degrees(acos(clamp(dot(normalize(place.xz - vec2(0.0, 560.0)), normalize(vec2(-0.2535, 0.9462))), -1.0, 1.0)));
	float sinks = mix(0.40, 1.0, smoothstep(16.0, 48.0, aside));
	VERTEX.y -= max(place.y, 0.0) * (1.0 - sinks) / length(MODEL_MATRIX[1].xyz);
	place.y = min(place.y, place.y * sinks);
#endif
	up = NORMAL;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, -1.0);
}

vec4 from_the_sides(sampler2D image, vec3 q, float often) {
	return texture(image, place.zy * vec2(often, -often)) * q.x + texture(image, place.xz * often) * q.y + texture(image, place.xy * vec2(often, -often)) * q.z;
}

vec3 mountain(float away, out float bare, out vec4 more) {
	vec2 p = place.xz;
	vec3 lay = normalize(up);
	vec3 q = pow(abs(lay), vec3(4.0));
	q /= q.x + q.y + q.z;
	float tuft = field_noise(p * 0.55) * 0.5 + field_noise(p * 0.11) * 0.5;
	// the image twice, near and far apart, so that its repetition is not seen
	vec4 rock = mix(from_the_sides(rock_a, q, 0.075), from_the_sides(rock_a, q, 0.013), 0.55);
	more = from_the_sides(rock_b, q, 0.03);
	float bands = field_noise(vec2(place.y * 0.035 + field_noise(p * 0.006) * 6.0, 3.0));
	vec3 cliff = rock.rgb * mix(0.78, 1.05, bands) * vec3(0.80, 0.84, 0.88);
	vec3 grass = field_grass(p) * mix(0.75, 1.15, tuft);
	// woods seen as patches, never above the line where trees live
	float wood = smoothstep(0.44, 0.58, field_noise(p * 0.0105 + 31.0) * 0.65 + field_noise(p * 0.043) * 0.35) * smoothstep(260.0, 150.0, place.y + tuft * 60.0);
	grass = mix(grass, vec3(0.020, 0.032, 0.016) * (0.6 + 0.8 * tuft), wood * 0.85);
	// high up nothing grows: broken stone
	grass = mix(grass, rock.rgb * vec3(0.70, 0.70, 0.68), smoothstep(170.0, 330.0, place.y + (tuft - 0.5) * 120.0));
	bare = smoothstep(0.88, 0.72, lay.y + (tuft - 0.5) * 0.14 + (rock.a - 0.5) * 0.12);
	return mix(grass, cliff, bare) * mix(1.0, 0.55, field_wet);
}
