shader_type spatial;
render_mode blend_mix, depth_draw_opaque;
#include "noise.gdshaderinc"
#include "toon_light.gdshaderinc"
#include "season.gdshaderinc"

uniform sampler2D field : filter_linear, repeat_disable;
uniform float ground_size = 128.0;
uniform vec3 deep_color : source_color = vec3(0.18, 0.39, 0.46);
uniform vec3 shallow_color : source_color = vec3(0.39, 0.58, 0.47);
uniform vec3 sky_tint : source_color = vec3(0.65, 0.85, 0.95);

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world_position.xz;
	vec4 land = texture(field, at / ground_size + 0.5);
	float inside = -land.b;
	vec2 drift = vec2(TIME * 0.10, TIME * 0.07);
	// Small watercolour strokes follow the bank and break up the reflected canopy.
	vec2 flow = vec2(2.35, 1.38) * at + 0.38 * value_noise(at * 1.4);
	float wash = value_noise(at * 0.54 + drift * 0.32);
	float ripple = value_noise(flow + drift * 1.4) * 0.6 + value_noise(flow * 2.45 - drift) * 0.4;
	vec3 color = mix(shallow_color, deep_color, smoothstep(0.0, 3.8, inside + wash * 0.72));
	float reflection = smoothstep(0.39, 0.79, wash + 0.38 * (ripple - 0.5));
	color = mix(color, vec3(0.106, 0.21, 0.122), reflection * (1.0 - smoothstep(0.1, 3.7, inside)) * 0.57);
	float glance = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	color = mix(color, sky_tint, (0.06 + 0.23 * glance) * (0.57 + ripple));
	// Short, broken reflections stretch along the waterline.
	vec2 streaks = at * vec2(5.0, 8.0) + vec2(wash, ripple * 2.0);
	float pools = value_noise(streaks * 0.36 + drift);
	float fleck = value_noise(streaks - drift * 2.2);
	color = mix(color, sky_tint, smoothstep(0.47, 0.82, pools) * (0.068 + 0.12 * glance));
	float glint = smoothstep(0.69, 0.86, ripple) + smoothstep(0.78, 0.96, fleck) * smoothstep(0.4, 0.8, pools);
	float edge = inside + (value_noise(at * 1.8 + drift) - 0.5) * 0.29;
	float lap = smoothstep(0.88, 1.0, cos(edge * 14.0 - TIME * 0.86));
	color = mix(color, vec3(0.94, 0.94, 0.73), glint * 0.31 + lap * ripple * (1.0 - smoothstep(0.1, 1.45, edge)) * 0.54);
	// Stagger the expanding rings so a rain shower has no visible grid.
	vec2 cell = at * 2.6;
	float phase = fract(TIME * 1.29 + hash21(floor(cell)));
	vec2 center = vec2(0.31) + 0.38 * vec2(hash21(floor(cell) + 4.0), hash21(floor(cell) + 9.0));
	float ring = abs(length(fract(cell) - center) - 0.29 * phase);
	float drop = smoothstep(0.38, 0.68, hash21(floor(cell) + 2.0)) * (1.0 - smoothstep(0.007, 0.035, ring)) * (1.0 - phase);
	color += vec3(0.34, 0.39, 0.42) * wet_ground * drop;
	// Ice creeps in from the edges while snow lies.
	float ice = smoothstep(0.0, 0.8, snow_cover * 6.0 - max(inside, 0.0) + (ripple - 0.5) * snow_cover);
	color = mix(color, vec3(0.80, 0.90, 0.94) + 0.04 * smoothstep(0.6, 0.65, value_noise(at * 1.3)), ice);
	ALBEDO = color;
	ALPHA = mix(mix(0.42, 0.94, smoothstep(0.3, 3.0, inside)), 0.97, ice);
	ALPHA *= smoothstep(-0.08, 0.27, world_position.y - land.a);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
