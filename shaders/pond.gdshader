shader_type spatial;
render_mode blend_mix, depth_draw_opaque;
// The still, shallow water of a lily pond.
#include "noise.gdshaderinc"
#include "season.gdshaderinc"
#include "model_light.gdshaderinc"
#include "toon_light.gdshaderinc"
#include "droplets.gdshaderinc"

uniform vec3 water_color : source_color = vec3(0.17, 0.39, 0.45);
uniform vec3 sky_tint : source_color = vec3(0.65, 0.85, 0.95);

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	garden_position = world_position;
	vec2 at = world_position.xz;
	vec2 drift = vec2(TIME * 0.06, TIME * 0.04);
	float ripple = value_noise(at * vec2(1.9, 3.7) + drift) + value_noise(at * vec2(3.1, 6.6) - drift * 1.6);
	float curl = pigment_noise(at * vec2(5.4, 12.0) + ripple - drift);
	vec3 sky = garden_pigment(sky_tint);
	vec3 color = mix(garden_pigment(water_color), sky, smoothstep(1.02, 1.46, ripple) * 0.24);
	color = mix(color, sky, pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * 0.5);
	float stroke = 1.0 - smoothstep(0.018, 0.068, abs(ripple - 1.29));
	color += vec3(0.10, 0.125, 0.12) * stroke * smoothstep(0.48, 0.73, curl);
	color += vec3(0.52, 0.57, 0.59) * splash(at, TIME, length(VERTEX));
	float ice = smoothstep(0.1, 0.6, snow_cover);
	color = mix(color, vec3(0.80, 0.90, 0.94), ice);
	ALBEDO = garden_albedo(color);
	ALPHA = mix(0.82, 0.95, ice);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
