shader_type spatial;
// Who is not known yet: a shape without inside, with a cold breath on its edges.
render_mode unshaded, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.30, 0.24, 0.50);
varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float smoke = texture(noise, vec2(place.x + place.z, place.y) * 0.21 - vec2(0.0, TIME * 0.05)).r;
	float rim = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 3.0);
	ALBEDO = vec3(0.003, 0.003, 0.005) + tint * rim * smoothstep(0.42, 0.8, smoke) * 0.55;
}
