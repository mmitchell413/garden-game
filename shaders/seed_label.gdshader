shader_type spatial;
#include "toon_light.gdshaderinc"
#include "noise.gdshaderinc"
#include "season.gdshaderinc"

uniform sampler2D illustration : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 p = vec2(local.x * sign(local.z), 0.325 - local.y);
	vec2 uv = p / 0.192 + 0.5;
	vec4 ink = texture(illustration, uv);
	float grain = value_noise(local.xy * vec2(91.0, 310.0)) - 0.5;
	float wash = value_noise(p * 27.0) - 0.5;
	vec3 base = COLOR.rgb * (1.0 + wash * 0.11 + grain * 0.054);
	if (abs(local.z) > 0.033 && max(abs(p.x), abs(p.y)) < 0.096) {
		base = mix(base, ink.rgb * (1.0 + 0.06 * wash), ink.a);
	}
	float up = dot(NORMAL, VIEW_MATRIX[1].xyz);
	ALBEDO = mix(base * (1.0 - 0.085 * wet_ground), SNOW, snow_on(up, 0.5 + wash));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
