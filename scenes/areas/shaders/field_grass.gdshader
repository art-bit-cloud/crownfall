shader_type spatial;
// The grass of the field. The tufts belong to squares that follow the camera (Field): each blade finds here the height of the ground,
// how tall the grass is in that place, the wind and the feet of the hero.
render_mode cull_disabled, world_vertex_coords;

#include "field.gdshaderinc"

// Distances where this kind begins and ends: begin, full, still full, end.
uniform vec4 reach = vec4(-2.0, -1.0, 20.0, 27.0);
uniform float tall = 1.0;
// 0 blades, 1 stalks with seeds, 2 flowers
uniform int kind = 0;
// Far away a tuft is smaller than a dot: its foot takes the colour of the tips, or the field would shimmer.
uniform float soft = 0.0;
// None on ground steeper than this (the upward side of its slope). The open world says it for its faces of rock; the field of the title does not.
uniform float steepest = -1.0;
// The open world gives its own map of what grows (world_ground says what each channel is). 0: the field of the title, which has none.
uniform float wild = 0.0;
uniform sampler2D life_map : filter_linear, repeat_disable;
uniform vec4 life_rect = vec4(-256.0, 512.0, 512.0, 512.0);
global uniform vec4 laid_place;

varying vec3 tint;
varying float rise;
varying float light;
varying float seed;
varying vec3 petals;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 out_of_root = VERTEX - root;
	vec2 cell = root.xz - field_at.xz;
	float chance = field_hash(cell * 7.31);
	float other = field_hash(cell * 3.77 + 19.1);
	// the squares are all the same: this undoes the pattern
	root.xz += (vec2(field_hash(cell * 5.1), field_hash(cell * 9.7 + 4.0)) - 0.5) * 0.35;
	vec2 p = root.xz - field_at.xz;
	vec4 mask = texture(mask_map, field_uv(p));
	float ground = field_height(p);

	float away = distance(vec3(root.x, ground + field_at.y, root.z), CAMERA_POSITION_WORLD);
	float shown = smoothstep(reach.x, reach.y, away + (chance - 0.5) * 3.0) * (1.0 - smoothstep(reach.z, reach.w, away + (chance - 0.5) * 3.0));
	vec2 to_edge = map_size * 0.5 - 4.0 - abs(p - map_middle);
	shown *= step(0.0, min(to_edge.x, to_edge.y));
	vec3 lay = normalize(vec3(field_height(p - vec2(2.0, 0.0)) - field_height(p + vec2(2.0, 0.0)), 4.0, field_height(p - vec2(0.0, 2.0)) - field_height(p + vec2(0.0, 2.0))));
	shown *= smoothstep(steepest, steepest + 0.12, lay.y);
	float grown = mask.b;
	vec4 life = vec4(0.0, 0.0, 0.0, 0.5);
	if (wild > 0.0 && p.y > 514.0) {
		life = texture(life_map, (p - life_rect.xy) / life_rect.zw);
		life = mix(vec4(0.0, 0.0, 0.0, 0.5), life, smoothstep(514.0, 530.0, p.y));
		// in tufts, with ground between them; thinner in the shade and where it is poor
		float tufts = field_noise(p * 0.75) * 0.6 + field_noise(p * 0.21 + 17.0) * 0.4;
		float thick = mix(1.0, 0.22 + smoothstep(0.32, 0.62, tufts) * 0.95, smoothstep(514.0, 560.0, p.y));
		thick *= mix(1.0, 0.34, life.g) * mix(0.55, 1.12, smoothstep(0.10, 0.55, life.a));
		shown *= step(field_hash(cell * 2.13 + 5.0), thick);
	}
	if (kind == 0) {
		shown *= smoothstep(0.62, 0.20, mask.r + (chance - 0.5) * 0.5);
		grown = mix(0.28, 1.0, grown) * mix(0.70, 1.25, other);
	} else if (kind == 1) {
		// in bands, where the grass is dry and tall
		float band = field_noise(p * 0.34 + 40.0) * 0.6 + field_noise(p * 0.09) * 0.4 + 0.14 * (1.0 - smoothstep(6.0, 18.0, length(p)));
		shown *= step(0.46 + chance * 0.22, band) * smoothstep(0.42, 0.62, mask.b);
		grown = mix(0.72, 1.18, other);
	} else {
		shown *= step(0.12 + chance * 0.62, mask.a);
		grown = mix(0.75, 1.15, other);
	}

	rise = UV.y;
	vec3 body = out_of_root * shown;
	body.y *= tall * grown;

	// long waves that run over the field, and each blade trembling by itself
	vec2 way = FIELD_WAY;
	float gust = field_gust(p);
	float tremble = sin(TIME * (3.2 + chance * 2.4) + chance * 40.0) * 0.045 + sin(TIME * 7.1 + other * 30.0) * 0.014;
	float bend = (0.05 + gust * 0.40 + tremble) * (1.0 + field_wind * 0.85) * UV.y * UV.y;
	float size = length(body);
	body.xz += way * bend * size;
	body.y -= bend * bend * size * 0.42;

	// the hero opens the grass where he walks
	vec2 from_hero = root.xz - hero_place.xz;
	float push = smoothstep(0.75, 0.18, length(from_hero)) * step(abs(ground + field_at.y - hero_place.y + 1.0), 1.6);
	body.xz += normalize(from_hero + 0.001) * push * 0.34 * UV.y;
	body.y *= 1.0 - push * 0.55;

	// and it rises slowly behind him. Only the blades around him ask
	if (distance(root.xz, hero_place.xz) < 13.0 && abs(ground + field_at.y - hero_place.y + 1.0) < 2.5) {
		vec3 trod = field_trod(root.xz);
		body.xz += trod.xy * size * 0.80 * UV.y;
		body.y *= 1.0 - trod.z * 0.78;
	}

	// what lies on the ground presses it: laid_place has its middle and the way of its side
	vec2 from_laid = root.xz - laid_place.xy;
	vec2 inside = vec2(dot(from_laid, laid_place.zw), dot(from_laid, vec2(-laid_place.w, laid_place.z)));
	body.y *= 1.0 - smoothstep(1.2, 0.75, length(inside / vec2(0.85, 1.25))) * 0.88;

	VERTEX = vec3(root.x, ground + field_at.y, root.z) + body;
	light = field_clouds(p);
	// each stretch has its own flower. Around the title they are all white
	float family = field_noise(p * 0.028 + 71.0) + (other - 0.5) * 0.16;
	petals = family > 0.63 ? vec3(0.36, 0.20, 0.60) : (family < 0.34 ? vec3(0.86, 0.58, 0.07) : (family > 0.52 && chance > 0.72 ? vec3(0.62, 0.060, 0.030) : vec3(0.80, 0.79, 0.72)));
	petals = mix(vec3(0.80, 0.79, 0.72), petals, smoothstep(40.0, 60.0, length(p)));
	seed = chance;
	float dry = field_dry(p);
	tint = field_grass(p);
	if (wild > 0.0 && p.y > 514.0) {
		tint = field_lush(tint, life.a, p);
		dry *= smoothstep(0.85, 0.45, life.a);
	}
	tint *= mix(0.80, 1.30, other);
	tint = mix(tint, vec3(0.31, 0.235, 0.085), step(0.86 - dry * 0.22, chance) * 0.75);
	// a wave shows the pale side of the blades
	tint *= 1.0 + gust * 0.30 * UV.y;
	// the ground lights the grass, the blade only turns it a little
	NORMAL = normalize(mix(NORMAL, lay, 0.70));
}

void fragment() {
	float up = mix(clamp(rise, 0.0, 1.0), 0.72, soft);
	vec3 color;
	if (kind == 0) {
		color = tint * mix(0.24, 1.60, pow(up, 0.8));
		BACKLIGHT = tint * 1.3 * up * light;
	} else if (kind == 1) {
		color = mix(tint * 0.8, vec3(0.50, 0.375, 0.17) * mix(0.75, 1.15, seed), smoothstep(0.35, 0.80, up));
		BACKLIGHT = vec3(0.42, 0.29, 0.10) * up * light;
	} else {
		// the heads are above 0.9 of the picture
		float head = step(0.92, rise);
		color = mix(vec3(0.060, 0.100, 0.028), petals, head);
		BACKLIGHT = color * 0.35 * light;
	}
	ALBEDO = color * light * mix(1.0, 0.74, field_wet);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ROUGHNESS = 0.62;
	// wet blades get darker and not brighter: thousands of small lights would look like frost
	SPECULAR = 0.25 * up * (1.0 - field_wet * 0.8);
	AO = mix(0.30, 1.0, smoothstep(0.0, 0.6, up));
	AO_LIGHT_AFFECT = 0.55;
}
