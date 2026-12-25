shader_type spatial;
// The gallery floor: the lawn's own color for the season, with a line for every unit.

#include "res://shaders/noise.gdshaderinc"
#include "res://shaders/season.gdshaderinc"

global uniform vec3 lawn_color;
uniform float lines = 1.0;
uniform bool plain = false;
varying vec3 at;

#include "res://shaders/model_light.gdshaderinc"
#include "res://shaders/toon_light.gdshaderinc"

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float grid(vec2 p) {
	vec2 width = fwidth(p) * 1.2 + 0.006;
	vec2 near = abs(fract(p - 0.5) - 0.5);
	vec2 line = 1.0 - smoothstep(width * 0.5, width, near);
	return max(line.x, line.y) * (1.0 - smoothstep(0.1, 0.5, max(width.x, width.y)));
}

void fragment() {
	garden_position = at;
	vec3 color = plain ? vec3(0.62, 0.6, 0.63) : lawn_color * (0.95 + 0.1 * value_noise(at.xz * 0.7));
	// Quieter than real grass, so that what stands on it is what draws the eye.
	color = mix(color, vec3(dot(color, vec3(0.3, 0.6, 0.1))), plain ? 0.0 : 0.4) * 0.8;
	color *= 1.0 - wet_ground * 0.15;
	color = mix(color, SNOW, snow_on(1.0, value_noise(at.xz * 2.0)));
	color = mix(color, color * 0.8, lines * (grid(at.xz) * 0.55 + grid(at.xz / 5.0) * 0.45));
	ALBEDO = garden_albedo(color);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
