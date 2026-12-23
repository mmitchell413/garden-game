shader_type spatial;
render_mode cull_disabled;
#include "noise.gdshaderinc"
#include "season.gdshaderinc"
#include "model_light.gdshaderinc"
#include "toon_light.gdshaderinc"

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	garden_position = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float mat = volume_noise(local * 2.8);
	float clump = volume_noise(local * vec3(12.0, 8.0, 12.0) + mat);
	float tips = volume_noise(local * vec3(47.0, 23.0, 41.0) + clump * 1.7);
	tips = mix(tips, 0.5, smoothstep(0.006, 0.026, length(fwidth(local))));
	float sun = smoothstep(0.37, 0.73, mat * 0.6 + clump * 0.31 + tips * 0.15);
	vec3 grass = COLOR.rgb * mix(vec3(0.68, 0.75, 0.87), vec3(0.99, 0.95, 0.94), sun);
	grass += vec3(0.17, 0.139, 0.058) * smoothstep(0.72, 0.86, tips) * clump;
	float soil = 1.0 - smoothstep(-0.05, 0.31, local.y + 0.23 * clump);
	grass = mix(grass, vec3(0.42, 0.31, 0.19), soil);
	vec3 color = mix(grass, COLOR.rgb, UV.x);
	float up = dot(NORMAL, VIEW_MATRIX[1].xyz);
	ALBEDO = garden_albedo(mix(color * (1.0 - wet_ground * 0.15), SNOW, snow_on(up, mat)));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
