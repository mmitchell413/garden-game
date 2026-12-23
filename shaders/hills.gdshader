shader_type spatial;
// The near fields and the more distant blue ridge share the same weather.
// UV.x distinguishes land from trees and masonry, UV.y marks the far ridge.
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
	if (UV.x > 0.5) {
		// Fields follow the slope, with a darker strip where a hedgerow meets them.
		bool tropical = UV.y > 0.25 && UV.y < 0.75;
		float band = tropical ? dot(p, vec2(0.15, 0.09)) : place.y * 0.21;
		band += wash * 0.89 + brush * 0.14;
		float hedge = 1.0 - smoothstep(0.03, 0.19, abs(fract(band) - 0.5));
		float pasture = smoothstep(0.39, 0.66, wash + 0.23 * (brush - 0.5));
		tint *= mix(vec3(0.52, 0.72, 0.81), vec3(1.16, 1.02, 0.67), pasture);
		tint *= 0.84 + 0.29 * brush - 0.33 * hedge;
		tint = mix(tint, COLOR.rgb * (0.62 + 0.38 * wash), smoothstep(0.75, 1.0, UV.y) * 0.84);
	}
	float stipple = smoothstep(0.48, 0.72, stroke * 0.62 + brush * 0.38);
	tint *= 0.76 + 0.23 * stroke + 0.17 * brush + 0.10 * stipple;
	tint += vec3(0.047, 0.029, 0.003) * stipple * smoothstep(0.28, 0.82, up);
	tint *= 1.0 - 0.14 * wet_ground;
	ALBEDO = mix(tint, SNOW, snow_on(up, wash * 0.6 + brush * 0.24));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * (0.12 + 0.69 * smoothstep(-0.48, 0.95, facing));
}
