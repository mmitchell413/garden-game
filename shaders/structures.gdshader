shader_type spatial;
#include "noise.gdshaderinc"
#include "season.gdshaderinc"

instance uniform float thins_out = 0.0;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec3 world = (MODEL_MATRIX * vec4(local, 1.0)).xyz;
	if (thins_out > 0.5 && is_thinned(world, FRAGCOORD.xy)) {
		discard;
	}
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 paper = vec2(local.x + local.z * 0.61, local.y - local.z * 0.37);
	float wash = value_noise(paper * 4.2);
	float stroke = value_noise(paper * vec2(34.0, 11.0) + wash);
	float grain = value_noise(paper * 97.0);
	float fade = 1.0 - smoothstep(0.007, 0.04, length(fwidth(paper)));
	vec3 base = COLOR.rgb * (0.87 + 0.14 * wash + 0.09 * stroke + fade * 0.065 * (grain - 0.5));
	base *= 0.82 + 0.18 * smoothstep(-0.04, 0.34, local.y);
	base += vec3(0.048, 0.038, 0.017) * smoothstep(0.49, 0.98, n.y);
	ALBEDO = mix(base * (1.0 - wet_ground * 0.12), SNOW, snow_on(n.y, wash));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float diffuse = 0.65 * smoothstep(-0.54, 0.53, facing) + 0.27 * smoothstep(0.08, 1.0, facing);
	vec3 bounce = vec3(0.097, 0.1, 0.122) * (1.0 - diffuse);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * (bounce * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION) + diffuse * ATTENUATION);
}
