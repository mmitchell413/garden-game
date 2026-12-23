shader_type spatial;
render_mode cull_disabled;
#include "noise.gdshaderinc"
#include "season.gdshaderinc"

varying vec3 local;

void vertex() {
	local = VERTEX;
}

#include "model_light.gdshaderinc"

void fragment() {
	garden_position = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Garlands packs each curved stroke into one of three unit UV squares.
	vec2 p = 2.0 * (vec2(mod(UV.x, 2.0), UV.y) - 0.5);
	vec2 paper = local.xy + local.z * vec2(0.56, -0.31);
	float detail = 1.0 - smoothstep(0.003, 0.022, length(fwidth(paper)));
	float wash = value_noise(paper * 18.0) - 0.5;
	float fleck = detail * (pigment_noise(paper * 103.0) - 0.5);
	float brush = value_noise(p * vec2(2.4, 6.3) + paper * 7.0) - 0.5;
	float rim = 0.86 + 0.036 * wash + 0.026 * brush + 0.012 * fleck;
	vec3 base = COLOR.rgb;
	vec3 light_ink = vec3(1.0, 0.82, 0.48);
	if (UV.x < 1.5) {
		// A curved midrib, tapering tip and pale broken strokes along the veins.
		p.y += 0.082 * (p.x * p.x - 0.32);
		p.y *= 1.0 + 0.21 * p.x + 0.26 * p.x * p.x;
		float rib = 1.0 - smoothstep(0.0, mix(0.09, 0.018, smoothstep(-0.7, 0.8, p.x)), abs(p.y + 0.028 * wash));
		float veins = pow(0.5 + 0.5 * cos(14.0 * (p.x - 0.69 * abs(p.y)) + wash), 9.0);
		light_ink = vec3(0.85, 0.92, 0.32);
		base = mix(base, light_ink, detail * (0.2 * rib + 0.104 * veins) *
			(1.0 - smoothstep(0.32, 0.84, length(p))));
		base *= 0.97 + 0.12 * p.x + 0.11 * brush;
	} else if (UV.x < 3.5) {
		// Wider at the lip, with a small scallop and a warmer throat.
		p.y *= 1.05 - 0.32 * p.x;
		rim -= 0.059 * smoothstep(0.57, 0.83, p.x) * (1.0 - smoothstep(0.0, 0.24, abs(p.y)));
		base *= vec3(1.0, 0.73, 0.67) + vec3(0.0, 0.29, 0.34) * smoothstep(-0.62, 0.61, p.x);
		base = mix(base, vec3(1.0, 0.93, 0.81), smoothstep(-0.17, 0.94, p.x + 0.19 * brush) * 0.28);
	} else {
		base += vec3(0.27, 0.16, 0.035) * smoothstep(0.1, 0.43, fleck + wash * 0.32);
	}
	float edge = rim - length(p);
	if (edge < 0.0) {
		discard;
	}
	base = mix(base, light_ink, 0.17 * (1.0 - smoothstep(0.0, 0.15, edge)));
	base *= 1.0 + 0.12 * wash + 0.075 * fleck;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = mix(base * (1.0 - wet_ground * 0.12), SNOW,
		snow_on(dot(NORMAL, VIEW_MATRIX[1].xyz), wash + 0.5));
	ALBEDO = garden_albedo(ALBEDO);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sunlight = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? garden_sun(LIGHT, INV_VIEW_MATRIX, TIME) : 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * model_light(NORMAL, LIGHT, VIEW, VIEW_MATRIX[1].xyz,
		sunlight, LIGHT_IS_DIRECTIONAL, 0.31);
}
