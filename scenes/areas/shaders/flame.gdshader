shader_type spatial;
// The fire of a brazier, a torch or a candle: cards that turn to the lens, all in one mesh (see tools/build_props.gd).
// VERTEX: the foot of the card. UV: the corner. UV2: width and height in meters. COLOR: seed, kind (0 fire, 0.2 candle, 0.5 smoke, 1 spark), strength.
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform, fog_disabled;

#include "night.gdshaderinc"
#include "fire.gdshaderinc"

uniform float power = 1.0;
uniform float pace = 1.0;
varying flat vec3 card;
varying flat float seed;

void vertex() {
	float size = length(MODEL_MATRIX[1].xyz);
	vec3 foot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	card = COLOR.rgb;
	seed = fract(COLOR.r * 7.31 + night_hash(MODEL_MATRIX[3].xz)) * 40.0;
	vec3 to_eye = CAMERA_POSITION_WORLD - foot;
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), to_eye));
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec2 wide = UV2 * size;
	if (COLOR.g > 0.75) {
		// a spark: rises, drifts and dies, again and again
		float life = fract(TIME * pace * (0.22 + 0.16 * fract(seed)) + seed);
		vec2 way = vec2(sin(seed * 3.0 + life * 5.0), cos(seed * 5.0 + life * 4.0));
		foot += vec3(way.x * 0.28 * life, life * (1.0 + fract(seed * 1.7)) , way.y * 0.28 * life) * size;
		card.b *= smoothstep(0.0, 0.06, life) * (1.0 - life) * (0.6 + 0.4 * sin(TIME * 23.0 + seed * 9.0));
		up = normalize(cross(normalize(to_eye), right));
	}
	foot += right * (UV.x - 0.5) * wide.x + up * (1.0 - UV.y) * wide.y;
	VERTEX = (VIEW_MATRIX * vec4(foot, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

float cloud(vec2 p) {
	return night_noise(p) * 0.56 + night_noise(p * 2.13 + 7.0) * 0.29 + night_noise(p * 4.37 + 19.0) * 0.15;
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float y = 1.0 - UV.y;
	float t = TIME * pace;
	if (card.g > 0.75) {
		float dot_ = 1.0 - smoothstep(0.1, 1.0, length(vec2(x, y * 2.0 - 1.0)));
		ALBEDO = vec3(2.4, 0.62, 0.08) * dot_ * card.b * power;
		ALPHA = 0.0;
	} else if (card.g > 0.25) {
		x += (cloud(vec2(seed, y * 1.4 - t * 0.35)) - 0.5) * 1.1 * y;
		float puff = cloud(vec2(x * 1.7 + seed, y * 2.0 - t * 0.42));
		float body = (1.0 - smoothstep(0.15, 0.55 + 0.35 * y, abs(x))) * smoothstep(0.0, 0.3, y) * (1.0 - smoothstep(0.45, 1.0, y));
		float thick = body * smoothstep(0.34, 0.75, puff) * card.b;
		ALBEDO = mix(vec3(0.060, 0.022, 0.008), vec3(0.012, 0.012, 0.014), smoothstep(0.0, 0.6, y)) * thick;
		ALPHA = thick;
	} else if (card.g > 0.1) {
		// a candle: one drop that leans and breathes, blue at the wick
		x += (cloud(vec2(seed, t * 1.6 - y * 0.8)) - 0.5) * 0.9 * y * y;
		float tall = y * (1.08 + 0.22 * cloud(vec2(t * 2.2, seed)));
		float edge = 0.62 * pow(clamp(tall, 0.0, 1.0), 0.45) * pow(max(1.0 - tall, 0.0), 0.72) + 0.001;
		float heat = clamp(1.0 - abs(x) / edge, 0.0, 1.0) * step(tall, 1.0);
		float cover = smoothstep(0.0, 0.35, heat);
		vec3 color = mix(vec3(1.0, 0.20, 0.02), vec3(1.0, 0.62, 0.22), smoothstep(0.15, 0.8, heat)) * (0.7 + 1.1 * heat);
		color = mix(vec3(0.06, 0.10, 0.45), color, smoothstep(0.02, 0.30, tall));
		ALBEDO = color * cover * card.b * power;
		ALPHA = cover * 0.5;
	} else {
		vec4 fire = burn(vec2(fract(seed * 1.7) > 0.5 ? UV.x : 1.0 - UV.x, UV.y), t * 30.0 + seed * 9.0);
		ALBEDO = fire.rgb * card.b * power;
		ALPHA = fire.a * 0.62 * card.b;
	}
}
