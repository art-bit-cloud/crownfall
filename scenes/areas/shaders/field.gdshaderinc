// What the ground, the grass and the trees of the open field share: where it is, how high, its colours and the shadows of the clouds.
// Places are in metres from the start of the road. The images are made by tools/build_field.gd.
global uniform vec3 hero_place;
// The weather of the open world (Weather). At 0, the field as it was approved.
global uniform float field_cover;
global uniform float field_wind;
global uniform float field_wet;
// How much light the shadow of a cloud keeps, over what it has in the field. The open world has woods, and two shadows together were black.
global uniform float field_shade;
// How far the wind of the weather pushed the clouds, in metres, over their own slow way.
global uniform vec2 field_sail;

// How far the wind of the weather carried the gusts, in metres, over their own way. It is a sum, so a change of the wind never makes them jump.
global uniform float field_run;
// What feet press (WorldLife). Each column: place, how much, how wide. The first two are the path of the hero, the last one the nearest enemies.
global uniform mat4 field_trod_a;
global uniform mat4 field_trod_b;
global uniform mat4 field_trod_c;

uniform vec3 field_at = vec3(0.0);
uniform sampler2D height_map : filter_linear, repeat_disable;
// r: worn by feet, g: beside the road, b: how tall the grass is, a: flowers
uniform sampler2D mask_map : filter_linear, repeat_disable;

const float FIELD_SIZE = 1024.0;
// Which part of the world the two images cover. As they are here: the field alone. The open world has larger images.
uniform vec2 map_middle = vec2(0.0);
uniform vec2 map_size = vec2(1024.0);

float field_hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float field_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(field_hash(i), field_hash(i + vec2(1, 0)), f.x), mix(field_hash(i + vec2(0, 1)), field_hash(i + vec2(1, 1)), f.x), f.y);
}

vec2 field_uv(vec2 p) {
	return (p - map_middle) / map_size + 0.5;
}

// The picture has a sample in each corner of the squares of 2 m.
float field_height(vec2 p) {
	return texture(height_map, ((p - map_middle) / 2.0 + map_size * 0.25 + 0.5) / (map_size * 0.5 + 1.0)).r;
}

// Large patches where the summer dried the grass, and small ones inside them.
float field_dry(vec2 p) {
	float broad = field_noise(p * 0.013 + 3.0) * 0.6 + field_noise(p * 0.041) * 0.4;
	float near = field_noise(p * 0.23 + 11.0);
	return smoothstep(0.34, 0.72, broad * 0.72 + near * 0.28);
}

vec3 field_grass(vec2 p) {
	vec3 green = mix(vec3(0.040, 0.053, 0.018), vec3(0.074, 0.080, 0.027), field_noise(p * 0.09 + 5.0));
	return mix(green, vec3(0.245, 0.182, 0.064), field_dry(p) * 0.75);
}

// The same ground where it is dry and poor, or damp and in the shade. 0.5: as the field.
vec3 field_lush(vec3 grass, float lush, vec2 p) {
	float spots = (field_noise(p * 0.35 + 90.0) - 0.5) * 0.30;
	vec3 green = mix(vec3(0.046, 0.066, 0.020), vec3(0.082, 0.104, 0.030), field_noise(p * 0.17 + 33.0));
	vec3 poor = mix(vec3(0.205, 0.168, 0.088), vec3(0.132, 0.104, 0.056), smoothstep(0.45, 0.70, field_noise(p * 0.06 + 51.0)));
	grass = mix(grass, green, smoothstep(0.52, 0.86, lush + spots) * 0.88);
	return mix(grass, poor, smoothstep(0.42, 0.12, lush + spots) * 0.75);
}

// The one wind of the field: long waves that run over the grass, the flowers and the crowns of the trees at the same time.
const vec2 FIELD_WAY = vec2(0.9439, 0.3304);

float field_gust(vec2 p) {
	float wave = field_noise(p * 0.11 - FIELD_WAY * (TIME * 0.95 + field_run * 0.11)) * 0.75 + field_noise(p * 0.42 - FIELD_WAY * (TIME * 1.9 + field_run * 0.42)) * 0.25;
	return smoothstep(0.25, 0.85, wave);
}

vec3 field_trod_by(mat4 feet, vec2 at) {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		vec4 foot = feet[i];
		vec2 off = at - foot.xy;
		float near = smoothstep(foot.w, foot.w * 0.2, length(off)) * foot.z;
		sum += vec3(normalize(off + 0.001) * near, abs(near));
	}
	return sum;
}

// How a plant leans where somebody passed. at: the place in the world. xy: which way, z: how much, from 0 to 1.
vec3 field_trod(vec2 at) {
	vec3 sum = field_trod_by(field_trod_a, at) + field_trod_by(field_trod_b, at) + field_trod_by(field_trod_c, at);
	return vec3(sum.xy / max(length(sum.xy), 1.0), min(sum.z, 1.0));
}

// The clouds over a place, from 0 (thick) to 1 (open sky). What is seen above (world_clouds) and its shadow ask the same.
float field_cloud(vec2 p) {
	vec2 at = (p + field_sail) * 0.0052 + TIME * vec2(0.012, 0.005);
	return field_noise(at) * 0.58 + field_noise(at * 2.3 + 7.0) * 0.28 + field_noise(at * 5.1 + 19.0) * 0.14;
}

// Clouds that pass: whole stretches of the field in the shade, and others in the sun.
float field_clouds(vec2 p) {
	float cover = field_cloud(p);
	// the hero of the title stands in the sun
	float open = smoothstep(16.0, 46.0, length(p));
	// before the rain there are more of them; a closed sky has no clouds that pass
	return mix(mix(1.0, mix(0.30 + field_shade, 1.0, smoothstep(0.40, 0.56, cover - field_cover * 0.16)), open), 0.80, smoothstep(0.35, 1.0, field_cover));
}

// The rings of the drops on still water: how the face of it leans. rain: how many of them.
vec2 field_rings(vec2 p, float rain) {
	vec2 lean = vec2(0.0);
	for (int i = 0; i < 2; i++) {
		vec2 q = p * (i == 0 ? 3.2 : 4.7) + float(i) * 13.7;
		vec2 cell = floor(q);
		float born = field_hash(cell + 0.5);
		float beat = TIME * 1.15 + born * 7.0;
		float age = fract(beat);
		vec2 off = fract(q) - 0.5 - (vec2(field_hash(cell + 3.1 + floor(beat)), field_hash(cell + 8.7 + floor(beat))) - 0.5) * 0.35;
		float far = length(off);
		float ring = sin((far - age * 0.5) * 48.0) * smoothstep(0.11, 0.0, abs(far - age * 0.5)) * (1.0 - age) * smoothstep(0.5, 0.36, far);
		// a light rain leaves places where nothing falls
		lean += off / max(far, 0.02) * ring * step(field_hash(cell + 21.3 + floor(beat)), 0.25 + rain * 0.85);
	}
	return lean;
}

// The tone of one plant among others: paler or darker, and nearer to blue or to yellow. Near and far shapes of a tree ask the same.
vec3 field_tone(vec2 root, float much) {
	float light = field_hash(root);
	float warm = field_hash(root * 1.93 + 7.7) * 0.6 + field_noise(root * 0.03 + 21.0) * 0.4;
	return mix(vec3(1.0), mix(0.70, 1.28, light) * mix(vec3(0.80, 0.98, 1.14), vec3(1.26, 1.05, 0.72), warm), much);
}
