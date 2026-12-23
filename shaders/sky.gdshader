shader_type sky;
render_mode use_debanding;
#include "noise.gdshaderinc"

uniform vec3 top_color : source_color = vec3(0.35, 0.60, 0.85);
uniform vec3 horizon_color : source_color = vec3(0.80, 0.90, 0.92);
uniform vec3 sun_color : source_color = vec3(1.0, 0.93, 0.75);
uniform vec3 cloud_color : source_color = vec3(1.0);
uniform vec3 cloud_shade : source_color = vec3(0.75, 0.80, 0.88);
uniform vec3 sun_direction = vec3(0.0, 1.0, 0.0);
uniform vec3 moon_direction = vec3(0.0, -1.0, 0.0);
uniform float star_amount : hint_range(0.0, 1.0) = 0.0;
uniform float storm_glow : hint_range(0.0, 1.0) = 0.0;
uniform float sun_veil : hint_range(0.0, 1.0) = 0.0;
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.45;

void sky() {
	float up = EYEDIR.y;
	float clear_day = smoothstep(0.12, 0.59, sun_direction.y) * (1.0 - sun_veil);
	vec3 color = mix(horizon_color, top_color, pow(clamp(up, 0.0, 1.0), 0.44 - 0.115 * clear_day));

	float to_sun = dot(EYEDIR, sun_direction);
	color += sun_color * pow(max(to_sun, 0.0), 10.0) * 0.22 * (1.0 - sun_veil);
	color = mix(color, sun_color * 1.25, smoothstep(0.9975, 0.9983, to_sun) * (1.0 - sun_veil));

	// Stars sit on a grid over the sky dome and twinkle.
	if (star_amount > 0.0 && up > 0.0) {
		vec2 dome = EYEDIR.xz / (1.0 + up) * 60.0;
		vec2 cell = floor(dome);
		float chance = hash21(cell);
		vec2 center = vec2(hash21(cell + vec2(7.0, 29.0)), hash21(cell + vec2(31.0, 3.0))) * 0.6 + 0.2;
		float size = 0.05 + 0.09 * hash21(cell + vec2(9.0, 17.0));
		float star = 1.0 - smoothstep(size * 0.5, size, distance(fract(dome), center));
		float twinkle = 0.75 + 0.25 * sin(TIME * 2.0 + chance * 80.0);
		color += star * step(0.72, chance) * twinkle * star_amount * smoothstep(0.02, 0.25, up);
	}

	float to_moon = dot(EYEDIR, moon_direction);
	float moon = smoothstep(0.9970, 0.9976, to_moon);
	// Moving the shadow sideways turns the full disc into a crescent.
	vec3 sideways = normalize(cross(moon_direction, vec3(0.2, 1.0, 0.1)));
	moon *= 1.0 - smoothstep(0.9970, 0.9976, dot(EYEDIR, normalize(moon_direction + sideways * 0.035)));
	color = mix(color, vec3(1.0, 0.97, 0.86), moon * star_amount);
	color += vec3(0.5, 0.6, 0.8) * pow(max(to_moon, 0.0), 60.0) * 0.10 * star_amount;

	if (up > 0.01) {
		vec2 at = EYEDIR.xz / (up + 0.22) * 1.5 + TIME * vec2(0.006, 0.003);
		// High, thin wisps move independently behind the sunlit billows.
		vec2 high = at * vec2(0.86, 2.6) - TIME * vec2(0.004, 0.002);
		float veil = smoothstep(0.48, 0.84, value_noise(high) * 0.62 + value_noise(high * 2.6) * 0.38);
		color = mix(color, cloud_color, veil * 0.14 * smoothstep(0.05, 0.46, up));
		// A low bank of small, hazy clouds behind the nearer billows.
		vec2 low = EYEDIR.xz / (up + 0.12) * 2.4 + TIME * vec2(0.003, 0.005);
		float bank = value_noise(low) * 0.61 + value_noise(low * 2.13) * 0.25 + value_noise(low * 5.1) * 0.14;
		float threshold = 0.82 - 0.59 * cloud_cover;
		float band = smoothstep(0.015, 0.13, up) * (1.0 - smoothstep(0.14, 0.38, up));
		color = mix(color, mix(cloud_shade, cloud_color, 0.57),
			band * smoothstep(threshold - 0.055, threshold + 0.09, bank) * 0.51);

		// Broad shapes carry the light. Offset smaller curls towards the sun.
		// A less oblique projection keeps the cloud bases rounded near the hills.
		vec2 uv = EYEDIR.xz / (up + 0.46) * 4.4 + TIME * vec2(0.012, 0.006);
		float curl = value_noise(uv * 6.8) - 0.5;
		uv += 0.13 * (value_noise(uv * 2.8) - 0.5) + 0.041 * curl;
		float puff = fbm(uv) - 0.038 * (1.0 - sun_veil);
		// Rounded banks stay soft at the horizon. Pick out the nearer sunlit curls.
		float near_cloud = smoothstep(0.09, 0.46, up);
		float contour = puff + 0.018 * curl * near_cloud;
		float cloud = smoothstep(threshold - 0.032, threshold + 0.081 - 0.045 * near_cloud, contour);
		vec2 light_step = sun_direction.xz * 0.16 - EYEDIR.xz * 0.085;
		float depth = fbm(uv + light_step) - 0.038 * (1.0 - sun_veil);
		float light = smoothstep(-0.061, 0.13, puff - depth + 0.027 * curl);
		float rim = 1.0 - smoothstep(0.014, 0.087, contour - threshold);
		vec3 billow = mix(cloud_shade, cloud_color, 0.17 + 0.79 * light);
		billow += cloud_color * (0.086 * rim * light + 0.029 * curl) * (1.0 - sun_veil);
		color = mix(color, billow, cloud * smoothstep(0.035, 0.195, up) * 0.93);
	}
	color += vec3(0.20, 0.19, 0.26) * storm_glow * (1.0 - smoothstep(0.0, 0.5, abs(up - 0.15)));
	COLOR = color;
}
