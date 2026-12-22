shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
// Puffs of leaves for trees, bushes and hedges. COLOR carries each puff's own tint.
// INSTANCE_CUSTOM: r is 1 if it turns in autumn, g picks which color, b is 1 for blossom
// trees, and a is 1 if it drops its leaves.
#include "meadow.gdshaderinc"
#include "toon_light.gdshaderinc"

uniform float sway = 0.10;

global uniform float autumn;
global uniform float bare;
global uniform float blossom;

const vec3 GOLD = vec3(0.86, 0.66, 0.29);
const vec3 RUST = vec3(0.74, 0.36, 0.22);
const vec3 BLOSSOM = vec3(0.91, 0.68, 0.73);

varying vec3 round_normal;
varying vec3 leaf_color;
varying float grain;

void vertex() {
	round_normal = normalize(NORMAL);
	// Each leaf drops at its own moment. The solid middle of a puff goes once half are down.
	float is_core = 1.0 - step(0.001, UV.x);
	float drops_at = mix(UV.x, 0.5, is_core);
	float has_dropped = step(drops_at * 0.98 + 0.01, bare * INSTANCE_CUSTOM.a);
	VERTEX = mix(VERTEX, MODEL_MATRIX[3].xyz, has_dropped);

	// Neighboring leaves turn at slightly different times.
	float turned = smoothstep(0.0, 0.5, autumn * 1.5 - UV.x * 0.5) * INSTANCE_CUSTOM.r;
	leaf_color = mix(COLOR.rgb, BLOSSOM, blossom * INSTANCE_CUSTOM.b);
	leaf_color = mix(leaf_color, mix(GOLD, RUST, INSTANCE_CUSTOM.g), turned);
	grain = fract(UV.x * 7.0);
	float gust = wind_at(VERTEX.xz * 0.6 + VERTEX.y * 0.3, TIME);
	VERTEX += vec3(0.8, 0.15, 0.55) * gust * sway * UV.y;
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(round_normal, 0.0)).xyz);
	float from_sky = round_normal.y * 0.5 + 0.5;
	// UV.x is a random value for each leaf.
	vec3 color = leaf_color * mix(0.82, 1.02, from_sky) * (0.94 + UV.x * 0.12);
	color = mix(color, FROST, frost_cover * 0.3 * from_sky);
	ALBEDO = mix(color, SNOW, snow_on(round_normal.y, grain * 0.8));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
