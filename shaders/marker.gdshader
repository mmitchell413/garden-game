shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "noise.gdshaderinc"

// Worn chalk brackets inside the exact bounds used for placement.
uniform vec3 color : source_color = vec3(0.97, 0.92, 0.83);
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform vec2 size = vec2(1.0);
uniform float line = 0.045;

void fragment() {
	vec2 paper = UV * size;
	vec2 corner = (0.5 - abs(UV - 0.5)) * size;
	float reach = min(size.x, size.y) * 0.29;
	float radius = min(0.12, reach * 0.48);
	float tooth = value_noise(paper * 75.0);
	vec2 bend = radius + 0.046 - corner;
	float arc = length(max(bend, vec2(0.0))) + min(max(bend.x, bend.y), 0.0) - radius;
	float tip = max(corner.x, corner.y) - reach;
	float d = length(vec2(arc, max(tip, 0.0))) + (tooth - 0.5) * 0.009;
	float width = line * (0.46 + 0.13 * tooth);
	float blur = clamp(fwidth(d), 0.005, 0.024);
	float chalk = 1.0 - smoothstep(width - blur, width + blur, d);
	float shade = 1.0 - smoothstep(width, width + 0.021, d);
	ALBEDO = mix(color * vec3(0.51, 0.43, 0.55), color, max(chalk, 1.0 - shade));
	// Linear blending lifts dark soil much more than sRGB blending.
	// Keep the ground visible through the fill without weakening the brackets.
	float fill = OUTPUT_IS_SRGB ? 0.034 : 0.008;
	ALPHA = (mix(fill, 0.034, shade) + chalk * (0.64 + 0.19 * tooth) + shade * 0.12) * strength;
}
