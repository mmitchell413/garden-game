shader_type spatial;
#include "meadow.gdshaderinc"
#include "toon_light.gdshaderinc"

// Distances in units: R to a path, G to the garden lawn (negative inside), B to the pond.
uniform sampler2D field : filter_linear, repeat_disable;
uniform float ground_size = 128.0;
uniform vec3 path_color : source_color = vec3(0.74, 0.60, 0.43);
uniform vec3 sand_color : source_color = vec3(0.78, 0.68, 0.51);
uniform vec3 mud_color : source_color = vec3(0.36, 0.38, 0.28);

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world_position.xz;
	vec3 distances = texture(field, at / ground_size + 0.5).rgb;
	float ragged = (value_noise(at * 2.6) - 0.5) * 0.7 + (value_noise(at * 7.0) - 0.5) * 0.25;

	float lawn = 1.0 - smoothstep(-0.1, 0.3, distances.g + ragged * 0.3);
	vec3 color = meadow_color(at, lawn) * 0.86;

	float path = 1.0 - smoothstep(0.75, 0.95, distances.r + ragged);
	float pebbles = smoothstep(0.62, 0.72, value_noise(at * 5.5));
	vec3 path_paint = path_color * (0.92 + 0.12 * value_noise(at * 1.3)) + pebbles * 0.05;
	color = mix(color, path_paint, path);

	float shore = 1.0 - smoothstep(0.5, 0.9, distances.b + ragged);
	color = mix(color, sand_color, shore);
	color = mix(color, mud_color, 1.0 - smoothstep(-2.4, -0.4, distances.b));

	color = mix(color, FROST, frost_cover * 0.35 * (0.5 + 0.5 * value_noise(at * 9.0)));
	color *= 1.0 - wet_ground * 0.17;
	float under_water = 1.0 - smoothstep(-0.5, 0.0, distances.b);
	color = mix(color, SNOW, snow_on(1.0, value_noise(at * 0.9) * 0.6 + value_noise(at * 4.0) * 0.4) * (1.0 - under_water));
	ALBEDO = color;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
