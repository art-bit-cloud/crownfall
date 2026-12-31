shader_type spatial;
// Where the drops hit the ground: a small ring that opens and goes, each time in another place.
render_mode unshaded, cull_disabled, depth_draw_never, skip_vertex_transform, shadows_disabled;
#include "field.gdshaderinc"

uniform float rain = 0.0;
const float WIDE = 17.0;

varying float shown;
varying float age;

void vertex() {
	float id = float(INSTANCE_ID) + 1.0;
	float beat = TIME * 2.8 + fract(id * 0.618) * 40.0;
	age = fract(beat);
	vec2 seed = fract(sin(vec2(id * 12.9898, id * 78.233) + floor(beat) * vec2(4.17, 9.31)) * 43758.5453);
	vec2 low = CAMERA_POSITION_WORLD.xz - WIDE * 0.5;
	vec3 at;
	at.xz = low + mod(seed * WIDE - low, WIDE);
	vec2 p = at.xz - field_at.xz;
	at.y = field_height(p) + field_at.y + 0.025;
	shown = step(fract(id * 0.7548), rain) * step(0.001, rain) * (1.0 - smoothstep(6.0, 8.5, distance(at, CAMERA_POSITION_WORLD)));
	float size = mix(0.015, 0.085, age) * step(0.001, shown);
	// lies on the slope
	vec3 lay = vec3(1.0, field_height(p + vec2(1.0, 0.0)) - field_height(p), 0.0);
	vec3 along = vec3(0.0, field_height(p + vec2(0.0, 1.0)) - field_height(p), 1.0);
	at += (lay * VERTEX.x + along * VERTEX.y) * size;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
}

void fragment() {
	float ring = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.62, 0.68, 0.73);
	ALPHA = shown * (1.0 - age) * 0.30 * smoothstep(0.45, 0.80, ring) * smoothstep(1.0, 0.86, ring);
}
