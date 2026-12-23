// Meadow colour and wind. Ground and grass both use these so they blend together.
#include "wind.gdshaderinc"

#include "season.gdshaderinc"

global uniform vec3 meadow_dark;
global uniform vec3 meadow_light;
global uniform vec3 lawn_color;


vec3 meadow_color(vec2 at, float lawn) {
	float patches = smoothstep(0.25, 0.75, fbm(at * 0.09));
	vec3 color = mix(meadow_dark, meadow_light, patches);
	float patch = smoothstep(0.22, 0.78, value_noise(at * 0.68 + patches));
	vec3 moss = lawn_color * mix(vec3(0.78, 0.78, 0.91), vec3(1.02, 0.93, 0.96), patch);
	return mix(color * vec3(0.94, 0.90, 0.96), moss, lawn);
}

global uniform float canopy_light;

// Keep pools of sunlight in the same place on the grass and the earth.
// Silhouettes soften under cloud and disappear at night.
vec3 dapple(vec2 point, float cover, float time) {
	if (cover * canopy_light < 0.001) {
		return vec3(1.0);
	}
	vec2 p = point + vec2(0.08, 0.05) * sin(time * 1.4 + point.y) * wind_strength;
	float patch = value_noise(p * 1.18) * 0.68 + value_noise(p * 4.3) * 0.32;
	vec3 light = mix(vec3(0.83, 0.78, 0.90), vec3(1.32, 1.21, 1.04), smoothstep(0.45, 0.73, patch));
	return mix(vec3(1.0), light, canopy_light * cover);
}
