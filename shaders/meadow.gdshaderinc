// Meadow colour and wind. Ground and grass both use these so they blend together.
#include "noise.gdshaderinc"

uniform vec3 meadow_dark : source_color = vec3(0.27, 0.47, 0.20);
uniform vec3 meadow_light : source_color = vec3(0.53, 0.70, 0.28);
uniform vec3 lawn_color : source_color = vec3(0.49, 0.70, 0.32);

vec3 meadow_color(vec2 at, float lawn) {
	float patches = smoothstep(0.25, 0.75, fbm(at * 0.09));
	vec3 color = mix(meadow_dark, meadow_light, patches);
	return mix(color, lawn_color * (0.94 + 0.12 * value_noise(at * 0.5)), lawn);
}

// Slow gusts rolling across the land, from -1 to 1.
float wind_at(vec2 at, float time) {
	float gust = value_noise(at * 0.11 - vec2(time * 0.55, time * 0.3));
	return (gust * 2.0 - 1.0) * 0.7 + sin(time * 1.7 + at.x * 0.8 + at.y * 0.6) * 0.3;
}
