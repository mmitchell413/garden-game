shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
#include "noise.gdshaderinc"
#include "season.gdshaderinc"
#include "model_light.gdshaderinc"
#include "toon_light.gdshaderinc"
#include "water_light.gdshaderinc"

uniform sampler2D field : filter_linear, repeat_disable;
uniform float ground_size = 128.0;
uniform vec3 pool : source_color = vec3(0.17, 0.41, 0.43);
uniform float impact = -10.0;
// 0 or 1 for a lake that freezes on days of its own, and below zero to go by the snow.
uniform float iced = -1.0;
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	garden_position = world_position;
	vec2 at = world_position.xz;
	float depth = world_position.y - texture(field, at / ground_size + 0.5).a;
	float frost = iced < 0.0 ? smoothstep(0.05, 0.65, snow_cover) : iced;
	vec2 flow = UV + vec2(0.0, TIME * 0.48);
	float wash = value_noise(flow * vec2(2.8, 1.6));
	float eddy = value_noise(flow * vec2(8.0, 4.5) + 1.7 * wash);
	float edge = 1.0 - smoothstep(0.035, 0.24, depth);
	float sky = pow(1.0 - abs(normalize(CAMERA_POSITION_WORLD - world_position).y), 2.0);
	// Stationary submerged pebbles seen through the moving surface. Fade
	// the small shoulders into the pool before they turn into speckle.
	vec2 bed = at * vec2(4.4, 5.2) + 0.096 * vec2(wash, eddy);
	float stone_seed = hash21(floor(bed));
	vec2 center = fract(bed) - 0.5 + 0.17 * (fract(stone_seed * vec2(5.1, 11.9)) - 0.5);
	float radius = length(center * vec2(0.93, 1.12));
	float fade = 1.0 - smoothstep(0.09, 0.37, length(fwidth(bed)));
	float stone = fade * smoothstep(0.28, 0.64, stone_seed) * (1.0 - smoothstep(0.21, 0.37, radius));
	vec3 base = mix(garden_pigment(pool), vec3(0.32, 0.41, 0.22), edge * 0.62);
	vec3 pebble = mix(vec3(0.11, 0.19, 0.16), vec3(0.44, 0.46, 0.28), smoothstep(-0.16, 0.12, center.y));
	base = mix(base, pebble, stone * (0.11 + 0.42 * edge) * (1.0 - sky));
	// Soft ripples gather around the landings and break into short sun catches.
	float lap = abs(depth - 0.155 + 0.026 * sin(TIME * 1.8 + 6.0 * wash));
	float light = wave_catch(wash, eddy);
	base += vec3(0.13, 0.16, 0.127) * (light + (1.0 - smoothstep(0.007, 0.034, lap)) * smoothstep(0.42, 0.78, wash));
	base = mix(base, reflected_sky(0.28 + 0.25 * wash), sky * (0.48 + wash * 0.31));
	float foam = 1.0 - smoothstep(0.0, 0.043, abs(depth - 0.082 + 0.04 * (eddy - 0.5)));
	float churn = 1.0 - smoothstep(0.16, 1.04, length(vec2(UV.x, UV.y - impact)));
	float broken = smoothstep(0.51, 0.75, eddy);
	base += vec3(0.29, 0.36, 0.35) * (broken * (foam + churn) + smoothstep(0.76, 0.88, wash) * broken + rain_rings(at, TIME));
	if (UV2.x > 0.5) {
		float lines = value_noise(UV * vec2(22.0, 3.6) + vec2(0.0, TIME * 4.2));
		float fringe = smoothstep(0.71, 0.98, abs(UV.x) / (0.46 - UV2.y * 0.13));
		base = mix(base, vec3(0.71, 0.88, 0.91), 0.19 + UV2.y * 0.22 + lines * 0.38 + fringe * 0.19);
	}
	ALBEDO = garden_albedo(mix(base, vec3(0.63, 0.77, 0.84) + 0.08 * value_noise(at * 4.0), frost));
	ALPHA = smoothstep(-0.035, 0.09, depth) * mix(0.59 + 0.28 * sky, 0.95, frost);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
