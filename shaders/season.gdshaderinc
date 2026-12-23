// Snow, frost and rain on any surface. WeatherView keeps these values up to date.

#include "palette.gdshaderinc"

global uniform float planning;
global uniform float snow_cover;
global uniform float frost_cover;
global uniform float wet_ground;

const vec3 SNOW = vec3(0.82, 0.82, 0.83);
const vec3 FROST = vec3(0.80, 0.88, 0.95);

// How much snow lies on a surface facing this far up (1 is flat ground). "grain" is noise
// from 0 to 1 that decides which spots whiten first.
float snow_on(float facing_up, float grain) {
	// Shallow pockets fill first. A deeper fall rounds over the shoulders.
	float load = snow_cover * 1.23;
	float lip = 0.44 + 0.34 * grain - 0.32 * load;
	float settled = smoothstep(lip - 0.26, lip + 0.17, facing_up);
	return settled * smoothstep(0.0, 0.33, load - grain * 0.76);
}

// True for pixels to leave out of tall things while someone is building. What is near the
// ground stays whole, and a faint trace of the rest remains.
bool is_thinned(vec3 at, vec2 pixel) {
	float grain = fract(52.9829189 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715))));
	return grain < planning * 0.86 * smoothstep(0.7, 1.3, at.y);
}
