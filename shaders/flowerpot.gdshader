shader_type spatial;
render_mode cull_disabled;
#include "noise.gdshaderinc"
#include "season.gdshaderinc"
#include "model_light.gdshaderinc"

varying vec3 local;
varying float translucent;

void vertex() {
	local = VERTEX;
	translucent = step(54.0, UV.x);
}

void fragment() {
	garden_position = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 base = COLOR.rgb;
	float wash = volume_noise(local * 9.0) - 0.5;
	// UV bands separate clay, folded leaves and petals within one draw.
	if (abs(UV.x - 52.0) < 0.5) {
		float mineral = volume_noise(local * 23.0 + wash) - 0.5;
		base *= 0.91 + 0.15 * wash;
		float radius = length(local.xz);
		float y = local.y + 0.004 * mineral;
		float pores = volume_noise(local * 91.0);
		float detail = 1.0 - smoothstep(0.003, 0.014, length(fwidth(local)));
		pores = mix(0.5, pores, detail);
		float fleck = smoothstep(0.765, 0.855, pores);
		float turn = sin(y * 158.0 + 1.5 * wash);
		// Broken throwing lines follow the potter's wheel below the lip.
		float groove = smoothstep(0.81, 0.98, turn) * smoothstep(-0.11, 0.25, mineral);
		base *= 1.0 + detail * (0.021 * turn - 0.085 * groove) + 0.072 * mineral - 0.139 * fleck;
		base += vec3(0.095, 0.062, 0.036) * smoothstep(0.475, 0.5, y);
		base *= 1.0 - 0.18 * smoothstep(0.33, 0.38, y) * (1.0 - smoothstep(0.38, 0.41, y));
		if (local.y > 0.44 && radius < 0.262) {
			base = vec3(0.245, 0.143, 0.083) * (0.72 + 0.54 * pores + 0.38 * mineral);
		}
	} else if (UV.x > 55.5) {
		// Fold seven sectors onto one curved spoon silhouette.
		vec2 petal = UV - vec2(57.0, 0.0);
		float r = length(petal);
		float angle = atan(petal.y, petal.x + 0.00001);
		float theta = (fract(angle * 7.0 / TAU + 0.5) - 0.5) * TAU / 7.0;
		vec2 q = vec2(r * cos(theta) - 0.62, r * sin(theta)) / vec2(0.41, 0.212);
		if (r > 0.29 && dot(q, q) > 1.0) {
			discard;
		}
		float light = smoothstep(0.24, 0.88, r);
		base *= 1.0 - 0.1 * q.y * q.y;
		base *= mix(vec3(0.99, 0.79, 0.52), vec3(1.0), light);
	} else if (UV.x >= 54.0) {
		float t = UV.x - 54.0;
		float width = sin(PI * t) * (0.91 + 0.075 * sin(11.0 * t + UV.y));
		if (abs(UV.y) > width) {
			discard;
		}
		float midrib = 1.0 - smoothstep(0.005, mix(0.083, 0.017, t), abs(UV.y));
		base += vec3(0.119, 0.104, 0.042) * midrib * (55.0 - UV.x);
		base *= 1.0 + 0.13 * wash;
	}
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float up = dot(NORMAL, VIEW_MATRIX[1].xyz);
	ALBEDO = garden_albedo(mix(base * (1.0 - 0.12 * wet_ground), SNOW, snow_on(up, wash + 0.5)));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sun = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? garden_sun(LIGHT, INV_VIEW_MATRIX, TIME) : 1.0);
	vec3 lit = model_light(NORMAL, LIGHT, VIEW, VIEW_MATRIX[1].xyz, sun, LIGHT_IS_DIRECTIONAL, 0.36);
	if (LIGHT_IS_DIRECTIONAL && translucent > 0.5) {
		lit += vec3(0.29, 0.24, 0.12) * max(0.0, -dot(NORMAL, LIGHT)) * sun;
	}
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit;
}
