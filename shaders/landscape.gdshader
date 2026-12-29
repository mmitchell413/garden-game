shader_type spatial;
render_mode cull_disabled;
#include "noise.gdshaderinc"
#include "season.gdshaderinc"

instance uniform float thins_out = 0.0;
instance uniform float paving = 0.0;
varying vec3 world;
varying float depth;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	depth = VERTEX.y;
	// Settle small details into their painted underlayer in the distance.
	float distance_out = length(world.xz - CAMERA_POSITION_WORLD.xz);
	VERTEX.y -= (paving > 4.0 && paving != 8.0 ? smoothstep(34.0, 43.0, distance_out) : smoothstep(16.0, 25.0, distance_out)) * 0.58;
}

#include "model_light.gdshaderinc"

void fragment() {
	garden_position = world;
	vec2 p = world.xz + world.y * vec2(0.39, -0.52);
	float wash = value_noise(p * 4.8);
	float stroke = value_noise(p * vec2(16.0, 38.0) + wash);
	float grit = pigment_noise(p * 93.0);
	if (paving == 7.0) {
		// These strokes would cross the grain of the boards.
		stroke = 0.5;
		grit = 0.5;
	} else if (paving == 5.0) {
		stroke = mix(stroke, 0.5, 0.6);
	}
	vec3 base = COLOR.rgb * (0.75 + 0.22 * wash + 0.16 * stroke + 0.13 * grit);
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	if (paving == 2.0) {
		// Broad mineral washes with a pale worn cap.
		float bloom = pigment_noise(p * 44.0 + wash);
		base *= vec3(0.78, 0.8, 0.83) * (0.87 + 0.22 * bloom);
		base += vec3(0.032, 0.026, 0.021) * smoothstep(0.54, 0.96, up) * stroke;
	} else if (paving == 4.0) {
		// Grain follows each chip's curl, independent of its heading.
		float fibre = value_noise(vec2(UV.x * 2.5, UV.y * 11.0 + stroke * 0.53));
		float split = smoothstep(0.68, 0.8, fibre) * (1.0 - smoothstep(0.015, 0.085, fwidth(UV.y)));
		base *= 1.0 - 0.19 * split;
		float wear = smoothstep(0.28, 0.51, abs(UV.y - 0.5));
		base *= vec3(0.94, 1.0, 1.06) * (0.77 + 0.4 * fibre + 0.07 * grit);
		base += vec3(0.044, 0.025, 0.011) * smoothstep(0.48, 0.93, fibre) * max(0.0, up) * (1.0 - wear);
	}
	if (paving == 3.0) {
		float moss = smoothstep(0.62, 0.79, wash * 0.56 + stroke * 0.29 + grit * 0.15);
		base = mix(base, vec3(0.17, 0.19, 0.057), moss * (1.0 - 0.68 * smoothstep(0.021, 0.035, depth)));
	}
	if (paving == 5.0 || paving == 9.0 || paving == 10.0) {
		// Hewn stone: a few broad washes, worn chips and faint layers. UV.x is 1 at the rim.
		float broad = value_noise(p * 2.3 + UV.y * 7.0);
		float layers = value_noise(vec2(p.x + p.y * 0.4, p.y - p.x * 0.3) * vec2(5.0, 15.0) + UV.y * 5.0);
		float chip = smoothstep(0.7, 0.8, value_noise(p * 21.0 + UV.y * 3.0));
		base *= mix(vec3(0.93, 0.94, 0.99), vec3(1.08, 1.04, 0.96), broad) * (0.95 + (paving == 5.0 ? 0.05 : 0.12) * layers) * (1.0 - 0.1 * chip);
		if (paving == 5.0)
			base *= 0.9 + 0.2 * hash21(vec2(UV.y, 3.7));
		else
			base += vec3(0.035, 0.03, 0.02) * smoothstep(0.62, 0.86, layers) * up;
		if (paving == 9.0) {
			if (UV.x < 0.0) {
				base *= 0.86 + 0.34 * grit;
			} else {
				// Moss creeps in from the joints.
				float creep = smoothstep(0.55, 0.8, UV.x * 0.62 + 0.42 * wash + 0.22 * (grit - 0.5));
				base = mix(base, vec3(0.30, 0.36, 0.12) * (0.62 + 0.62 * grit), 0.8 * creep);
			}
		} else if (paving == 5.0) {
			float lichen = smoothstep(0.7, 0.8, value_noise(p * 3.1 + 5.0) * 0.72 + grit * 0.28) * smoothstep(0.1, 0.8, UV.x);
			base = mix(base, vec3(0.46, 0.45, 0.24), 0.45 * lichen);
		}
	} else if (paving == 6.0) {
		// Fired clay: a cloudy bloom, darker flashes and little pits.
		float cloud = value_noise(p * 5.3 + UV.y * 9.0);
		base *= mix(vec3(0.9, 0.86, 0.86), vec3(1.09, 1.07, 1.03), cloud);
		base *= 1.0 - 0.17 * smoothstep(0.74, 0.84, grit);
	} else if (paving == 7.0) {
		// Grain along the plank, split here and there, with silver on the worn faces.
		float fibre = value_noise(vec2(UV.x * 2.1, UV.y * 17.0));
		float fine = value_noise(vec2(UV.x * 5.0, UV.y * 41.0));
		float split = smoothstep(0.76, 0.84, value_noise(vec2(UV.x * 1.3, UV.y * 23.0) + 4.0));
		float close = 1.0 - smoothstep(0.02, 0.09, fwidth(UV.y));
		base *= mix(1.0, (0.91 + 0.15 * fibre + 0.04 * fine) * (1.0 - 0.2 * split), close);
		base += vec3(0.03, 0.033, 0.034) * smoothstep(0.5, 0.85, mix(0.55, fibre, close)) * up;
	} else if (paving == 8.0) {
		// Mother of pearl, very faintly.
		base *= mix(vec3(1.06, 0.99, 0.96), vec3(0.96, 1.0, 1.03), pigment_noise(p * 17.0 + UV.y * 5.0));
		base *= 1.16;
	}
	float foot = smoothstep(0.0, 0.024, depth);
	base *= 0.68 + 0.32 * foot;
	base *= 1.0 - wet_ground * (0.35 - 0.18 * foot);
	base += vec3(0.036, 0.041, 0.048) * wet_ground * smoothstep(0.68, 0.96, stroke) * foot;
	base = mix(base, FROST, frost_cover * 0.37 * grit);
	ALBEDO = mix(base, SNOW, snow_on(max(up, 0.0), 0.24 * stroke + 0.63 * value_noise(p * 1.35)));
	ALBEDO = garden_albedo(ALBEDO);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sunlight = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? garden_sun(LIGHT, INV_VIEW_MATRIX, TIME) : 1.0);
	float lit = smoothstep(-0.53, 0.89, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * (0.085 * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION) + 0.84 * lit * sunlight);
}

