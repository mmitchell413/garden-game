// Snow, frost and rain on any surface. WeatherView keeps these values up to date.

global uniform float planning;
global uniform float snow_cover;
global uniform float frost_cover;
global uniform float wet_ground;

const vec3 SNOW = vec3(0.70, 0.75, 0.84);
const vec3 FROST = vec3(0.80, 0.88, 0.95);

// How much snow lies on a surface facing this far up (1 is flat ground). "grain" is noise
// from 0 to 1 that decides which spots whiten first.
float snow_on(float facing_up, float grain) {
	float settled = smoothstep(0.15, 0.7, facing_up);
	return settled * smoothstep(0.0, 0.25, snow_cover * 1.25 - grain * 0.9);
}

// True for pixels to leave out of tall things while someone is building. What is near the
// ground stays whole, and a faint trace of the rest remains.
bool is_thinned(vec3 at, vec2 pixel) {
	float grain = fract(52.9829189 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715))));
	return grain < planning * 0.86 * smoothstep(0.7, 1.3, at.y);
}
