shader_type spatial;
render_mode cull_disabled;
// Every plant in the garden. The mesh carries its own colors, and the plant's state drives
// droop and yellowing, so a change in health never needs a new mesh.
//
// COLOR.a is how much a surface can yellow (leaves 1, fruit and flowers 0).
// UV.x is how far a vertex sinks when the plant droops, and UV.y how much the wind moves it.
#include "meadow.gdshaderinc"
#include "toon_light.gdshaderinc"

instance uniform float droop : hint_range(0.0, 1.0) = 0.0;
instance uniform float yellowing : hint_range(0.0, 1.0) = 0.0;
instance uniform float wetness : hint_range(0.0, 1.0) = 0.0;

uniform vec3 yellow : source_color = vec3(0.86, 0.74, 0.32);
uniform float sway = 0.12;

void vertex() {
	vec2 root = MODEL_MATRIX[3].xz;
	VERTEX.xz *= 1.0 - droop * 0.18 * clamp(UV.x, 0.0, 1.0);
	VERTEX.y = max(VERTEX.y * (1.0 - droop * 0.06) - droop * UV.x * 0.45, min(VERTEX.y, 0.02));
	float gust = wind_at(root + VERTEX.xz * 0.5, TIME);
	float flutter = sin(TIME * 2.6 + VERTEX.y * 3.0 + root.x * 5.0) * 0.25;
	VERTEX.xz += vec2(0.8, 0.55) * (gust + flutter) * sway * UV.y * (1.0 - droop * 0.6);
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	// Leaves pass on some light from the sky, which keeps thick foliage from going dark.
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	NORMAL = normalize(mix(NORMAL, up, 0.35 * COLOR.a));
	vec3 color = mix(COLOR.rgb, yellow * (0.55 + 0.6 * COLOR.g), yellowing * COLOR.a);
	ALBEDO = color * (1.0 + wetness * 0.08);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
