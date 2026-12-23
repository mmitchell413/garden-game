// Small, broken rings at the point of impact. Sample in surface space
// so moving the camera cannot drag a splash over the edge of a stone.
global uniform float rain_impacts;
global uniform float morning_dew;

float splash(vec2 surface_point, float time, float distance_to_eye) {
	if (rain_impacts <= 0.0 || distance_to_eye > 10.0) {
		return 0.0;
	}
	vec2 tile = surface_point * 2.55;
	float seed = hash21(floor(tile));
	float clock = time * 1.46 + seed * 13.0;
	float age = fract(clock);
	float strike = hash21(floor(tile) + floor(clock) * 1.77);
	vec2 p = fract(tile) - 0.5 - 0.39 * (vec2(seed, strike) - 0.5);
	float radius = 0.019 + 0.32 * age;
	float ring = 1.0 - smoothstep(0.009, 0.04, abs(length(p) - radius));
	float split = smoothstep(-0.08, 0.11, abs(p.x + p.y * (seed - 0.5)));
	return ring * (0.18 + 0.62 * split) * step(strike, rain_impacts * 0.59)
		* (1.0 - smoothstep(0.0, 0.66, age)) * (1.0 - smoothstep(4.0, 10.0, distance_to_eye));
}
