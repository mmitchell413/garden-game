// The roofs of garden buildings close by, so that nothing falls through them. Set by WeatherView.
uniform mat4 roof_spaces[4];
// Half the width and depth, the middle in Z and the height of the ridge. No roof when it is 0.
uniform vec4 roof_parts[4];

bool is_under_roof(vec3 world) {
	for (int i = 0; i < 4; i++) {
		if (roof_parts[i].w <= 0.0) {
			continue;
		}
		vec3 p = (roof_spaces[i] * vec4(world, 1.0)).xyz;
		vec2 inside = roof_parts[i].xy - abs(p.xz - vec2(0.0, roof_parts[i].z));
		if (p.y < roof_parts[i].w && min(inside.x, inside.y) > 0.0) {
			return true;
		}
	}
	return false;
}
