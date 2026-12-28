// Each loose end turns around the link that holds it, more at the tip. UV2: how loose, and which end in quarters.
uniform vec3 chain_pivot[3];
uniform vec3 chain_turn[3];

vec3 chain_way(vec3 v, vec3 turn) {
	float angle = length(turn);
	if (angle < 0.0001) {
		return v;
	}
	vec3 axis = turn / angle;
	return v * cos(angle) + cross(axis, v) * sin(angle) + axis * dot(axis, v) * (1.0 - cos(angle));
}

int chain_end(vec2 loose) {
	return loose.x > 0.001 ? clamp(int(round(loose.y * 4.0)) - 1, 0, 2) : -1;
}

vec3 chain_turned(vec3 v, vec2 loose) {
	int end = chain_end(loose);
	return end < 0 ? v : chain_pivot[end] + chain_way(v - chain_pivot[end], chain_turn[end] * smoothstep(0.0, 0.55, loose.x));
}
