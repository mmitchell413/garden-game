shader_type spatial;
#include "noise.gdshaderinc"
#include "season.gdshaderinc"
#include "model_light.gdshaderinc"
#include "toon_light.gdshaderinc"

uniform sampler2D illustration : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	garden_position = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 p = vec2(local.x * sign(local.z), 0.325 - local.y);
	vec2 uv = p / 0.192 + 0.5;
	vec4 ink = texture(illustration, uv);
	float grain = pigment_noise(local.xy * vec2(145.0, 21.0) + 0.24 * sin(local.y * 41.0)) - 0.5;
	float wash = value_noise(p * 27.0) - 0.5;
	vec3 base = COLOR.rgb * (1.0 + wash * 0.11 + grain * 0.115);
	if (abs(local.z) > 0.033 && max(abs(p.x), abs(p.y)) < 0.096) {
		base = mix(base, garden_pigment(ink.rgb) * (1.0 + 0.06 * wash), ink.a);
	}
	float up = dot(NORMAL, VIEW_MATRIX[1].xyz);
	ALBEDO = mix(base * (1.0 - 0.085 * wet_ground), SNOW, snow_on(up, 0.5 + wash));
	ALBEDO = garden_albedo(ALBEDO);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
