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
	// The two slopes share a brush scale. Fade the fine flecks at garden distance.
	vec2 p = vec2(local.x, local.y * 0.68 - abs(local.z) * 0.74);
	float detail = 1.0 - smoothstep(0.009, 0.046, length(fwidth(p)));
	float tuft = value_noise(p * vec2(10.0, 13.0));
	float fleck = mix(0.5, pigment_noise(p * vec2(43.0, 32.0)), detail);
	float grain = mix(0.5, pigment_noise(p * 91.0), detail);
	// UV.x stores the blended coverage of every tuft on this slope.
	// Only the outside of the carpet gets a fringe and contact shading.
	float breaks = value_noise(p * vec2(5.5, 8.0) + vec2(tuft, fleck) * 0.65);
	float edge = (UV.x - 0.5) / 0.55 + 0.34 * (tuft - 0.5) +
		0.33 * (min(breaks, 0.56) - 0.56) +
		0.135 * (fleck - 0.5) + 0.014 * (grain - 0.5);
	if (edge < 0.0) {
		discard;
	}

	float wash = value_noise(p * vec2(3.3, 5.0));
	float tips = smoothstep(0.605, 0.76, breaks * 0.19 + tuft * 0.16 + fleck * 0.42 + grain * 0.23);
	vec3 moss = COLOR.rgb * (0.49 + 0.19 * wash + 0.18 * tuft + 0.14 * fleck + 0.23 * breaks);
	float tuft_lip = smoothstep(0.54, 0.69, breaks * 0.56 + fleck * 0.24 + tuft * 0.2);
	moss *= 0.9 + 0.19 * tuft_lip;
	moss = mix(moss, vec3(0.81, 0.72, 0.29), tips * (0.21 + detail * 0.32) + 0.074 * tuft_lip);
	moss *= 0.81 + 0.19 * smoothstep(0.0, 0.28, edge);
	if (!FRONT_FACING) {
		moss *= 0.73;
	}
	ALBEDO = mix(moss * (1.0 - wet_ground * 0.12), SNOW,
		snow_on(dot(NORMAL, VIEW_MATRIX[1].xyz), tuft));
	ALBEDO = garden_albedo(ALBEDO);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sunlight = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? garden_sun(LIGHT, INV_VIEW_MATRIX, TIME) : 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * model_light(NORMAL, LIGHT, VIEW, VIEW_MATRIX[1].xyz,
		sunlight, LIGHT_IS_DIRECTIONAL, 0.16);
}
