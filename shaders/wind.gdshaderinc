#include "noise.gdshaderinc"
global uniform float wind_strength;

// Slow gusts rolling across the land, from -1 to 1.
float wind_at(vec2 at, float time) {
	float gust = value_noise(at * 0.11 - vec2(time * 0.55, time * 0.3));
	return ((gust * 2.0 - 1.0) * 0.7 + sin(time * 1.7 + at.x * 0.8 + at.y * 0.6) * 0.3) * wind_strength;
}
