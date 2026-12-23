shader_type spatial;
// The near fields and the more distant blue ridge share the same weather.
// UV.x marks land (1), groves (.25) or masonry (0), UV.y marks the far ridge.
#include "noise.gdshaderinc"
#include "season.gdshaderinc"

varying vec3 place;
varying float up;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL.y;
}

void fragment() {
	vec2 p = place.xz + vec2(0.39, -0.51) * place.y;
	float wash = value_noise(p * 0.084);
	float brush = value_noise(p * vec2(0.42, 0.68) + 1.48 * wash);
	float stroke = value_noise(p * 1.67 + brush);
	if (UV.x > 0.125 && UV.x < 0.5) {
		// A second scale breaks up close orchard crowns. Fade before the
		// finer clusters shrink into isolated pixels.
		float clusters = volume_noise(place * 6.2);
		float boughs = volume_noise(place * vec3(2.2, 2.8, 2.2));
		float near_leaf = 1.0 - smoothstep(45.0, 95.0, length(VERTEX));
		stroke = mix(stroke, mix(boughs, clusters, near_leaf), 0.76);
	}
	vec3 tint = COLOR.rgb;
	if (UV.x > 0.5 && UV.y < 0.75) {
		// Fields follow the slope, with a darker strip where a hedgerow meets them.
		bool tropical = UV.y > 0.25 && UV.y < 0.75;
		float band = tropical ? dot(p, vec2(0.15, 0.09)) : place.y * 0.154;
		band += wash * 0.46 + brush * 0.065;
		float hedge = 1.0 - smoothstep(0.016, 0.082, abs(fract(band + 0.046 * stroke) - 0.5));
		hedge = mix(hedge, 0.098, smoothstep(0.045, 0.24, fwidth(band)));
		float pasture = smoothstep(0.39, 0.66, wash + 0.23 * (brush - 0.5));
		tint *= mix(vec3(0.65, 0.83, 0.86), vec3(1.16, 1.02, 0.67), pasture);
		tint *= 0.86 + 0.19 * brush - 0.27 * hedge;
		// A few sunlit strips follow the field contours.
		float strip = smoothstep(0.60, 0.74, fract(band)) * (1.0 - smoothstep(0.8, 1.0, fract(band)));
		float furrow = sin(97.0 * band + stroke) * (1.0 - smoothstep(0.009, 0.04, fwidth(band)));
		tint += vec3(0.12, 0.089, 0.019) * strip * pasture * (1.0 + 0.46 * furrow);
	}
	// Separate sunlit crowns from their cool undersides at a distance.
	if (UV.x > 0.125 && UV.x < 0.5) {
		// Broad shoulders catch the light through gaps in neighboring boughs.
		float far_tree = smoothstep(42.0, 122.0, length(VERTEX));
		float top = smoothstep(-0.48, 0.91, up + 0.58 * (brush - 0.5) + 0.27 * (wash - 0.5));
		tint *= mix(vec3(0.83, 0.92, 0.96), vec3(1.14, 1.08, 0.84), top);
		float leaf = smoothstep(0.42 - 0.14 * far_tree, 0.61 + 0.14 * far_tree, stroke + 0.37 * (brush - 0.5));
		tint += vec3(0.122, 0.097, 0.013) * top * leaf;
		tint *= 0.89 + 0.18 * leaf;
		tint += vec3(0.058, 0.046, 0.013) * far_tree * (0.28 + top) * wash;
	} else if (UV.x < 0.125) {
		// Larger warm and cool patches on limewash, shorter courses of tile.
		float tile = smoothstep(0.17, 0.39, tint.r - tint.g);
		float plaster = volume_noise(place * 1.24);
		float course = smoothstep(0.61, 0.91, fract(place.y * 2.1 + 0.08 * brush));
		tint *= 0.955 + 0.101 * plaster - 0.11 * tile * course;
	}
	float stipple = smoothstep(0.48, 0.72, stroke * 0.62 + brush * 0.38);
	tint *= 0.9 + 0.045 * stroke + 0.1 * brush + 0.04 * stipple;
	tint += vec3(0.018, 0.012, 0.003) * stipple * smoothstep(0.28, 0.82, up);
	// Group sun and shade across the pasture and its trees. The distant
	// ridge shares a single cooler wash, without the field boundaries.
	float ridge = smoothstep(0.75, 1.0, UV.y);
	float patch = smoothstep(0.36, 0.68, value_noise(place.xz * 0.045));
	tint *= mix(vec3(0.85, 0.86, 0.84), vec3(1.16, 1.095, 0.84), patch);
	vec3 mist = mix(vec3(0.47, 0.55, 0.68), vec3(0.65, 0.69, 0.78), wash);
	mist *= UV.x < 0.5 ? 0.88 + 0.072 * up : 1.0;
	// Keep blue ridges distinct from the sky. A few cooler crags remain
	// visible through the haze, with a darker base to anchor each copse.
	float outcrop = smoothstep(0.42, 0.61, brush * 0.38 + wash * 0.62);
	mist *= vec3(0.77, 0.86, 0.98) * (0.93 + 0.085 * outcrop);
	// A thin veil collects in the hollows below the ridge. Mix pigments
	// before lighting so sunset and moonlight also tint the air.
	float valley = 1.0 - smoothstep(5.0, 24.0, place.y + 4.0 * (patch - 0.5));
	float air = smoothstep(40.0, 145.0, length(VERTEX));
	tint = mix(tint, vec3(0.62, 0.68, 0.78), air * (0.065 + 0.16 * valley));
	tint = mix(tint, mist, ridge * 0.84);
	tint *= 1.0 - 0.14 * wet_ground;
	ALBEDO = mix(tint, SNOW, snow_on(up, wash * 0.6 + brush * 0.24));
	ALBEDO = garden_albedo(ALBEDO);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	// Only the sun and moon reach the painted horizon.
	if (LIGHT_IS_DIRECTIONAL) {
		float facing = dot(NORMAL, LIGHT);
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * (0.232 + 0.56 * smoothstep(-0.68, 0.95, facing));
	}
}
