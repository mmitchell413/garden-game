shader_type spatial;
render_mode cull_disabled;
#include "noise.gdshaderinc"
#include "season.gdshaderinc"

varying vec3 local;

void vertex() {
	local = VERTEX;
}

#include "model_light.gdshaderinc"

void fragment() {
	garden_position = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// The generator leaves the cap, rafters and bindings at UV zero.
	// The other two UV ranges each describe a single spot or palm bundle.
	vec2 p = vec2(local.x + 0.57 * local.z, local.y - 0.43 * local.z);
	float wash = value_noise(p * 3.4) - 0.5;
	float detail = 1.0 - smoothstep(0.005, 0.028, length(fwidth(p)));
	float grain = detail * (pigment_noise(p * 49.0) - 0.5);
	vec3 base = COLOR.rgb;
	if (UV.x > 19.5) {
		// Meadow mushrooms have a single uninterrupted dome.
		vec3 cap = normalize(local - vec3(0.0, 0.493, 0.0));
		float nearest = 2.0;
		for (int i = 0; i < 10; i++) {
			float a = float(i) * 2.4;
			int band = i % 4;
			float tilt = band == 0 ? 0.36 : (band == 1 ? 0.68 : (band == 2 ? 0.965 : 1.173));
			vec3 center = vec3(cos(a) * sin(tilt), cos(tilt), sin(a) * sin(tilt));
			nearest = min(nearest, distance(cap, center) / (0.104 + 0.038 * sin(3.4 * float(i))));
		}
		float blur = 0.038 + min(fwidth(nearest) * 0.74, 0.48);
		float spot = nearest + 0.13 * wash + 0.076 * grain;
		float lip = smoothstep(0.63, 1.05, spot);
		vec3 cream = mix(vec3(1.0, 0.916, 0.716), vec3(0.83, 0.53, 0.29), lip);
		float edge = 1.0 - smoothstep(0.527, 0.61, local.y + grain * 0.021 + wash * 0.04);
		base = mix(base, vec3(0.98, 0.68, 0.32), 0.64 * edge);
		float flecks = smoothstep(0.72, 0.9, volume_noise(local * 43.0));
		base += vec3(0.155, 0.118, 0.054) * flecks * detail;
		base = mix(cream, base, smoothstep(0.94 - blur, 0.94 + blur, spot));
		base *= 1.0 + 0.16 * (volume_noise(local * 8.0) - 0.5) + 0.072 * grain;
	} else if (UV.x > 2.5) {
		float x = (UV.x - 3.5) * 2.0;
		float along = UV.y;
		float bend = x + 0.047 * sin(along * 6.0 + wash * 3.0);
		float strands = value_noise(vec2(bend * 5.0 + 2.6 * (local.x + local.z), 2.0 * along + local.y));
		float fine = detail * (pigment_noise(vec2(bend * 16.0 + 4.0 * (local.x + local.z), along * 5.0)) - 0.5);
		// Round the end of the bundle and split its lip into uneven wisps.
		float fringe = 0.902 + 0.066 * (strands - 0.5) + 0.034 * fine;
		float edge = fringe - along - 0.138 * pow(abs(bend), 2.8);
		if (edge < 0.0) {
			discard;
		}
		float crease = smoothstep(0.27, 0.39, fine) * smoothstep(0.27, 0.84, along);
		base *= 0.953 + 0.094 * strands + 0.032 * fine + 0.12 * wash - 0.16 * crease;
		base += vec3(0.13, 0.073, 0.018) * (1.0 - smoothstep(0.0, 0.065, edge));
	} else if (UV.x > 0.5) {
		vec2 spot = (UV - vec2(1.5, 0.5)) * 2.0;
		float radius = length(spot) + 0.037 * wash + 0.014 * grain;
		if (radius > 0.946) {
			discard;
		}
		float rim = smoothstep(0.704, 0.87, radius);
		base = mix(base, vec3(0.62, 0.19, 0.09), rim * 0.73);
		base *= 0.95 + 0.1 * wash + 0.054 * grain;
	} else {
		float stroke = value_noise(p * vec2(16.0, 10.0)) - 0.5;
		base *= 1.0 + 0.082 * wash + 0.037 * stroke + 0.023 * grain;
	}
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = mix(base * (1.0 - wet_ground * 0.12), SNOW,
		snow_on(dot(NORMAL, VIEW_MATRIX[1].xyz), wash + 0.5));
	ALBEDO = garden_albedo(ALBEDO);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sunlight = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? garden_sun(LIGHT, INV_VIEW_MATRIX, TIME) : 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * model_light(NORMAL, LIGHT, VIEW, VIEW_MATRIX[1].xyz,
		sunlight, LIGHT_IS_DIRECTIONAL, 0.19);
}
