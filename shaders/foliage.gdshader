shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
// Puffs of leaves for trees, bushes and hedges. COLOR carries each puff's own tint.
#include "meadow.gdshaderinc"
#include "toon_light.gdshaderinc"

uniform float sway = 0.10;

varying vec3 round_normal;

void vertex() {
	round_normal = normalize(NORMAL);
	float gust = wind_at(VERTEX.xz * 0.6 + VERTEX.y * 0.3, TIME);
	VERTEX += vec3(0.8, 0.15, 0.55) * gust * sway * UV.y;
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(round_normal, 0.0)).xyz);
	float from_sky = round_normal.y * 0.5 + 0.5;
	// UV.x is a random value for each leaf.
	ALBEDO = COLOR.rgb * mix(0.72, 1.12, from_sky) * (0.90 + UV.x * 0.20);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
