shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
// The glass of a jar: clear in the middle, and milky green along its edges like an old bottle.
#include "noise.gdshaderinc"
#include "season.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.71, 0.86, 0.79);
varying vec3 local;

void vertex() {
	local = VERTEX;
}

#include "model_light.gdshaderinc"

void fragment() {
	garden_position = (MODEL_MATRIX * vec4(local, 1.0)).xyz;
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float wash = value_noise(local.xy * 14.0 + local.z * 9.0);
	// One bent window of light, drawn with a dry brush.
	vec3 look = NORMAL + vec3(0.42, -0.46, 0.0);
	float window = (1.0 - smoothstep(0.17, 0.25, length(look.xy * vec2(1.7, 0.9)))) * smoothstep(0.22, 0.42, wash);
	float rim = smoothstep(0.45, 0.95, edge + 0.12 * (wash - 0.5));
	ALBEDO = garden_albedo(mix(garden_pigment(tint), vec3(0.98, 1.0, 0.94), max(window, rim * 0.3)));
	ALPHA = clamp(0.07 + 0.5 * rim + 0.55 * window, 0.0, 0.86);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sunlight = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? garden_sun(LIGHT, INV_VIEW_MATRIX, TIME) : 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * model_light(NORMAL, LIGHT, VIEW, VIEW_MATRIX[1].xyz,
		sunlight, LIGHT_IS_DIRECTIONAL, 0.16);
}
