shader_type spatial;
// A stuffed doll whose head turns apart from the body, as far as it is told, even all the way back.
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(0.80, 0.70, 0.58);
// The middle of the neck, in the space of the model.
uniform vec3 neck = vec3(0.0);
instance uniform float head_turn = 0.0;
instance uniform float head_tilt = 0.0;

void vertex() {
	float share = smoothstep(neck.y - 0.015, neck.y + 0.035, VERTEX.y);
	float a = head_turn * share;
	float b = head_tilt * share;
	mat3 lean = mat3(vec3(cos(b), sin(b), 0.0), vec3(-sin(b), cos(b), 0.0), vec3(0.0, 0.0, 1.0));
	mat3 turn = mat3(vec3(cos(a), 0.0, -sin(a)), vec3(0.0, 1.0, 0.0), vec3(sin(a), 0.0, cos(a)));
	mat3 all = turn * lean;
	VERTEX = neck + all * (VERTEX - neck);
	NORMAL = all * NORMAL;
	TANGENT = all * TANGENT;
	BINORMAL = all * BINORMAL;
}

void fragment() {
	ALBEDO = texture(skin, UV).rgb * tint;
	NORMAL_MAP = texture(bumps, UV).rgb;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
