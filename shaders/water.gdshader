shader_type spatial;
render_mode blend_mix, depth_draw_opaque;
#include "noise.gdshaderinc"
#include "season.gdshaderinc"
#include "model_light.gdshaderinc"
#include "toon_light.gdshaderinc"
#include "water_light.gdshaderinc"

uniform sampler2D field : filter_linear, repeat_disable;
uniform float ground_size = 128.0;
uniform vec3 deep_color : source_color = vec3(0.15, 0.32, 0.34);
uniform vec3 shallow_color : source_color = vec3(0.39, 0.58, 0.47);
uniform sampler2D bank_profile : filter_linear, repeat_enable;
uniform vec3 pads[6];
uniform float radius = 7.0;

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	garden_position = world_position;
	vec2 at = world_position.xz;
	vec4 land = texture(field, at / ground_size + 0.5);
	float inside = -land.b;
	float depth = world_position.y - land.a;
	vec2 local = at - MODEL_MATRIX[3].xz;
	vec3 ray = normalize(world_position - CAMERA_POSITION_WORLD);
	ray.y = abs(ray.y);
	vec2 look = normalize(ray.xz + vec2(0.0001));
	float time = TIME * (0.45 + 0.55 * wind_strength);
	vec2 drift = vec2(0.09, 0.055) * time;
	float wash = value_noise(at * 0.73 - drift * 0.3);
	float ripple = value_noise(at * vec2(2.4, 4.2) + drift + wash);
	float fleck = value_noise(at * vec2(6.7, 10.0) - drift * 1.75 + ripple);
	float wobble = (ripple - 0.5 + 0.35 * (fleck - 0.5)) * (0.35 + 0.65 * wind_strength);
	vec3 color = mix(garden_pigment(shallow_color), garden_pigment(deep_color), smoothstep(0.02, 0.94, depth + 0.16 * (wash - 0.5)));

	// Intersect the reflected ray with a cylinder at the pond rim.
	float b = dot(local, look);
	float travel = max(0.0, sqrt(max(0.0, b*b + radius*radius - dot(local, local))) - b);
	vec2 hit = local + travel * look;
	float height = travel * ray.y / max(length(ray.xz), 0.001);
	float angle = atan(hit.y, hit.x) / TAU + wobble * 0.008;
	vec2 bank = texture(bank_profile, vec2(angle, 0.5)).rg;
	float reflected_height = height + wobble * 0.34;
	float stone = 1.0 - smoothstep(bank.x - 0.045, bank.x + 0.045, reflected_height);
	float reed = 1.0 - smoothstep(bank.y - 0.07, bank.y + 0.07, reflected_height);
	float trees = value_noise(hit * 0.55) + 0.22 * wash;
	float canopy = 1.0 - smoothstep(0.12, 1.95, reflected_height - 2.6 * trees - wobble);
	vec3 reflection = reflected_sky(ray.y + wobble * 0.15);
	reflection = mix(reflection, vec3(0.135, 0.225, 0.165) * (0.66 + wash), canopy);
	reflection = mix(reflection, vec3(0.31, 0.22, 0.16), stone);
	reflection = mix(reflection, vec3(0.07, 0.105, 0.039), reed);
	float glance = 1.0 - smoothstep(0.03, 0.72, ray.y);
	color = mix(color, reflection, 0.12 + 0.24 * glance + 0.075 * ripple);
	color *= 0.92 + 0.12 * wash + 0.07 * fleck;

	// A dark contact and a broken line of light around each floating pad.
	float gap = radius;
	for (int i = 0; i < 6; i++) {
		gap = min(gap, length(local - pads[i].xy) - pads[i].z);
	}
	float lap = 1.0 - smoothstep(0.008, 0.043, abs(gap - 0.115 + wobble * 0.09));
	float bank_lap = 1.0 - smoothstep(0.009, 0.045, abs(depth - 0.112 + wobble * 0.065));
	float sparkle = smoothstep(0.68, 0.89, 0.58 * ripple + 0.42 * fleck);
	float sun = light_path(ray, ripple);
	color *= 0.76 + 0.24 * smoothstep(-0.12, 0.15, gap);
	color += vec3(0.26, 0.23, 0.16) * (lap + bank_lap) * smoothstep(0.34, 0.76, fleck);
	color += vec3(0.14, 0.14, 0.11) * sparkle + vec3(0.5) * rain_rings(at, TIME);
	// Ice creeps in from the edges while snow lies.
	float ice = smoothstep(0.0, 0.8, snow_cover * 6.0 - max(inside, 0.0) + (ripple - 0.5) * snow_cover);
	color = mix(color, vec3(0.80, 0.90, 0.94) + 0.04 * smoothstep(0.6, 0.65, value_noise(at * 1.3)), ice);
	ALBEDO = garden_albedo(color);
	EMISSION = light_tint * sun * (0.06 + 0.62 * sparkle) * (1.0 - ice);
	ALPHA = mix(mix(0.46, 0.95, smoothstep(0.06, 0.68, depth)), 0.97, ice);
	ALPHA *= smoothstep(-0.02, 0.13, depth);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
