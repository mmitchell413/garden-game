shader_type spatial;
render_mode cull_disabled;
#include "noise.gdshaderinc"
#include "season.gdshaderinc"
#include "model_light.gdshaderinc"
#include "toon_light.gdshaderinc"

global uniform float autumn;
global uniform float bloom;

void vertex() {
	// Let small folds sink into the turf before their silhouettes start to shimmer.
	VERTEX.y -= 0.06 * smoothstep(9.0, 18.0, distance(VERTEX, CAMERA_POSITION_WORLD));
}

void fragment() {
	garden_position = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (UV.x > 1.5 && bloom < 0.1) {
		discard;
	}
	float patch = value_noise(garden_position.xz * 2.7);
	vec3 leaf = mix(vec3(0.35, 0.32, 0.11), vec3(0.72, 0.26, 0.048), autumn);
	vec3 base = UV.x > 0.5 ? vec3(0.21, 0.11, 0.048) : leaf;
	if (UV.x > 1.5) {
		base = mix(leaf, vec3(0.97, 0.69, 0.53), smoothstep(0.1, 0.6, bloom));
	}
	base *= 0.78 + patch * 0.36 + UV.y * 0.12 - wet_ground * 0.22;
	base += vec3(0.062, 0.046, 0.015) * (1.0 - smoothstep(0.0, 0.16, abs(UV.y)));
	ALBEDO = garden_albedo(mix(base, SNOW, snow_on(1.0, patch * 0.55)));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
