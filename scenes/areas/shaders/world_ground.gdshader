shader_type spatial;
// Ground of the open world. The same as the field where they meet; deeper in, the floor of the wood, bare rock on the steep sides,
// sand and small stones along the stream, and a road of beaten earth, mud, sunken paving and wheel tracks.
// What stands higher wins where two of them meet, and each image is laid in shifted patches so that it is not seen to repeat.
// field_wet soaks it: the mud darkens first; field_pool: then the water stays in the low places. field_rain only breaks the face of that water.
#include "field.gdshaderinc"

uniform sampler2D soil_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paving_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paving_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit_b : filter_linear_mipmap_anisotropic, repeat_enable;
// r: damp, g: under the trees, b: gravel of the stream, a: how green
uniform sampler2D life_map : filter_linear, repeat_disable;
// r: metres to the middle of the road, g: the same with a side, b: how deep in a hollow where water stays, a: mud above 0, sand below
uniform sampler2D way_map : filter_linear, repeat_disable;
uniform vec4 life_rect = vec4(-256.0, 512.0, 512.0, 512.0);

global uniform float field_rain;
// The water that stays: it comes after the ground is wet, and goes long after the ground is dry.
global uniform float field_pool;

varying vec3 place;
varying vec3 up;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - field_at;
	up = NORMAL;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, -1.0);
}

// The one that stands higher wins, with a short edge.
float over(float share, float high) {
	return smoothstep(0.35, 0.65, share + (high - 0.5) * 0.55 * (1.0 - abs(share * 2.0 - 1.0)));
}

// Two laid copies of the same image, each patch of the ground with its own shift: xy one, zw the other.
vec4 shifts(float pick) {
	float i = floor(pick);
	return vec4(sin(vec2(3.0, 7.0) * i), sin(vec2(3.0, 7.0) * (i + 1.0)));
}

vec4 laid_color(sampler2D image, vec2 uv, vec2 dx, vec2 dy, vec4 shift, float pick, out float share) {
	vec4 one = textureGrad(image, uv + shift.xy, dx, dy);
	vec4 two = textureGrad(image, uv + shift.zw, dx, dy);
	share = smoothstep(0.2, 0.8, fract(pick) + (two.a - one.a) * 0.45);
	return mix(one, two, share);
}

vec4 laid_more(sampler2D image, vec2 uv, vec2 dx, vec2 dy, vec4 shift, float share) {
	return mix(textureGrad(image, uv + shift.xy, dx, dy), textureGrad(image, uv + shift.zw, dx, dy), share);
}

// The section of the road: two pairs of wheel tracks, one fresh and one older, with the mud that they pushed aside. Metres.
float one_track(float s, float wide) {
	float t = s / wide;
	float far = abs(t) - 1.75;
	return -exp(-t * t) + 0.32 * exp(-far * far * 3.0);
}

float tracks(float s, vec4 where) {
	float fresh = one_track(s - where.x - 0.74, 0.13) + one_track(s - where.x + 0.74, 0.13);
	float older = one_track(s - where.y - 0.74, 0.17) + one_track(s - where.y + 0.74, 0.17);
	return fresh * where.z + older * where.w;
}

