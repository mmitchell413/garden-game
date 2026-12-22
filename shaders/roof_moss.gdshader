shader_type spatial;
render_mode cull_disabled;
#include "noise.gdshaderinc"
#include "season.gdshaderinc"

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	// The two slopes share a brush scale. Fade the fine flecks at garden distance.
	vec2 p = vec2(local.x, local.y * 0.68 - abs(local.z) * 0.74);
	float detail = 1.0 - smoothstep(0.006, 0.032, length(fwidth(p)));
	float tuft = value_noise(p * vec2(10.0, 13.0));
	float fleck = mix(0.5, value_noise(p * vec2(43.0, 32.0)), detail);
	float grain = mix(0.5, value_noise(p * 91.0), detail);
	// UV.x stores the blended coverage of every tuft on this slope.
	// Only the outside of the carpet gets a fringe and contact shading.
	float edge = (UV.x - 0.5) / 0.55 + 0.175 * (tuft - 0.5) +
		0.064 * (fleck - 0.5) + 0.014 * (grain - 0.5);
	if (edge < 0.0) {
		discard;
	}

	float wash = value_noise(p * vec2(3.3, 5.0));
	float tips = smoothstep(0.58, 0.85, tuft * 0.37 + fleck * 0.4 + grain * 0.23);
	vec3 moss = COLOR.rgb * (0.47 + 0.36 * wash + 0.27 * tuft + 0.18 * fleck);
	moss = mix(moss, vec3(0.70, 0.58, 0.14), tips * 0.58);
	moss *= 0.76 + 0.24 * smoothstep(0.0, 0.115, edge);
	if (!FRONT_FACING) {
		moss *= 0.44;
	}
	ALBEDO = mix(moss * (1.0 - wet_ground * 0.12), SNOW,
		snow_on(dot(NORMAL, VIEW_MATRIX[1].xyz), tuft));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float diffuse = smoothstep(-0.55, 0.76, dot(NORMAL, LIGHT));
	vec3 bounce = vec3(0.097, 0.10, 0.122) * (1.0 - diffuse);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * (bounce * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION)
		+ diffuse * ATTENUATION);
}
