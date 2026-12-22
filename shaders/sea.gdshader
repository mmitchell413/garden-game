shader_type spatial;
render_mode depth_draw_opaque;
// Open sea around a coast. The field's alpha holds the height of the land.
#include "noise.gdshaderinc"
#include "toon_light.gdshaderinc"
#include "season.gdshaderinc"

uniform sampler2D field : filter_linear, repeat_disable;
uniform float ground_size = 128.0;
uniform float sea_level = -1.0;
uniform vec3 deep_color : source_color = vec3(0.16, 0.45, 0.60);
uniform vec3 shallow_color : source_color = vec3(0.42, 0.78, 0.76);
uniform vec3 sky_tint : source_color = vec3(0.68, 0.87, 0.95);

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world_position.xz;
	float away = length(world_position - (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz);
	float is_near = 1.0 - smoothstep(60.0, 160.0, away);
	vec2 uv = at / ground_size + 0.5;
	float depth = sea_level - texture(field, uv).a;
	vec2 past = max(abs(uv - 0.5) - 0.5, vec2(0.0));
	depth += (past.x + past.y) * 60.0;
	vec2 drift = vec2(TIME * 0.16, TIME * 0.11);
	float ripple = value_noise(at * 0.8 + drift) + value_noise(at * 1.7 - drift * 1.6);
	vec3 color = mix(shallow_color, deep_color, smoothstep(0.4, 4.5, depth));
	color *= 0.96 + 0.08 * value_noise(at * 0.05 + drift * 0.2);
	color = mix(color, sky_tint, smoothstep(1.3, 1.36, ripple) * 0.4 * is_near);

	// Waves wash up the beach and slip back.
	float reach = depth + (value_noise(at * 0.5 + drift) - 0.5) * 0.35;
	float wash = sin(reach * 7.0 + TIME * 0.7) * 0.5 + 0.5;
	color = mix(color, vec3(0.97), smoothstep(0.72, 0.86, wash) * (1.0 - smoothstep(0.35, 1.1, reach)) * 0.75);

	float glance = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	color = mix(color, sky_tint, glance * 0.4);
	float drops = step(0.94, hash21(floor(at * 4.0) + floor(TIME * 5.0) * 1.7));
	color = mix(color, vec3(0.9, 0.96, 0.98), drops * wet_ground * 0.3 * is_near);
	ALBEDO = color;
	ALPHA = mix(0.66, 0.97, smoothstep(0.1, 1.6, depth));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
