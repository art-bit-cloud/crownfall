shader_type spatial;
// Old bone of the field (art/bone_bits.py), with the green of the necromancer in its broken ends while it is held up.
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform float held = 0.0;

varying vec3 own;
varying vec3 side;

void vertex() {
	own = VERTEX * 6.0;
	side = abs(NORMAL);
}

void fragment() {
	vec3 share = side / (side.x + side.y + side.z);
	vec3 stone = texture(grain, own.yz).rgb * share.x + texture(grain, own.xz).rgb * share.y + texture(grain, own.xy).rgb * share.z;
	float worn = clamp(dot(stone, vec3(0.33)) / 0.105, 0.25, 1.9);
	vec3 bone = mix(vec3(0.085, 0.060, 0.036), vec3(0.33, 0.28, 0.20), smoothstep(0.35, 1.25, worn));
	ALBEDO = bone * mix(1.0, 0.22, COLOR.r);
	ROUGHNESS = mix(0.62, 0.9, smoothstep(1.2, 0.4, worn));
	SPECULAR = 0.35;
	EMISSION = vec3(0.10, 0.85, 0.32) * held * (COLOR.r * 0.8 + smoothstep(0.55, 0.30, worn) * 0.30);
}
