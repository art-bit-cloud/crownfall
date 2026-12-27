shader_type spatial;
// Masonry made of blocks without images of their own: the texture comes from the three sides of the world.

uniform sampler2D map_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D map_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float scale = 0.42;
uniform float saturation = 0.4;
uniform vec3 tint = vec3(0.86, 0.94, 1.06);
uniform float moss = 0.5;
uniform bool uses_uv = false;

varying vec3 place;
varying vec3 side;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec4 a;
	vec4 b;
	vec3 n = normalize(side);
	if (uses_uv) {
		a = texture(map_a, UV);
		b = texture(map_b, UV);
	} else {
		vec3 q = abs(n);
		vec2 uv = q.y > max(q.x, q.z) ? place.xz : (q.x > q.z ? place.zy : place.xy);
		uv = vec2(uv.x, -uv.y) * scale;
		a = texture(map_a, uv);
		b = texture(map_b, uv);
	}
	float grey = dot(a.rgb, vec3(0.30, 0.59, 0.11));
	vec3 albedo = mix(vec3(grey), a.rgb, saturation) * tint;
	float cover = moss * smoothstep(0.55, 0.95, n.y + (a.a - 0.5) * 0.4);
	albedo = mix(albedo, vec3(0.155, 0.175, 0.125) * (0.4 + grey * 1.6), cover * 0.6);
	ALBEDO = albedo;
	// The relief bends the normal of the surface along the world, enough for flat blocks.
	vec2 slope = (b.xy * 2.0 - 1.0) * 0.8;
	vec3 bent = n;
	if (uses_uv) {
		vec3 along = normalize(cross(n, abs(n.y) < 0.95 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
		bent = normalize(n + along * slope.x + cross(along, n) * slope.y);
	} else {
		vec3 q = abs(n);
		if (q.y > max(q.x, q.z)) {
			bent = normalize(n + vec3(slope.x, 0.0, slope.y));
		} else if (q.x > q.z) {
			bent = normalize(n + vec3(0.0, slope.y, slope.x));
		} else {
			bent = normalize(n + vec3(slope.x, slope.y, 0.0));
		}
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = b.z;
	AO = b.w;
	SPECULAR = 0.35;
}