void fragment() {
	vec2 p = place.xz;
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	float away = length(VERTEX);
	float inside = smoothstep(514.0, 530.0, p.y);
	vec4 mask = texture(mask_map, field_uv(p));
	vec2 at = (p - life_rect.xy) / life_rect.zw;
	vec4 life = mix(vec4(0.0, 0.0, 0.0, 0.5), texture(life_map, at), inside);
	vec4 way = mix(vec4(8.0, 8.0, 0.0, 0.0), texture(way_map, at), inside);

	// one noise for each size of thing: hills, steps, hands
	float broad = field_noise(p * 0.045 + 27.0);
	float mid = field_noise(p * 0.55);
	float small = field_noise(p * 1.7);
	float fine = field_noise(p * 5.3 + 3.0);
	float tuft = small * 0.5 + mid * 0.5;
	float pick = (field_noise(p * 0.19 + 41.0) * 0.7 + mid * 0.3) * 8.0;
	vec4 shift = shifts(pick);
	float share;
	// the first drops leave stains, under the trees it takes longer, and it dries in the same uneven way
	float soaked = clamp(field_wet * 1.75 - (fine * 0.35 + mid * 0.25 + life.g * 0.15), 0.0, 1.0);

	vec4 soil = texture(soil_a, p * 0.42);
	vec4 more = texture(soil_b, p * 0.42);
	more.z = max(more.z, 0.8);
	vec3 grass = field_lush(field_grass(p), life.a, p);
	vec3 covered = grass * mix(0.82, 1.22, tuft);
	vec3 color = mix(mix(soil.rgb * 0.55, grass, 0.45), covered, smoothstep(14.0, 60.0, away));
	vec2 slope = vec2(0.0);

	// the floor of the wood: needles and roots, dry leaves blown together, and moss in patches
	float shade = 0.0;
	if (life.g > 0.02) {
		vec4 wood = laid_color(wood_a, p * 0.30, dx * 0.30, dy * 0.30, shift, pick, share);
		vec4 wood_more = laid_more(wood_b, p * 0.30, dx * 0.30, dy * 0.30, shift, share);
		shade = over(life.g * mix(0.75, 1.2, tuft), wood.a);
		vec3 floor_color = wood.rgb * vec3(1.75, 1.90, 2.05) * mix(0.75, 1.25, broad);
		float blown = over(smoothstep(0.50, 0.78, field_noise(p * 0.31 + 71.0) * 0.65 + small * 0.35) * (1.0 - life.r), soil.a);
		floor_color = mix(floor_color, soil.rgb * vec3(1.15, 0.98, 0.78), blown * 0.85);
		wood_more = mix(wood_more, more, blown);
		float moss = smoothstep(0.50, 0.72, field_noise(p * 0.21 + 60.0) * 0.6 + field_noise(p * 0.9) * 0.4) * (1.0 - blown);
		floor_color = mix(floor_color, vec3(0.056, 0.076, 0.026) * (0.6 + wood.a), moss * 0.7);
		color = mix(color, floor_color, shade);
		more = mix(more, wood_more, shade);
	}
	// cushions of moss, in the wood and where the water stays
	float cushion = smoothstep(0.60, 0.72, field_noise(p * 1.1 + 13.0) * 0.55 + field_noise(p * 0.27 + 80.0) * 0.45) * smoothstep(0.55, 0.85, life.a);
	color = mix(color, mix(vec3(0.038, 0.060, 0.014), vec3(0.090, 0.112, 0.028), fine), cushion * 0.85);

	// the edge of the road is eaten by the grass, in large bites and in small ones
	float bites = (mid - 0.5) * 0.34 + (small - 0.5) * 0.30 + (fine - 0.5) * 0.16;
	float beaten = mask.r + bites * smoothstep(0.02, 0.35, mask.r);
	float stony = life.b;
	float muddy = clamp(way.a, 0.0, 1.0);
	float sandy = clamp(-way.a, 0.0, 1.0);
	float bare_mud = smoothstep(0.35, 0.75, way.b + (tuft - 0.5) * 0.35) * (1.0 - stony);
	float worn = 0.0;
	float rut = 0.0;
	float soft = 0.0;
	float micro = tuft;
	float slabs = 0.0;
	if (beaten > 0.10 || stony > 0.02 || bare_mud > 0.01) {
		vec4 earth = laid_color(road_a, p * 0.34, dx * 0.34, dy * 0.34, shift, pick, share);
		vec4 earth_more = laid_more(road_b, p * 0.34, dx * 0.34, dy * 0.34, shift, share);
		float own;
		vec4 mud = laid_color(mud_a, p * 0.29 + 0.37, dx * 0.29, dy * 0.29, shift, pick, own);
		vec4 mud_more = laid_more(mud_b, p * 0.29 + 0.37, dx * 0.29, dy * 0.29, shift, own);
		vec4 grit = laid_color(grit_a, p * 0.46, dx * 0.46, dy * 0.46, shift, pick, own);
		vec4 grit_more = laid_more(grit_b, p * 0.46, dx * 0.46, dy * 0.46, shift, own);
		worn = smoothstep(0.26, 0.58, beaten + (earth.a - 0.5) * 0.30);

		// dry beaten earth, paler where the sun and the feet reach it
		vec3 ground = earth.rgb * mix(vec3(0.84, 0.91, 0.96), vec3(0.64, 0.67, 0.70), life.g) * mix(0.72, 1.28, broad) * mix(0.86, 1.12, small);
		vec4 ground_more = vec4(earth_more.xy, max(earth_more.z, 0.78), earth_more.w);
		float high = earth.a;

		// sand and small stones, in tongues along the road and as the whole bank of the stream
		float tongue = smoothstep(0.52, 0.70, field_noise(p * 0.24 + 7.0) * 0.6 + small * 0.4 + sandy * 0.35 - muddy * 0.4);
		float gritty = max(over(tongue, grit.a), smoothstep(0.1, 0.6, stony));
		vec3 sand = grit.rgb * mix(vec3(0.60, 0.65, 0.73), vec3(0.50, 0.53, 0.57), stony) * mix(0.78, 1.20, broad);
		ground = mix(ground, sand, gritty);
		ground_more = mix(ground_more, grit_more, gritty);
		high = mix(high, grit.a, gritty);

		// what is left of an old paving, sunk in the earth, with moss in the joints
		float old = smoothstep(0.60, 0.72, field_noise(p * 0.105 + 133.0) * 0.72 + mid * 0.28) * smoothstep(0.55, 0.85, mask.r) * (1.0 - stony) * smoothstep(3.0, 1.2, way.r);
		if (old > 0.01) {
			vec4 paving = texture(paving_a, p * 0.52);
			float laid = over(old * 0.92, paving.a * 0.8 + mid * 0.25);
			vec3 slab = paving.rgb * vec3(0.52, 0.50, 0.47) * mix(0.7, 1.15, small);
			slab = mix(slab, vec3(0.050, 0.064, 0.020), smoothstep(0.50, 0.25, paving.a) * 0.75);
			ground = mix(ground, slab, laid);
			ground_more = mix(ground_more, vec4(texture(paving_b, p * 0.52).xy, 0.90, 1.0), laid);
			high = mix(high, 0.55 + paving.a * 0.35, laid);
			gritty = max(gritty, laid);
			slabs = laid;
		}

		// where wheels passed
		float road_here = worn * smoothstep(2.6, 1.7, way.r) * (1.0 - stony);
		if (road_here > 0.01) {
			vec4 where;
			where.x = (field_noise(p * 0.085 + 5.0) - 0.5) * 0.9;
			where.y = (field_noise(p * 0.062 + 55.0) - 0.5) * 1.7;
			where.z = smoothstep(0.22, 0.52, field_noise(p * 0.14 + 15.0)) * mix(0.6, 1.0, small);
			where.w = smoothstep(0.35, 0.65, field_noise(p * 0.11 + 95.0)) * 0.55 * mix(0.4, 1.0, mid);
			float line = way.g + (small - 0.5) * 0.10;
			float cut = tracks(line, where) * (1.0 - gritty * 0.5);
			vec2 texel = vec2(0.5) / life_rect.zw;
			vec2 across = vec2(texture(way_map, at + vec2(texel.x, 0.0)).g - texture(way_map, at - vec2(texel.x, 0.0)).g, texture(way_map, at + vec2(0.0, texel.y)).g - texture(way_map, at - vec2(0.0, texel.y)).g);
			across /= max(length(across), 0.001);
			float lean = (tracks(line + 0.03, where) - tracks(line - 0.03, where)) / 0.06 * 0.055 * road_here * (1.0 - gritty * 0.5);
			slope = vec2(-across.x, across.y) * lean * smoothstep(45.0, 18.0, away);
			rut = clamp(-cut, 0.0, 1.0) * road_here;
			high = clamp(high - rut * 0.5 + max(cut, 0.0) * 0.4, 0.0, 1.0);
			// the grass that no wheel and no foot touches, between the tracks
			float spine = smoothstep(0.42, 0.12, abs(way.g - where.x)) * smoothstep(0.50, 0.68, field_noise(p * 0.13 + 201.0) * 0.6 + small * 0.4) * (1.0 - gritty);
			ground = mix(ground, mix(ground, grass * 1.15, 0.8), spine * smoothstep(0.35, 0.6, fine * 0.5 + tuft * 0.5));
		}

		// mud: in the low places, in the tracks, and over most of the road when it rains
		soft = clamp(max(bare_mud, muddy * 0.8 + rut * 0.55 + max(soaked * 0.5, field_pool) * 0.35 * worn - gritty * 0.45 + (broad - 0.5) * 0.5), 0.0, 1.0);
		soft = over(soft, 1.0 - high * 0.7) * (1.0 - stony * 0.9);
		ground = mix(ground, mud.rgb * vec3(0.55, 0.59, 0.65) * mix(0.85, 1.15, small), soft);
		ground_more = mix(ground_more, mud_more, soft);
		ground *= 1.0 - rut * 0.38;
		ground_more.w *= 1.0 - rut * 0.45;
		micro = mix(high, mud.a, soft * 0.6);

		// leaves that the wind left at the edges of the road under the trees
		float drift = smoothstep(0.52, 0.74, field_noise(p * 0.8 + 171.0) * 0.6 + small * 0.4) * smoothstep(0.15, 0.6, life.g + (1.0 - worn) * 0.3) * (1.0 - stony);
		drift = over(drift * 0.8, soil.a);
		ground = mix(ground, soil.rgb * vec3(0.74, 0.55, 0.37), drift);
		ground_more = mix(ground_more, vec4(texture(soil_b, p * 0.42).xy, 0.85, 1.0), drift);

		float cover = max(max(worn, over(stony, grit.a)), bare_mud);
		color = mix(color, ground, cover);
		more = mix(more, ground_more, cover);
		worn = cover;
	}

	// rock from the side that sees it: no stretched image on the cliffs
	vec3 q = pow(abs(up), vec3(6.0));
	q /= q.x + q.y + q.z;
	float steep = smoothstep(0.84, 0.70, up.y + (tuft - 0.5) * 0.10);
	float bare = 0.0;
	if (steep > 0.01) {
		vec4 rock = textureGrad(rock_a, place.zy * vec2(0.16, -0.16), dFdx(place.zy) * 0.16, dFdy(place.zy) * 0.16) * q.x + textureGrad(rock_a, p * 0.16, dx * 0.16, dy * 0.16) * q.y + textureGrad(rock_a, place.xy * vec2(0.16, -0.16), dFdx(place.xy) * 0.16, dFdy(place.xy) * 0.16) * q.z;
		vec4 rock_more = textureGrad(rock_b, place.zy * vec2(0.16, -0.16), dFdx(place.zy) * 0.16, dFdy(place.zy) * 0.16) * q.x + textureGrad(rock_b, p * 0.16, dx * 0.16, dy * 0.16) * q.y + textureGrad(rock_b, place.xy * vec2(0.16, -0.16), dFdx(place.xy) * 0.16, dFdy(place.xy) * 0.16) * q.z;
		// layers of the old stone, and moss where the rain stays
		// broad stains, so that the image is not seen to repeat
		float stain = texture(rock_a, vec2(place.x + place.z, place.y * 1.6) * 0.021).a;
		vec3 cliff = rock.rgb * mix(0.72, 1.30, stain) * mix(0.62, 1.05, field_noise(vec2(place.y * 0.55 + tuft * 0.8, 3.0))) * vec3(0.80, 0.84, 0.88);
		cliff = mix(cliff, vec3(0.045, 0.060, 0.022), smoothstep(0.62, 0.86, up.y + (rock.a - 0.5) * 0.35) * 0.8);
		bare = over(steep, rock.a);
		color = mix(color, cliff, bare);
		more = mix(more, rock_more, bare);
	}

	// the water rises from the deepest place: a dry day leaves it only at the bottom of the real hollows
	float dip = smoothstep(0.52, 0.78, mid * 0.55 + field_noise(p * 0.31 + 9.0) * 0.45);
	float basin = max(way.b, worn * (dip * 0.62 + rut * 0.34 + muddy * 0.12)) * smoothstep(0.965, 0.992, up.y) * (1.0 - bare) * (1.0 - stony);
	float level = basin + (0.5 - micro) * 0.30 - mix(0.90, 0.47, field_pool);
	float puddle = smoothstep(0.0, 0.045, level) * inside;
	float brim = smoothstep(-0.26, 0.0, level) * inside;

	float shore = life.r * (0.55 + 0.25 * tuft) * mix(1.0, 0.75, stony);
	float damp = max(max(shore, soaked * 0.62), max(brim * 0.75, soft * worn * 0.30));
	// under the grass it only gets darker: a shine there would look like frost
	// a wet slab shines less than wet mud
	float sheen = (1.0 - slabs * 0.7) * max(max(shore * 0.55, soaked * mix(0.04, 0.42, worn)), brim * 0.4 * worn);
	color *= mix(1.0, 0.42, damp);
	color = mix(color, color * vec3(0.42, 0.40, 0.36), puddle);

	vec2 turned = (more.xy * 2.0 - 1.0) * 0.5 * mix(1.3, 0.4, smoothstep(12.0, 80.0, away)) + slope;
	turned *= 1.0 - puddle;
	if (puddle > 0.3 && away < 26.0) {
		vec2 lean = vec2(0.0);
		if (field_rain > 0.02) {
			lean = field_rings(p, field_rain) * mix(0.10, 0.18, field_rain) * smoothstep(18.0, 9.0, away);
		}
		// the wind wrinkles it
		vec2 run = p * 5.0 - FIELD_WAY * TIME * 2.2;
		lean += (vec2(field_noise(run), field_noise(run + 31.0)) - 0.5) * 0.10 * field_wind * smoothstep(26.0, 12.0, away);
		turned += lean * vec2(1.0, -1.0);
	}

	ALBEDO = color * field_clouds(p);
	// still water lies flat, whatever the ground under it does
	NORMAL = normalize(mix(NORMAL, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), puddle));
	NORMAL_MAP = vec3(clamp(turned, vec2(-0.8), vec2(0.8)) * 0.5 + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = mix(max(mix(more.z, more.z * 0.50, sheen), 0.46), 0.13, puddle);
	SPECULAR = mix(mix(0.22, 0.40, sheen) * (1.0 - soaked * 0.7 * (1.0 - worn)), 0.45, puddle);
	AO = mix(1.0, more.w, 0.8 * (1.0 - puddle));
	AO_LIGHT_AFFECT = 0.3;
}
