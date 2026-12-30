shader_type spatial;
// The reflecting pool: water so still that it holds the sky. Clouds by day, and the moon and
// stars by night. The moon is painted in, so that everybody finds it.
#include "noise.gdshaderinc"
#include "season.gdshaderinc"

uniform vec3 shallow : source_color = vec3(0.4, 0.63, 0.64);
uniform vec3 deep : source_color = vec3(0.13, 0.33, 0.37);
uniform float night : hint_range(0.0, 1.0) = 0.0;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

#include "model_light.gdshaderinc"

void fragment() {
	garden_position = (MODEL_MATRIX * vec4(local, 1.0)).xyz;
	vec2 at = garden_position.xz;
	vec2 drift = vec2(0.05, 0.034) * TIME;
	float wash = value_noise(at * 2.3 + drift);
	vec2 wobble = vec2(value_noise(at * vec2(5.0, 11.0) + drift * 2.0), value_noise(at * vec2(7.0, 10.0) - drift * 2.0 + 4.0)) - 0.5;
	// What the surface mirrors, by the way the view bounces off it.
	vec3 bounced = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, normalize(NORMAL)), 0.0)).xyz;
	vec2 sky = bounced.xz / max(bounced.y + 0.35, 0.1) + wobble * 0.05;
	float glance = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec3 color = mix(garden_pigment(deep), garden_pigment(shallow), 0.35 + 0.5 * smoothstep(0.2, 0.8, wash) + 0.2 * glance);
	float cloud = smoothstep(0.52, 0.62, value_noise(sky * 1.9 + drift * 0.3 + 3.0) * 0.68 + value_noise(sky * 5.3 + 8.0) * 0.32);
	color = mix(color, vec3(0.86, 0.93, 0.92), cloud * 0.55 * (1.0 - night));
	// A darker rim, where the stones lean over it.
	vec2 inside = vec2(1.08, 0.43) - abs(local.xz);
	color *= mix(1.0, 0.86, smoothstep(0.1, 0.4, min(inside.x, inside.y)));
	// Thin curls, as on the other small waters, but few and faint.
	float curl = value_noise(at * 9.0 + drift * 1.2 + wobble);
	float lines = (1.0 - smoothstep(0.01, 0.045, abs(curl - 0.52))) * smoothstep(0.5, 0.66, value_noise(at * 6.0 - drift + 5.0));
	color = mix(color, vec3(0.8, 0.92, 0.9), 0.3 * lines * (1.0 - 0.7 * night));
	color *= mix(0.72, 1.0, smoothstep(0.0, 0.09, min(inside.x, inside.y) + 0.02 * wash));
	vec3 glow = vec3(0.0);
	if (night > 0.01 && snow_cover < 0.45) {
		color = mix(color, vec3(0.045, 0.075, 0.16), 0.8 * night);
		glow += mix(vec3(0.008, 0.018, 0.05), vec3(0.035, 0.05, 0.1), wash * glance + 0.5 * cloud) * night;
		vec2 moon = local.xz - vec2(0.42, 0.02) + wobble * vec2(0.05, 0.03);
		float far = length(moon);
		float disc = smoothstep(0.125, 0.117, far);
		float seas = smoothstep(0.5, 0.75, value_noise(moon * 21.0 + 4.0));
		glow += night * (disc * mix(vec3(0.72, 0.68, 0.5), vec3(0.42, 0.42, 0.4), seas * 0.8) + 0.13 * vec3(0.6, 0.65, 0.8) * exp(-far * 6.5));
		// Stars in cells of the pool, that move a little with the eye.
		vec2 field = (local.xz + sky * 0.12) * 9.0;
		vec2 cell = floor(field);
		vec2 spot = vec2(hash21(cell), hash21(cell + 17.0)) * 0.7 + 0.15;
		float size = 0.03 + 0.05 * hash21(cell + 31.0);
		float twinkle = 0.65 + 0.35 * sin(TIME * (0.7 + hash21(cell + 5.0)) + 9.0 * hash21(cell + 3.0));
		float star = smoothstep(size, size * 0.4, length(fract(field) - spot)) * step(0.45, hash21(cell + 57.0));
		glow += night * star * twinkle * (1.0 - disc) * vec3(0.75, 0.8, 0.9);
	}
	if (snow_cover > 0.45) {
		color = mix(color, vec3(0.83, 0.92, 0.96), smoothstep(0.45, 0.7, snow_cover) * (0.7 + 0.2 * wash));
	}
	ALBEDO = garden_albedo(color);
	EMISSION = glow;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sunlight = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? garden_sun(LIGHT, INV_VIEW_MATRIX, TIME) : 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * model_light(NORMAL, LIGHT, VIEW, VIEW_MATRIX[1].xyz,
		sunlight, LIGHT_IS_DIRECTIONAL, 0.16);
}
