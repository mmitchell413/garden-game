shader_type spatial;
#include "noise.gdshaderinc"
#include "season.gdshaderinc"

varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz + world.y * vec2(0.34, -0.17);
	float wash = value_noise(p * 0.12);
	float brush = value_noise(p * 0.43 + wash);
	float ridge = UV.x + 0.21 * (wash - 0.5);
	float line = UV.y + 0.37 * ridge + 0.075 * (brush - 0.5) + 0.12 * snow_cover;
	vec3 rock = mix(vec3(0.128, 0.202, 0.212), vec3(0.31, 0.32, 0.44), smoothstep(0.18, 0.65, UV.y));
	// Dark wooded spurs run down to the blue haze of the valley.
	float foot = 1.0 - smoothstep(0.17, 0.53, line + 0.15 * (brush - 0.5));
	rock = mix(rock, vec3(0.085, 0.186, 0.171), foot);
	rock *= 0.82 + 0.37 * smoothstep(-0.17, 0.22, ridge) + 0.095 * brush;
	vec3 snow = mix(vec3(0.43, 0.52, 0.72), vec3(0.94, 0.87, 0.79), smoothstep(-0.18, 0.23, ridge));
	ALBEDO = mix(rock, snow, smoothstep(0.64, 0.76, line)) * (0.87 + wash * 0.21);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * (0.15 + 0.68 * smoothstep(-0.52, 0.92, dot(NORMAL, LIGHT)));
}

