shader_type spatial;
// The giant mirrors of the lake: the frame as it was made, and the glass (the flat middle) that shows the night.
render_mode cull_disabled;
uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_map : filter_linear_mipmap_anisotropic;
varying float seed;
varying vec3 own;
varying vec3 flat_out;
void vertex() {
	own = VERTEX;
	flat_out = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	seed = fract(MODEL_MATRIX[3].x * 0.13 + MODEL_MATRIX[3].z * 0.29);
}
void fragment() {
	vec3 color = texture(color_map, UV).rgb;
	vec3 orm = texture(orm_map, UV).rgb;
	float light = dot(color, vec3(0.33));
	float glass = step(abs(own.x), 0.176) * step(0.085, own.y) * step(own.y, 0.90) * step(abs(own.z + 0.006), 0.010) * (1.0 - smoothstep(0.10, 0.22, light));
	ALBEDO = mix(color * 1.3, vec3(0.62, 0.70, 0.82) * (0.55 + light * 4.0), glass);
	METALLIC = mix(orm.b, 1.0, glass);
	ROUGHNESS = mix(orm.g, 0.07, glass);
	NORMAL_MAP = mix(texture(normal_map, UV).rgb, vec3(0.5, 0.5, 1.0), glass);
	NORMAL = normalize(mix(NORMAL, dot(flat_out, VIEW) < 0.0 ? -flat_out : flat_out, glass));
	vec3 seen = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float band = smoothstep(0.10, 0.0, abs(fract(seen.x * 0.6 + seen.y * 0.4 + seed) - 0.5));
	EMISSION = vec3(0.10, 0.13, 0.18) * glass * (0.35 + band * 1.6);
}
