shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "noise.gdshaderinc"

// Chalk circles on the soil: how much room plants like, and where a tool will work.
// How far the middle of the line is from the middle of the tile, whose sides are "side" long.
instance uniform float radius = 0.5;
instance uniform float side = 1.0;
instance uniform vec4 tint : source_color = vec4(0.97, 0.92, 0.83, 1.0);
// 1 for a dashed line.
instance uniform float dashed = 0.0;
// The sides of the bed as two corners in the world. Roots stop there, and so do circles.
instance uniform vec4 bounds = vec4(-1000.0, -1000.0, 1000.0, 1000.0);
uniform float line = 0.03;
// How far to draw the circle in front of the clods it lies on.
const float LIFT = 0.45;

varying vec2 ground;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ground = world.xz;
	// Straight towards the eye, so it looks no different but clods cannot cover it.
	world += normalize(CAMERA_POSITION_WORLD - world) * LIFT;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	if (any(lessThan(ground, bounds.xy)) || any(greaterThan(ground, bounds.zw))) {
		discard;
	}
	vec2 paper = (UV - 0.5) * side;
	float tooth = value_noise(ground * 60.0);
	float d = abs(length(paper) - radius) + (tooth - 0.5) * 0.012;
	float blur = clamp(fwidth(length(paper)), 0.005, 0.03);
	float chalk = 1.0 - smoothstep(line - blur * 0.5, line + blur, d);
	float edge = 1.0 - smoothstep(line, line + 0.03, d);
	// Whole dashes only, about as long at any size.
	float dashes = max(6.0, floor(radius * 14.0));
	float wave = abs(fract(atan(paper.y, paper.x) / TAU * dashes) - 0.5);
	float gap = mix(1.0, 1.0 - smoothstep(0.27, 0.33, wave), dashed);
	float inside = 1.0 - smoothstep(radius - 0.02, radius, length(paper));
	ALBEDO = mix(tint.rgb * vec3(0.42, 0.36, 0.44), tint.rgb, max(chalk, 1.0 - edge));
	ALPHA = (inside * 0.05 + (chalk * (0.7 + 0.2 * tooth) + (edge - chalk) * 0.3) * gap) * tint.a;
}
