shader_type spatial;
render_mode cull_disabled;
#include "meadow.gdshaderinc"

// UV.x measures distance from the crown to the rim. UV.y identifies
// the limestone, packed soil and pebbles, or grass at the edge.
instance uniform float thins_out = 0.0;
instance uniform float in_lawn = 0.0;
varying vec3 world;

#include "droplets.gdshaderinc"

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 p = world.xz + vec2(0.46, -0.86) * world.y;
	float wash = value_noise(p * 4.2);
	float stroke = value_noise(p * vec2(12.0, 29.0) + 1.6 * wash);
	float grain = value_noise(p * 87.0);
	vec3 pigment = COLOR.rgb * (0.8 + 0.22 * wash + 0.15 * stroke + 0.05 * grain);
	if (UV.y < 0.5) {
		// Warm worn faces and lavender shadows below the rolled lip.
		float edge = smoothstep(0.66, 1.0, UV.x);
		float face = smoothstep(0.13, 0.93, n.y);
		pigment *= mix(vec3(0.88, 0.86, 0.92), vec3(0.93, 0.94, 0.92), face);
		float vein = value_noise(vec2(p.x - p.y * 0.46, p.y) * vec2(5.0, 13.0) + wash);
		float chalk = smoothstep(0.64, 0.88, vein + (stroke - 0.5) * 0.23);
		pigment += vec3(0.051, 0.044, 0.033) * (chalk + 0.37 * grain);
		// Speckles of calcite and split strata are strongest on exposed sides.
		vec2 side = vec2(world.x + world.z * 0.69, world.y * 3.1);
		float strata = value_noise(side * vec2(7.0, 15.0) + wash);
		float grit = value_noise(p * 53.0 + stroke);
		float crystals = smoothstep(0.72, 0.88, mix(grit, grain, 0.43));
		pigment *= 0.89 + 0.16 * mix(strata, grit, face) + 0.13 * crystals;
		pigment *= 1.0 - 0.18 * edge * smoothstep(0.68, 0.76, vein + grain * 0.09);
		float lichen = smoothstep(0.59, 0.77, wash * 0.62 + stroke * 0.26 + grain * 0.12);
		pigment = mix(pigment, vec3(0.26, 0.31, 0.116) * (0.73 + 0.53 * grain), lichen * edge * 0.81);
		pigment *= 1.0 - 0.25 * edge * (1.0 - face);
	} else if (UV.y < 1.5) {
		vec3 ground = mix(vec3(0.49, 0.3, 0.15), meadow_color(world.xz, 1.0) * 0.88, in_lawn);
		float fringe = smoothstep(0.13, 0.88, UV.x + 0.24 * (grain - 0.5));
		pigment = mix(pigment, ground, fringe);
		NORMAL = VIEW_MATRIX[1].xyz;
		n.y = 1.0;
	} else {
		NORMAL = VIEW_MATRIX[1].xyz;
		n.y = 1.0;
		pigment = mix(pigment, meadow_color(world.xz, 1.0) * (0.4 + UV.x * 0.75), 0.59);
	}
	pigment *= 1.0 - wet_ground * 0.16;
	pigment = mix(pigment, FROST, frost_cover * 0.29 * grain);
	float sheen = smoothstep(0.49, 0.86, wash + 0.24 * stroke) * wet_ground;
	pigment += vec3(0.09, 0.12, 0.16) * sheen * max(n.y, 0.0);
	pigment += vec3(0.58, 0.64, 0.7) * splash(world.xz, TIME, length(VERTEX)) * max(n.y, 0.0);
	ALBEDO = mix(pigment, SNOW, snow_on(n.y, wash * 0.7 + stroke * 0.3));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float lit = 0.62 * smoothstep(-0.57, 0.6, facing) + 0.26 * smoothstep(0.12, 1.0, facing);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * (0.08 + lit * ATTENUATION);
}

