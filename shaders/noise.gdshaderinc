// Small value-noise helpers shared by the ground, grass, sky and water.

float hash21(vec2 p) {
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// The four corners of neighbouring noise cells must agree exactly,
	// even when the driver contracts floating-point multiply/adds.
	uvec2 cell = uvec2(ivec2(p));
	uint h = cell.x * 1597334677u + cell.y * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	h = (h ^ (h >> 13u)) * 3266489917u;
	return float(h ^ (h >> 16u)) / 4294967296.0;
#else
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
#endif
}

float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), f.x),
		mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0, 1.0)), f.x),
		f.y);
}

// Stagger two horizontal slices so detail wraps over curved sides and tops.
float volume_noise(vec3 p) {
	float layer = floor(p.y);
	vec2 cell = p.xz + vec2(37.0, 19.0) * layer;
	return mix(value_noise(cell), value_noise(cell + vec2(37.0, 19.0)),
		smoothstep(0.0, 1.0, fract(p.y)));
}

float fbm(vec2 p) {
	float total = 0.0;
	float weight = 0.5;
	for (int i = 0; i < 4; i++) {
		total += value_noise(p) * weight;
		p = p * 2.03 + 17.1;
		weight *= 0.5;
	}
	return total;
}
