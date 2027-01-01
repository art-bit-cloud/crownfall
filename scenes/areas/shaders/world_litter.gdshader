shader_type spatial;
render_mode cull_disabled;
// Small stones, dry leaves and twigs on the ground of the open world. The colour is in the mesh; alpha says how much moss it may take.
#include "field.gdshaderinc"

varying vec3 place;
varying vec3 up;
varying float tone;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - field_at;
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tone = mix(0.72, 1.18, field_hash(MODEL_MATRIX[3].xz * 1.7 + 3.0));
}

void fragment() {
	float spot = field_noise(place.xz * 23.0 + place.y * 17.0);
	vec3 color = COLOR.rgb * tone * mix(0.78, 1.18, spot);
	color = mix(color, vec3(0.050, 0.068, 0.020), COLOR.a * smoothstep(0.55, 0.85, up.y * 0.6 + field_noise(place.xz * 3.1) * 0.55));
	ALBEDO = color * field_clouds(place.xz) * mix(1.0, 0.55, field_wet);
	ROUGHNESS = mix(0.90, 0.55, field_wet);
	SPECULAR = 0.22;
}
