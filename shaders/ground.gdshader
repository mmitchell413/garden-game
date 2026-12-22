shader_type spatial;
#include "meadow.gdshaderinc"
#include "toon_light.gdshaderinc"

// Distances in units: R to a path, G to the garden lawn (negative inside), B to the pond.
uniform sampler2D field : filter_linear, repeat_disable;
uniform float ground_size = 128.0;
// Sand lies just above the sea, and bare rock on steep mountain slopes.
uniform float sea_level = -1000.0;
uniform float rockiness = 0.0;
const vec3 ROCK = vec3(0.60, 0.59, 0.62);
uniform vec3 path_color : source_color = vec3(0.74, 0.60, 0.43);
uniform vec3 sand_color : source_color = vec3(0.78, 0.68, 0.51);
uniform vec3 mud_color : source_color = vec3(0.36, 0.38, 0.28);

// What is built on each square of the lawn: 1 stepping stones, 2 gravel, 3 brick, 4 bark.
uniform sampler2D built : filter_nearest, repeat_disable;
uniform vec2 built_half = vec2(14.4, 9.6);
uniform vec3 gravel_color : source_color = vec3(0.79, 0.74, 0.65);
uniform vec3 brick_color : source_color = vec3(0.70, 0.42, 0.32);
uniform vec3 mortar_color : source_color = vec3(0.74, 0.66, 0.54);
uniform vec3 bark_color : source_color = vec3(0.49, 0.34, 0.24);

varying vec3 world_position;
varying float steepness;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	steepness = 1.0 - normalize(NORMAL).y;
}

float built_at(vec2 at) {
	vec2 square = at / (built_half * 2.0) + 0.5;
	return square == clamp(square, 0.0, 1.0) ? floor(texture(built, square).r + 0.5) : 0.0;
}

vec3 brick_pattern(vec2 at) {
	vec2 brick = at / vec2(0.4, 0.2);
	brick.x += 0.5 * mod(floor(brick.y), 2.0);
	vec2 inside = fract(brick);
	float gap = min(min(inside.x, 1.0 - inside.x) * 2.0, min(inside.y, 1.0 - inside.y));
	vec3 tone = brick_color * (0.86 + 0.3 * hash21(floor(brick)));
	return mix(mortar_color, tone, smoothstep(0.05, 0.11, gap));
}

// Paths laid on the lawn. Loose ones have ragged edges and brick has straight ones.
vec3 with_paving(vec3 color, vec2 at) {
	float kind = built_at(at);
	if (kind == 3.0) {
		return brick_pattern(at);
	}
	vec2 wobble = (vec2(value_noise(at * 3.0), value_noise(at * 3.0 + 7.0)) - 0.5) * 0.35;
	kind = built_at(at + wobble);
	if (kind == 2.0) {
		float grit = value_noise(at * 24.0);
		return gravel_color * (0.82 + 0.32 * grit) + smoothstep(0.7, 0.8, value_noise(at * 13.0)) * 0.05;
	}
	if (kind == 4.0) {
		float chips = value_noise(at * vec2(9.0, 26.0)) * 0.5 + value_noise(at.yx * vec2(8.0, 23.0)) * 0.5;
		return bark_color * (0.7 + 0.62 * chips);
	}
	return color;
}

void fragment() {
	vec2 at = world_position.xz;
	vec3 distances = texture(field, at / ground_size + 0.5).rgb;
	float ragged = (value_noise(at * 2.6) - 0.5) * 0.7 + (value_noise(at * 7.0) - 0.5) * 0.25;

	float lawn = 1.0 - smoothstep(-0.1, 0.3, distances.g + ragged * 0.3);
	vec3 color = meadow_color(at, lawn) * (0.82 + ragged * 0.14 + value_noise(at * 15.0) * 0.08);

	float crags = smoothstep(0.10, 0.17, steepness + ragged * 0.09) * rockiness;
	color = mix(color, ROCK * (0.86 + 0.26 * value_noise(at * 0.7)), crags);
	float dry = world_position.y - sea_level;
	color = mix(color, sand_color * (0.96 + 0.08 * value_noise(at * 3.0)), 1.0 - smoothstep(0.75, 1.15, dry + ragged * 0.5));
	color *= mix(0.82, 1.0, smoothstep(-0.1, 0.35, dry));

	float path = 1.0 - smoothstep(0.75, 0.95, distances.r + ragged);
	float pebbles = smoothstep(0.62, 0.72, value_noise(at * 5.5));
	vec3 path_paint = path_color * (0.92 + 0.12 * value_noise(at * 1.3)) + pebbles * 0.05;
	color = mix(color, path_paint, path);

	float shore = 1.0 - smoothstep(0.5, 0.9, distances.b + ragged);
	color = mix(color, sand_color, shore);
	color = mix(color, mud_color, 1.0 - smoothstep(-2.4, -0.4, distances.b));

	color = with_paving(color, at);
	color = mix(color, FROST, frost_cover * 0.35 * (0.5 + 0.5 * value_noise(at * 9.0)));
	color *= 1.0 - wet_ground * 0.17;
	float under_water = 1.0 - smoothstep(-0.5, 0.0, distances.b);
	color = mix(color, SNOW, snow_on(1.0, value_noise(at * 0.9) * 0.6 + value_noise(at * 4.0) * 0.4) * (1.0 - under_water));
	ALBEDO = color;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
