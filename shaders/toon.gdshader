shader_type spatial;
// Plain painted surfaces: gnomes, buildings, rocks and tools.
#include "toon_light.gdshaderinc"
#include "noise.gdshaderinc"
#include "season.gdshaderinc"

uniform vec3 color : source_color = vec3(0.8);
uniform vec3 glow : source_color = vec3(0.0);
uniform float glow_strength = 0.0;
// Darkens the lower part of tall shapes a little, like painted ambient shade.
// Gnomes and the things they carry stay clear of snow.
instance uniform float sheltered = 0.0;
instance uniform vec2 wood_half = vec2(0.0);
instance uniform float thins_out = 0.0;
uniform float grounding : hint_range(0.0, 1.0) = 0.15;

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (thins_out > 0.5 && is_thinned(world_position, FRAGCOORD.xy)) {
		discard;
	}
	vec3 world_normal = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	// Shapes drawn many times bring their own tint.
	ALBEDO = color * COLOR.rgb * (1.0 - grounding * (0.5 - world_normal.y * 0.5));
	if (wood_half.x > 0.0) {
		// The fused bed has no UVs. Follow the nearest rail and turn up the posts.
		vec2 rail = wood_half - abs(world_position.xz - MODEL_MATRIX[3].xz);
		vec2 plank = rail.x < rail.y ? world_position.zx : world_position.xz;
		float along = plank.x;
		float across = world_position.y + 0.31 * plank.y;
		if (max(rail.x, rail.y) < 0.05) {
			along = world_position.y;
			across = plank.x + plank.y;
		}
		float warp = value_noise(vec2(along * 1.5, across * 4.0));
		// Wavy fibres wrap around occasional small knots in the oak.
		vec2 wood = vec2(along * 0.64, across * 3.6);
		vec2 cell = floor(wood);
		vec2 local = fract(wood) - 0.5;
		local.x += (hash21(cell) - 0.5) * 0.52;
		float knot = length(local * vec2(2.2, 1.0));
		float burl = step(0.46, hash21(cell + 3.0)) * (1.0 - smoothstep(0.04, 0.31, knot));
		float streak = value_noise(vec2(along * 0.8, across * 29.0 + warp * 1.24 + burl * 1.7));
		ALBEDO *= 1.0 - burl * (0.34 + 0.14 * cos(knot * 60.0));
		float scuff = value_noise(vec2(along * 6.0, across * 69.0 + warp * 3.0));
		ALBEDO *= vec3(0.92, 0.99, 1.11) * (0.65 + streak * 0.56 + warp * 0.095 + scuff * 0.094);
		ALBEDO += vec3(0.055, 0.039, 0.023) * smoothstep(0.45, 0.9, world_normal.y);
		// Blend the bevel normals towards the sky for a softer lit edge.
		NORMAL = normalize(NORMAL + VIEW_MATRIX[1].xyz * 0.13);
	}
	float grain = value_noise(world_position.xz * 3.0);
	ALBEDO *= 1.0 - wet_ground * 0.12 * (1.0 - sheltered);
	ALBEDO = mix(ALBEDO, SNOW, snow_on(world_normal.y, grain * 0.8) * (1.0 - sheltered));
	EMISSION = glow * glow_strength;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
