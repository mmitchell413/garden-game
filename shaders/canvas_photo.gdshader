shader_type spatial;
// A photograph as somebody would paint it: broad strokes on canvas, with the weave showing.
#include "noise.gdshaderinc"
#include "season.gdshaderinc"

uniform sampler2D photo : source_color, filter_linear_mipmap;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

#include "model_light.gdshaderinc"

void fragment() {
	garden_position = (MODEL_MATRIX * vec4(local, 1.0)).xyz;
	// Cut to the shape of the canvas, which is a little wider than a third over.
	vec2 size = vec2(textureSize(photo, 0));
	float wide = (size.x / size.y) / (0.6 / 0.445);
	vec2 uv = (UV - 0.5) * vec2(1.0 / max(wide, 1.0), min(wide, 1.0)) + 0.5;
	// Each dab takes one color from the picture.
	vec2 bent = uv + 0.012 * (vec2(value_noise(uv * 21.0), value_noise(uv * 19.0 + 7.0)) - 0.5);
	vec2 dabs = vec2(92.0, 74.0);
	vec2 dab = (floor(bent * dabs) + 0.5) / dabs;
	vec3 paint = mix(texture(photo, dab).rgb, texture(photo, bent).rgb, 0.65);
	float stroke = value_noise(bent * vec2(64.0, 190.0) + 3.0 * value_noise(bent * 8.0));
	float weave = 0.5 + 0.25 * sin(UV.x * 880.0) + 0.25 * sin(UV.y * 650.0);
	// The photograph already has the sun in it.
	paint *= 0.62 * (0.93 + 0.13 * stroke);
	paint = mix(paint, paint * (0.94 + 0.09 * weave), 1.0 - smoothstep(0.2, 0.6, fwidth(UV.x) * 280.0));
	// Bare canvas along the edge, where the brush ran dry.
	float edge = min(min(UV.x, 1.0 - UV.x) * 1.35, min(UV.y, 1.0 - UV.y));
	float bare = 1.0 - smoothstep(0.012, 0.03, edge + 0.022 * (stroke - 0.5));
	ALBEDO = garden_albedo(mix(paint, vec3(0.86, 0.79, 0.66), bare));
	EMISSION = garden_albedo(paint) * 0.12 * (1.0 - bare);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sunlight = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? garden_sun(LIGHT, INV_VIEW_MATRIX, TIME) : 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * model_light(NORMAL, LIGHT, VIEW, VIEW_MATRIX[1].xyz,
		sunlight, LIGHT_IS_DIRECTIONAL, 0.16);
}
