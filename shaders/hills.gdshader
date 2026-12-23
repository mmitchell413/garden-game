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
	vec3 tint = COLOR.rgb;
	if (UV.x > 0.5 && UV.y < 0.75) {
		// Fields follow the slope, with a darker strip where a hedgerow meets them.
		bool tropical = UV.y > 0.25 && UV.y < 0.75;
		float band = tropical ? dot(p, vec2(0.15, 0.09)) : place.y * 0.21;
		band += wash * 0.89 + brush * 0.14;
		float hedge = 1.0 - smoothstep(0.03, 0.19, abs(fract(band) - 0.5));
		float pasture = smoothstep(0.39, 0.66, wash + 0.23 * (brush - 0.5));
		tint *= mix(vec3(0.52, 0.72, 0.81), vec3(1.16, 1.02, 0.67), pasture);
		tint *= 0.86 + 0.21 * brush - 0.26 * hedge;
		// A few sunlit strips follow the field contours.
		float strip = smoothstep(0.60, 0.74, fract(band)) * (1.0 - smoothstep(0.8, 1.0, fract(band)));
		tint += vec3(0.085, 0.056, 0.008) * strip * pasture;
	}
	// Separate sunlit crowns from their cool undersides at a distance.
	if (UV.x > 0.125 && UV.x < 0.5) {
		float top = smoothstep(-0.39, 0.85, up + 0.46 * (brush - 0.5));
		tint *= mix(vec3(0.69, 0.82, 0.94), vec3(1.14, 1.08, 0.84), top);
		tint += vec3(0.061, 0.044, 0.008) * top * smoothstep(0.42, 0.81, stroke);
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
	tint = mix(tint, mist, ridge);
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
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * (0.172 + 0.62 * smoothstep(-0.54, 0.95, facing));
	}
}
