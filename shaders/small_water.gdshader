shader_type spatial;
// Water in a puddle, a tub, a barrel or a gutter: too small for the shader of the ponds.
#include "noise.gdshaderinc"
#include "season.gdshaderinc"

uniform vec3 shallow : source_color = vec3(0.38, 0.62, 0.6);
uniform vec3 deep : source_color = vec3(0.12, 0.31, 0.33);
/// How fast it runs along X, in units a second.
uniform float flow = 0.0;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

#include "model_light.gdshaderinc"

void fragment() {
	garden_position = (MODEL_MATRIX * vec4(local, 1.0)).xyz;
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 at = garden_position.xz + vec2(0.0, local.y * 0.6);
	vec2 along = (MODEL_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xz;
	at -= along * TIME * flow;
	vec2 drift = vec2(0.05, 0.034) * TIME;
	float wash = value_noise(at * 3.1 + drift);
	float ripple = value_noise(at * vec2(9.0, 13.0) - drift * 2.0 + wash * 1.6);
	float fine = pigment_noise(at * vec2(24.0, 38.0) + drift * 3.0 + ripple);
	vec3 color = mix(garden_pigment(deep), garden_pigment(shallow), smoothstep(0.2, 0.8, wash) * 0.8 + 0.34 * (ripple - 0.5));
	// Thin curls of sky, like the strokes on the ponds. Where they break up is what makes them move.
	float glance = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float curl = value_noise(at * 11.0 + drift * 1.4 + 0.6 * vec2(ripple, wash));
	float stroke = 1.0 - smoothstep(0.012, 0.06, abs(curl - 0.52));
	stroke *= smoothstep(0.54, 0.68, value_noise(at * 8.5 - drift * 2.0 + 5.0)) * (0.7 + 0.3 * fine);
	color = mix(color, vec3(0.82, 0.93, 0.89), stroke * 0.42 + glance * 0.15);
	if (n.y > 0.8 && snow_cover > 0.45) {
		color = mix(color, vec3(0.83, 0.92, 0.96), smoothstep(0.45, 0.7, snow_cover) * (0.7 + 0.2 * wash));
	}
	ALBEDO = garden_albedo(color);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sunlight = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? garden_sun(LIGHT, INV_VIEW_MATRIX, TIME) : 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * model_light(NORMAL, LIGHT, VIEW, VIEW_MATRIX[1].xyz,
		sunlight, LIGHT_IS_DIRECTIONAL, 0.16);
}
