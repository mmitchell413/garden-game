shader_type spatial;
// Plain painted surfaces: gnomes, buildings, rocks and tools.
#include "toon_light.gdshaderinc"

uniform vec3 color : source_color = vec3(0.8);
uniform vec3 glow : source_color = vec3(0.0);
uniform float glow_strength = 0.0;
// Darkens the lower part of tall shapes a little, like painted ambient shade.
uniform float grounding : hint_range(0.0, 1.0) = 0.15;

void fragment() {
	vec3 world_normal = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	// Shapes drawn many times bring their own tint.
	ALBEDO = color * COLOR.rgb * (1.0 - grounding * (0.5 - world_normal.y * 0.5));
	EMISSION = glow * glow_strength;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
