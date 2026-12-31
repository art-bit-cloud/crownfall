shader_type spatial;
// Splinters of the broken sky that come down slowly around the camera. As the rain: no splinter has a memory, its number and the time say where it is.
render_mode unshaded, cull_disabled, depth_draw_never, skip_vertex_transform, shadows_disabled, blend_add;
#include "field.gdshaderinc"

uniform float fall = 0.0;
uniform vec3 gold : source_color = vec3(0.95, 0.76, 0.40);
uniform vec3 core : source_color = vec3(1.0, 0.96, 0.84);
const vec3 BOX = vec3(28.0, 16.0, 28.0);

varying float shown;
varying float shine;

void vertex() {
	float id = float(INSTANCE_ID) + 1.0;
	vec3 seed = fract(sin(vec3(id * 12.9898, id * 78.233, id * 37.719)) * 43758.5453);
	vec3 eye = CAMERA_POSITION_WORLD;
	float speed = mix(0.45, 1.5, fract(id * 0.618));
	vec3 low = eye - BOX * vec3(0.5, 0.42, 0.5);
	vec3 at;
	at.y = low.y + mod(seed.y * BOX.y - TIME * speed - low.y, BOX.y);
	vec2 sway = vec2(sin(TIME * 0.5 + id), cos(TIME * 0.41 + id * 1.7)) * 0.45;
	at.xz = low.xz + mod(seed.xz * BOX.xz + sway - FIELD_WAY * field_wind * at.y * 0.4 - low.xz, BOX.xz);
	float away = distance(at, eye);
	shown = smoothstep(fract(id * 0.7548) - 0.08, fract(id * 0.7548), fall) * step(0.001, fall);
	shown *= step(field_height(at.xz - field_at.xz) + field_at.y, at.y);
	shown *= smoothstep(2.0, 4.0, away) * (1.0 - smoothstep(10.0, 13.5, away));
	// it turns in the air, and shines when a side of it meets the eye
	float turned = TIME * mix(0.5, 1.8, seed.x) + id;
	shine = 0.25 + 0.75 * pow(abs(sin(turned)), 6.0);
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	float lean = id * 2.4 + TIME * 0.3;
	vec2 corner = VERTEX.xy * vec2(0.35 + 0.65 * abs(cos(turned)), 1.8) * max(mix(0.030, 0.095, seed.z * seed.z), away * 0.0032);
	corner = vec2(corner.x * cos(lean) - corner.y * sin(lean), corner.x * sin(lean) + corner.y * cos(lean));
	at += (right * corner.x + up * corner.y) * step(0.001, shown);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
}

void fragment() {
	// a splinter, and not a round spark
	vec2 off = abs(UV - 0.5) * 2.0;
	ALBEDO = mix(gold, core, shine * shine) * (0.9 + 1.6 * shine);
	ALPHA = shown * smoothstep(1.0, 0.75, off.x + off.y);
}
