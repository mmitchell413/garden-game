shader_type spatial;
#include "noise.gdshaderinc"
#include "season.gdshaderinc"
#include "model_light.gdshaderinc"
#include "toon_light.gdshaderinc"

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	garden_position = world;
	float up = dot(NORMAL, VIEW_MATRIX[1].xyz);
	vec2 p = world.xz + world.y * vec2(0.41, 1.18);
	float wash = value_noise(p * 3.4);
	float brush = value_noise(p * vec2(13.0, 28.0) + wash);
	float tooth = value_noise(79.0 * p);
	float moss = smoothstep(0.668, 0.838, wash * 0.62 + brush * 0.21 + up * 0.25 + tooth * 0.08);
	vec3 pigment = COLOR.rgb * (0.86 + 0.17 * wash + 0.09 * brush + 0.048 * tooth);
	pigment = mix(pigment, vec3(0.41, 0.49, 0.23) * (0.74 + 0.41 * brush + 0.17 * tooth), moss);
	pigment *= 1.0 - wet_ground * 0.16;
	ALBEDO = mix(pigment, SNOW, snow_on(up, 0.7 * wash + 0.3 * brush));
	ALBEDO = garden_albedo(ALBEDO);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
