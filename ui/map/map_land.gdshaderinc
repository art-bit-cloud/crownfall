// What the small map and the large one share: the land seen from above, in quiet colours, and what the hero has not seen yet in the dark.
// Places are in metres of the world.

// r: distance to what is solid (0.5 is its edge, 16 m from end to end), g: water, b: road
uniform sampler2D map : filter_linear, repeat_disable;
// g: under the trees
uniform sampler2D life : filter_linear, repeat_disable;
uniform sampler2D heights : filter_linear, repeat_disable;
uniform sampler2D seen : filter_linear, repeat_disable;
uniform vec4 land = vec4(-512.0, -512.0, 1024.0, 1536.0);
uniform vec4 strip = vec4(-256.0, 512.0, 512.0, 512.0);
uniform vec2 ruin = vec2(40.0, 864.0);
// The stretch of the road that leads to the open mission. The road goes from north to south, so its two ends are enough.
uniform vec2 route = vec2(0.0);

vec4 what(vec2 p) {
	return texture(map, (p - land.xy) / land.zw);
}

bool in_strip(vec2 p) {
	return p.x > strip.x && p.x < strip.x + strip.z && p.y > strip.y && p.y < strip.y + strip.w;
}

float wood(vec2 p) {
	return in_strip(p) ? texture(life, (p - strip.xy) / strip.zw).g : 0.0;
}

float height(vec2 p) {
	return texture(heights, ((p - land.xy) * 0.5 + 0.5) / (land.zw * 0.5 + 1.0)).r;
}

float known(vec2 p) {
	vec2 at = (p - land.xy) / land.zw;
	return smoothstep(0.10, 0.80, texture(seen, at).r) * step(abs(at.x - 0.5), 0.5) * step(abs(at.y - 0.5), 0.5);
}

float is_ruin(vec2 p) {
	return step(length(p - ruin), 17.0);
}

// How much of a rock or a wall stands here.
float rock(vec2 p) {
	return in_strip(p) ? smoothstep(0.42, 0.52, what(p).r) : 0.0;
}

vec3 ground_color(vec2 p) {
	vec3 color = mix(vec3(0.404, 0.376, 0.282), vec3(0.235, 0.275, 0.200), wood(p) * 0.85);
	vec4 here = what(p);
	color = mix(color, mix(vec3(0.440, 0.424, 0.384), vec3(0.690, 0.651, 0.557), is_ruin(p)), rock(p));
	return mix(color, vec3(0.290, 0.455, 0.541), smoothstep(0.3, 0.7, here.g));
}

// Over the ground after its light, so that the way is always read.
vec3 lay_road(vec3 color, vec2 p) {
	float road = what(p).b;
	float on = step(route.x, p.y) * step(p.y, route.y);
	color = mix(color, vec3(0.150, 0.133, 0.102), smoothstep(0.02, 0.22, road) * 0.75);
	return mix(color, mix(vec3(0.808, 0.753, 0.627), vec3(0.910, 0.706, 0.275), on), smoothstep(0.25, 0.50, road));
}
