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
	float grain = value_noise(world_position.xz * 3.0);
	ALBEDO *= 1.0 - wet_ground * 0.12 * (1.0 - sheltered);
	ALBEDO = mix(ALBEDO, SNOW, snow_on(world_normal.y, grain * 0.8) * (1.0 - sheltered));
	EMISSION = glow * glow_strength;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
