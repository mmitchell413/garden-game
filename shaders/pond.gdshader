shader_type spatial;
render_mode blend_mix, depth_draw_opaque;
// The still, shallow water of a lily pond.
#include "noise.gdshaderinc"
#include "season.gdshaderinc"
#include "model_light.gdshaderinc"
#include "toon_light.gdshaderinc"

uniform vec3 water_color : source_color = vec3(0.30, 0.56, 0.58);
uniform vec3 sky_tint : source_color = vec3(0.65, 0.85, 0.95);

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	garden_position = world_position;
	vec2 at = world_position.xz;
	vec2 drift = vec2(TIME * 0.06, TIME * 0.04);
	float ripple = value_noise(at * 2.2 + drift) + value_noise(at * 3.7 - drift * 1.6);
	vec3 color = mix(water_color, sky_tint, smoothstep(1.24, 1.32, ripple) * 0.5);
	color = mix(color, sky_tint, pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * 0.5);
	float drops = step(0.93, hash21(floor(at * 5.0) + floor(TIME * 5.0) * 1.7));
	color = mix(color, vec3(0.9, 0.96, 0.98), drops * wet_ground * 0.35);
	float ice = smoothstep(0.1, 0.6, snow_cover);
	color = mix(color, vec3(0.80, 0.90, 0.94), ice);
	ALBEDO = color;
	ALPHA = mix(0.72, 0.95, ice);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
