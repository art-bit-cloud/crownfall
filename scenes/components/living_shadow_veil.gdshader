shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
// The smoke that leaves the living shadow: the same body a little bigger, licking upwards and open at the eyes.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float reach = 0.05;
uniform float speed = 0.5;
uniform float strength = 0.9;
instance uniform float dissolve : hint_range(0.0, 1.0) = 0.0;

varying vec3 place;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - NODE_POSITION_WORLD;
	float push = textureLod(noise, vec2(at.x + at.z, at.y) * 0.5 - vec2(0.0, TIME * speed * 0.5), 2.0).r;
	VERTEX += NORMAL * reach * (0.25 + push * 1.3);
	place = at;
}

void fragment() {
	vec2 way = vec2(place.x + place.z * 0.8, place.y * 0.55);
	float lick = texture(noise, way * 1.1 - vec2(0.0, TIME * speed)).r * 0.6 + texture(noise, way * 2.7 - vec2(0.4, TIME * speed * 1.7)).r * 0.4;
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	// Nothing at the very edge, so that it has no outline, and nothing in front of who looks: the eyes stay open.
	float ring = smoothstep(0.02, 0.35, facing) * (1.0 - smoothstep(0.55, 0.95, facing));
	ALBEDO = vec3(0.004, 0.004, 0.007);
	ALPHA = smoothstep(0.40, 0.62, lick) * ring * strength * (1.0 - dissolve);
}
