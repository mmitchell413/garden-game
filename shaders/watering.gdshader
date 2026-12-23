shader_type spatial;
render_mode blend_mix, depth_draw_never;
#include "noise.gdshaderinc"
#include "palette.gdshaderinc"
#include "model_light.gdshaderinc"
#include "toon_light.gdshaderinc"

// The mesh points along -Z. Pull the back of each bead into a short brush tip.
void vertex() {
	float tail = smoothstep(-0.003, 0.012, VERTEX.z);
	VERTEX.xy *= 1.0 - 0.48 * tail;
}

void fragment() {
	garden_position = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 up = VIEW_MATRIX[1].xyz;
	float sky = dot(NORMAL, up);
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// A cool foot, reflected sky and one small creamy glint on the lit shoulder.
	vec3 water = mix(vec3(0.22, 0.52, 0.57), vec3(0.62, 0.85, 0.87), smoothstep(-0.61, 0.32, sky));
	float shine = smoothstep(0.77, 0.95, dot(NORMAL, normalize(VIEW + up * 0.88)));
	water = mix(water, vec3(1.0, 0.97, 0.81), 0.83 * shine);
	ALBEDO = garden_albedo(water);
	ALPHA = 0.68 + 0.25 * max(rim, shine);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
