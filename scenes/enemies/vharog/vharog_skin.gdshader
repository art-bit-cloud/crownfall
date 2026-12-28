shader_type spatial;
render_mode cull_disabled;
// The two bodies of Vharog. The lights are only where the mask says: red for the eyes, green for the bag of the throat.

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D rough_map : filter_linear_mipmap;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D lights_map : filter_linear_mipmap;
uniform vec3 eye_color : source_color = vec3(0.62, 1.0, 0.16);
uniform vec3 throat_color : source_color = vec3(0.36, 0.95, 0.10);
uniform float eye_power = 1.6;
uniform float throat_power = 0.0;
// 1 with the lids down
uniform float blink = 0.0;
uniform float wet = 0.0;

void fragment() {
	vec3 paint = texture(albedo_map, UV).rgb;
	vec3 surface = texture(rough_map, UV).rgb;
	vec2 lights = texture(lights_map, UV).rg;
	float eyes = lights.r * (1.0 - blink);
	ALBEDO = paint * (1.0 - 0.75 * lights.r * blink);
	ROUGHNESS = clamp(surface.g * (1.0 - 0.35 * wet) , 0.16, 1.0);
	METALLIC = surface.b;
	NORMAL_MAP = texture(normal_map, UV).rgb;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
		ALBEDO *= 0.6;
	}
	EMISSION = eye_color * eyes * eye_power + throat_color * lights.g * throat_power * (0.35 + 0.65 * dot(paint, vec3(0.33)) * 2.0);
}
