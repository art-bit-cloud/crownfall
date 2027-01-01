shader_type fog;
// The mist that lies on the ground of the open world: in the hollows, over the stream and under the trees, never the same thickness for long.
// With "shafts", the air also keeps more light where the sun comes through a gap of the clouds. Weather says how much of each.
#include "field.gdshaderinc"

uniform sampler2D life_map : filter_linear, repeat_disable;
uniform vec4 life_rect = vec4(-256.0, 512.0, 512.0, 512.0);
uniform float low = 0.0;
uniform float shafts = 0.0;
uniform vec3 to_sun = vec3(0.0, 1.0, 0.0);
uniform vec3 tint : source_color = vec3(0.86, 0.89, 0.90);

void fog() {
	vec3 at = WORLD_POSITION - field_at;
	vec2 p = at.xz;
	float ground = field_height(p);
	float over = at.y - ground;
	float thin = 0.0;
	if (low > 0.001 && over < 9.0) {
		// lower than what is around it
		float around = (field_height(p + vec2(22.0, 0.0)) + field_height(p - vec2(22.0, 0.0)) + field_height(p + vec2(0.0, 22.0)) + field_height(p - vec2(0.0, 22.0))) * 0.25;
		float hollow = smoothstep(0.1, 2.6, around - ground);
		vec4 life = texture(life_map, (p - life_rect.xy) / life_rect.zw) * smoothstep(514.0, 530.0, p.y);
		float place = clamp(hollow * 0.75 + life.r * 0.75 + life.g * 0.22, 0.0, 1.0);
		float wisps = field_noise(p * 0.055 - (field_sail + FIELD_WAY * TIME * 0.25) * 0.055) * 0.65 + field_noise(vec2(p.x + at.y, p.y - at.y) * 0.19 - FIELD_WAY * TIME * 0.05) * 0.35;
		float tall = mix(0.7, 2.4, place);
		thin = low * place * smoothstep(0.30, 0.72, wisps) * exp(-max(over, 0.0) / tall);
		// who fights stands in clear air
		thin *= mix(0.15, 1.0, smoothstep(3.0, 11.0, distance(WORLD_POSITION, hero_place)));
	}
	if (shafts > 0.001) {
		vec2 through = p - to_sun.xz / max(to_sun.y, 0.15) * max(over, 0.0);
		float open = smoothstep(0.42, 0.62, field_cloud(through));
		thin += shafts * open * smoothstep(34.0, 4.0, over);
	}
	DENSITY = thin;
	ALBEDO = tint;
}
