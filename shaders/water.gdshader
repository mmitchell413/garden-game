shader_type spatial;
render_mode blend_mix, depth_draw_opaque;
#include "noise.gdshaderinc"
#include "toon_light.gdshaderinc"

uniform sampler2D field : filter_linear, repeat_disable;
uniform float ground_size = 128.0;
uniform vec3 deep_color : source_color = vec3(0.20, 0.47, 0.55);
uniform vec3 shallow_color : source_color = vec3(0.47, 0.74, 0.70);
uniform vec3 sky_tint : source_color = vec3(0.65, 0.85, 0.95);

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world_position.xz;
	float inside = -texture(field, at / ground_size + 0.5).b;
	vec2 drift = vec2(TIME * 0.10, TIME * 0.07);
	float ripple = value_noise(at * 1.4 + drift) + value_noise(at * 2.3 - drift * 1.6);
	vec3 color = mix(shallow_color, deep_color, smoothstep(0.6, 4.5, inside));
	color = mix(color, sky_tint, smoothstep(1.28, 1.34, ripple) * 0.45);

	// Lazy rings lapping at the shore.
	float edge = inside + (value_noise(at * 1.8 + drift * 2.0) - 0.5) * 0.5;
	float lap = smoothstep(0.75, 0.85, sin(edge * 7.0 - TIME * 0.8) * 0.5 + 0.5);
	color = mix(color, vec3(0.95), lap * (1.0 - smoothstep(0.7, 2.0, edge)) * 0.6);

	float glance = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(color, sky_tint, glance * 0.5);
	ALPHA = mix(0.72, 0.94, smoothstep(0.3, 3.0, inside));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
