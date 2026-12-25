// Meadow colour and wind. Ground and grass both use these so they blend together.
#include "wind.gdshaderinc"

#include "season.gdshaderinc"

// The same four players bend the grass and cast contact shadows.
const int MAX_GNOMES = 4;
uniform vec4 gnomes[MAX_GNOMES];

vec3 boot_shade(vec3 world) {
	float contact = 0.0;
	for (int i = 0; i < MAX_GNOMES; i++) {
		vec3 delta = world - gnomes[i].xyz;
		// The walkable plane can be just below a raised stone.
		float lift = max(0.0, abs(delta.y) - 0.12);
		float r2 = dot(delta.xz, delta.xz) + 1.9 * lift * lift;
		float core = 1.0 - smoothstep(0.012, 0.105, r2);
		float penumbra = 1.0 - smoothstep(0.018, 0.44, r2);
		contact = max(contact, gnomes[i].w * (0.56 * core + 0.44 * penumbra));
	}
	return vec3(1.0) - vec3(0.5, 0.46, 0.35) * contact;
}

// A snowfield on a slope: its direction, the cosine of half its width, and where it starts.
global uniform vec4 snowfield;

float under_snowfield(vec2 at) {
	float away = length(at);
	return step(snowfield.z, dot(at / max(away, 0.01), snowfield.xy)) * smoothstep(0.0, 3.0, away - snowfield.w);
}

global uniform vec3 meadow_dark;
global uniform vec3 meadow_light;
global uniform vec3 lawn_color;


vec3 meadow_color(vec2 at, float lawn) {
	float patches = smoothstep(0.25, 0.75, fbm(at * 0.09));
	vec3 color = mix(meadow_dark, meadow_light, patches);
	float patch = smoothstep(0.13, 0.87, value_noise(at * 0.39 + patches));
	// Cool, close turf alternates with dry runs. The same coordinates tint
	// the blade roots, stone fringes and exposed ground.
	float growth = value_noise(at * 1.64 + 1.93 * patch);
	float straw = smoothstep(0.23, 0.77, 0.64 * patch + 0.36 * growth);
	vec3 moss = lawn_color * mix(vec3(0.795, 0.8, 0.85), vec3(1.16, 1.04, 0.71), straw);
	moss *= mix(0.9, 1.07, smoothstep(0.22, 0.78, growth));
	// Broad warm openings link the lawn and the meadow across the fence.
	float opening = smoothstep(0.24, 0.72, patches * 0.52 + patch * 0.48);
	vec3 wash = mix(vec3(0.97, 0.95, 1.01), vec3(1.12, 1.045, 0.94), opening);
	return mix(color * vec3(0.96, 0.91, 0.96), moss, lawn) * wash;
}

#include "model_light.gdshaderinc"

// A shared skylight term prevents a halo around the base of each tuft.
vec3 turf_fill(float direct, bool directional, float attenuation) {
	vec3 ambient = vec3(0.095, 0.105, 0.135);
	if (!directional) {
		return ambient * attenuation;
	}
	return ambient + 0.72 * garden_bounce(1.0, direct);
}

// Keep pools of sunlight in the same place on the grass and the earth.
// Silhouettes soften under cloud and disappear at night.
vec3 dapple(vec2 point, float cover, float time) {
	if (cover * canopy_light < 0.001) {
		return vec3(1.0);
	}
	vec3 light = mix(vec3(0.95, 0.92, 1.01), vec3(1.14, 1.09, 1.0), leaf_breaks(point, time));
	return mix(vec3(1.0), light, canopy_light * cover);
}
