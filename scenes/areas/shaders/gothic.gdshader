shader_type spatial;
render_mode unshaded, fog_disabled, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled;

#include "gothic.gdshaderinc"
#include "night.gdshaderinc"

// The night closes in away from the hero: the dark comes first, then everything melts into the same haze as the foot of the sky (sky.gdshader, that is drawn after this sheet).
// 0 leaves it out, as in the lobby.
uniform float night = 0.0;
uniform vec3 haze = vec3(0.012, 0.016, 0.026);
uniform vec2 dark_reach = vec2(12.0, 40.0);
uniform vec2 haze_reach = vec2(24.0, 50.0);
uniform float dark_left = 0.62;
// How much the clouds that pass in front of the moon darken the ground, in slow stains.
uniform float clouds = 0.34;

vec3 close_in(vec3 color, vec2 uv, float depth, mat4 from_clip, mat4 from_view) {
	vec4 seen = from_clip * vec4(uv * 2.0 - 1.0, depth, 1.0);
	vec3 at = seen.xyz / seen.w;
	vec3 place = (from_view * vec4(at, 1.0)).xyz;
	float away = distance(place, hero_place);
	float high = max(color.r, max(color.g, color.b));
	// What a fire lights stays in sight from farther.
	float warm = smoothstep(0.25, 0.65, (color.r - color.b) / max(high, 0.001)) * (1.0 - smoothstep(26.0, 54.0, away));
	vec2 sky_way = place.xz * 0.075 + vec2(TIME * 0.020, TIME * 0.013);
	float cloud = smoothstep(0.34, 0.66, night_noise(sky_way) * 0.7 + night_noise(sky_way * 2.7 + 5.0) * 0.3);
	// Never where the hero stands, nor over a fire.
	color *= 1.0 - clouds * (1.0 - cloud) * (1.0 - warm) * smoothstep(1.5, 5.0, away);
	float dark = smoothstep(dark_reach.x, dark_reach.y, away) * (1.0 - 0.75 * warm);
	return mix(color * mix(1.0, dark_left, dark), haze,
			max(smoothstep(haze_reach.x, haze_reach.y, away) * (1.0 - 0.6 * warm), smoothstep(haze_reach.y - 4.0, haze_reach.y + 16.0, away)));
}

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	vec3 color = textureLod(screen, SCREEN_UV, 0.0).rgb;
	float depth = textureLod(depth_map, SCREEN_UV, 0.0).r;
	// The sky is a painting that is already right.
	vec3 done = depth <= 0.000001 ? color : gothic(color);
	if (night > 0.0 && depth > 0.000001) {
		done = mix(done, close_in(done, SCREEN_UV, depth, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX), night);
	}
	done *= finish_edges(SCREEN_UV);
	done += done * speck(FRAGCOORD.xy, TIME) * grain * 6.0;
	ALBEDO = mix(color, done, strength);
}
