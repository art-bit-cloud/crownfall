shader_type canvas_item;
// Polished steel above, fire reflected below.

uniform float top = 30.0;
uniform float height = 90.0;
varying float down;

void vertex() {
	down = (VERTEX.y - top) / height;
}

void fragment() {
	vec3 steel = mix(vec3(0.96, 0.94, 0.89), vec3(0.62, 0.58, 0.52), smoothstep(0.05, 0.52, down));
	vec3 fire = mix(vec3(0.40, 0.33, 0.27), vec3(0.82, 0.55, 0.32), smoothstep(0.52, 0.95, down));
	COLOR.rgb = mix(steel, fire, smoothstep(0.49, 0.56, down));
}
