shader_type spatial;
// The sky of the title: the clouds of the field (its own panorama) in the dark of a storm, that turn into others slowly, and before the light
// behind them the Fracture of the Crown, with the same pictures as in the open world (tools/bake_fracture.js).
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never;

uniform sampler2D clouds : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D fracture : filter_linear, repeat_enable, hint_default_white;
// Where the picture is in the panorama: the middle and the size.
uniform vec4 window = vec4(0.82, 0.30, 0.30, 0.30);
uniform vec3 gain = vec3(1.0);
uniform float gloom = 0.0;
uniform float pace = 1.0;
// The heart of the crack in the picture, and degrees of its map for the whole width.
uniform vec2 heart = vec2(0.625, 0.455);
uniform float spread = 190.0;
uniform float power = 1.0;
// Degrees taken from each side of the crack: it is far away here.
uniform float thin = 0.03;
uniform vec3 gold : source_color = vec3(0.95, 0.76, 0.40);
uniform vec3 core : source_color = vec3(1.0, 0.96, 0.84);
// Width of the sheet over its height.
uniform float shape = 2.4;
// A flash behind the clouds.
uniform float flash = 0.0;

vec3 cloud(vec2 uv, float way) {
	vec2 flow = vec2(-0.010, 0.0) + (vec2(texture(noise, uv * 0.9).r, texture(noise, uv * 0.9 + 0.4).r) - 0.5) * 0.045;
	vec2 at = window.xy + (uv - 0.5) * window.zw + flow * (way - 0.5);
	return textureLod(clouds, vec2(at.x, clamp(at.y, 0.002, 0.565)), 0.4).rgb;
}

void fragment() {
	// each cloud goes its way a little and gives its place to another moment of itself
	float age = TIME * pace * 0.011;
	float one = fract(age);
	float two = fract(age + 0.5);
	vec3 sky = mix(cloud(UV, one), cloud(UV + 0.013, two), abs(one * 2.0 - 1.0));
	float light = dot(sky, vec3(0.30, 0.59, 0.11));
	float blue = clamp((sky.b - sky.r) * 1.6, 0.0, 1.0);
	// the blue holes close: it is the evening of a storm
	float heavy = mix(light, light * 0.55, blue);
	heavy = pow(heavy, mix(1.7, 2.2, gloom));
	vec3 color = mix(vec3(0.016, 0.027, 0.050), vec3(0.050, 0.086, 0.150), smoothstep(0.0, 0.75, heavy));
	// darker at the top and far from the light
	color *= mix(0.55, 1.15, smoothstep(0.0, 0.75, UV.y));
	// only the light behind the castle has some gold
	float near = exp(-pow(length((UV - vec2(0.675, 0.66)) * vec2(shape * 0.80, 1.55)), 2.0) * 7.0);
	color = mix(color, vec3(1.0, 0.91, 0.74) * (0.20 + heavy * 0.75), smoothstep(0.10, 0.85, heavy) * near * (1.0 - gloom * 0.7));
	color *= mix(1.0, 0.50, gloom);
	color += vec3(0.50, 0.62, 0.80) * flash * smoothstep(0.1, 0.5, heavy) * 0.8;
	// the crack
	vec2 away_from = (UV - heart) * vec2(1.0, 1.0 / shape) * spread;
	float turn = 0.13;
	away_from = vec2(away_from.x * cos(turn) - away_from.y * sin(turn), away_from.x * sin(turn) + away_from.y * cos(turn));
	vec2 at = vec2(0.533 + away_from.x / 360.0, 0.868 + away_from.y / 90.0);
	if (at.y > 0.0 && at.y < 0.995) {
		vec2 found = textureLod(fracture, at, 0.0).rg;
		float far = found.r * found.r * 5.6 - 0.6;
		float soft = clamp(fwidth(far), 0.02, 0.5);
		float open = smoothstep(soft, -soft, far + thin);
		float life = mix(0.35, 1.0, smoothstep(0.35, 0.65, texture(noise, UV * vec2(3.0, 2.0) + 0.2).r));
		float walk = 0.75 + 0.45 * smoothstep(0.5, 0.8, texture(noise, vec2(UV.x * 1.5 - TIME * 0.02, 0.3)).r);
		float veil = 1.0 - 0.5 * smoothstep(0.35, 0.8, heavy);
		float outside = max(far, 0.0);
		float end = smoothstep(4.6, 2.5, far);
		color *= 1.0 - 0.25 * exp(-outside / 1.1) * end * min(power, 1.0);
		color += (mix(gold, core, smoothstep(0.50, 0.62, -far)) * open * 1.7 + gold * (0.10 * exp(-max(far + 0.45, 0.0) / 0.22) + 0.045 * exp(-outside / 1.1)) * end) * life * walk * veil * power;
	}
	ALBEDO = color * gain;
}
