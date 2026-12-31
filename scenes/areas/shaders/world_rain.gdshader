shader_type spatial;
// The rain around the camera. No drop has a memory: its number and the time say where it is, always in the same place of the world.
render_mode unshaded, cull_disabled, depth_draw_never, skip_vertex_transform, shadows_disabled;
#include "field.gdshaderinc"

uniform float rain = 0.0;
const vec3 BOX = vec3(26.0, 17.0, 26.0);

varying float shown;

void vertex() {
	float id = float(INSTANCE_ID) + 1.0;
	vec3 seed = fract(sin(vec3(id * 12.9898, id * 78.233, id * 37.719)) * 43758.5453);
	vec3 eye = CAMERA_POSITION_WORLD;
	float speed = mix(15.0, 20.0, fract(id * 0.618));
	vec3 low = eye - BOX * vec3(0.5, 0.42, 0.5);
	vec3 at;
	at.y = low.y + mod(seed.y * BOX.y - TIME * speed - low.y, BOX.y);
	// the wind carries it
	float slant = 0.06 + max(field_wind, 0.0) * 0.30;
	vec2 flat_at = seed.xz * BOX.xz - FIELD_WAY * slant * at.y;
	at.xz = low.xz + mod(flat_at - low.xz, BOX.xz);
	vec3 way = normalize(vec3(FIELD_WAY.x * slant, -1.0, FIELD_WAY.y * slant));
	float away = distance(at, eye);
	// it comes in sheets that the wind carries
	float sheet = mix(1.0, 0.45 + 0.75 * field_noise(at.xz * 0.09 - FIELD_WAY * (TIME + field_run * 0.2)), clamp(0.35 + field_wind * 0.65, 0.0, 1.0));
	shown = step(fract(id * 0.7548), (0.10 + rain * 0.90) * sheet) * step(0.001, rain);
	shown *= step(field_height(at.xz - field_at.xz) + field_at.y, at.y);
	shown *= smoothstep(1.2, 3.0, away) * (1.0 - smoothstep(8.5, 12.5, away));
	vec3 side = normalize(cross(way, at - eye));
	// never thinner than a dot, or it would shimmer
	float wide = max(0.004, away * 0.00085);
	at += (way * VERTEX.y * mix(0.45, 0.75, rain) + side * VERTEX.x * wide) * step(0.001, shown);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
}

void fragment() {
	ALBEDO = vec3(0.58, 0.64, 0.70);
	ALPHA = shown * 0.26 * smoothstep(0.0, 0.35, UV.y) * smoothstep(1.0, 0.75, UV.y);
}
