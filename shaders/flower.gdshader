shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
// Meadow flowers. UV.x marks petals, which take the instance's colour.
#include "meadow.gdshaderinc"
#include "toon_light.gdshaderinc"

global uniform float bloom;

varying vec3 petal_color;

void vertex() {
	vec2 root = MODEL_MATRIX[3].xz;
	float height = VERTEX.y - MODEL_MATRIX[3].y;
	VERTEX.xz += vec2(0.8, 0.55) * wind_at(root, TIME) * 0.16 * height;
	// Flowers fade away one by one as the year cools, and return in spring.
	float is_out = step(fract(root.x * 7.31 + root.y * 3.17), bloom * 1.01 - 0.01);
	VERTEX = mix(MODEL_MATRIX[3].xyz - vec3(0.0, 0.1, 0.0), VERTEX, is_out);
	petal_color = INSTANCE_CUSTOM.rgb;
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = mix(mix(COLOR.rgb, petal_color, UV.x), SNOW, snow_cover * 0.5);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
