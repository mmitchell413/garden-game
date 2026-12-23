shader_type spatial;
render_mode cull_disabled, world_vertex_coords, alpha_to_coverage;
// The daisy mesh assigns separate UV ranges to petals, leaves and pollen.
#include "meadow.gdshaderinc"
#include "toon_light.gdshaderinc"

global uniform float bloom;

varying vec3 petal_color;

void vertex() {
	vec2 root = MODEL_MATRIX[3].xz;
	float height = VERTEX.y - MODEL_MATRIX[3].y;
	VERTEX.xz += vec2(0.8, 0.55) * wind_at(root, TIME) * 0.16 * height;
	// Flowers fade away one by one as the year cools, and return in spring.
	float is_out = step(fract(root.x * 7.31 + root.y * 3.17), bloom * 1.01 - 0.01);
	VERTEX = mix(MODEL_MATRIX[3].xyz - vec3(0.0, 0.1, 0.0), VERTEX, is_out);
	petal_color = INSTANCE_CUSTOM.rgb;
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 base = COLOR.rgb;
	ALPHA = 1.0;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA_ANTIALIASING_EDGE = 0.4;
	ALPHA_TEXTURE_COORDINATE = UV * 128.0;
	float detail = 1.0 - smoothstep(0.045, 0.23, length(fwidth(UV)));
	vec2 p = vec2(2.0 * (mod(UV.x + 1.0, 2.0) - 0.5), UV.y);
	float wash = value_noise(p * vec2(2.1, 3.8)) - 0.5;
	float fleck = detail * (value_noise(p * 18.0) - 0.5);
	if (UV.x > 4.5) {
		float radius = length(vec2(p.x, p.y * 2.0 - 1.0));
		base *= 1.02 - 0.21 * smoothstep(0.48, 1.0, radius);
		base += vec3(0.23, 0.19, 0.042) * smoothstep(0.12, 0.43, fleck + wash * 0.29);
	} else if (UV.x > 0.5) {
		bool leaf = UV.x > 2.5;
		float across = p.x + 0.069 * sin(5.0 * p.y);
		float along = 2.0 * p.y - 1.0;
		float breadth = leaf ? 0.84 - 0.14 * along : 0.74 + 0.19 * along;
		if (leaf) {
			along = max(-0.9, along);
		}
		float edge = 0.952 - length(vec2(across / breadth, along)) + 0.028 * wash + 0.013 * fleck;
		float feather = clamp(fwidth(edge), 0.01, 0.15);
		ALPHA = smoothstep(-feather, feather, edge);
		float rim = 1.0 - smoothstep(0.0, 0.167, edge);
		if (leaf) {
			float vein = 1.0 - smoothstep(0.0, 0.11, abs(across));
			base = mix(base, vec3(0.73, 0.81, 0.23), 0.19 * vein + 0.10 * rim);
		} else {
			float tip = smoothstep(0.13, 0.94, p.y + 0.075 * wash);
			base = mix(petal_color * vec3(0.9, 0.66, 0.49), petal_color, tip);
			base = mix(base, vec3(1.0, 0.88, 0.76), tip * 0.27 + rim * 0.13);
			float flutes = cos(across * 13.0 + wash * 1.6);
			base *= 0.925 + 0.066 * across + 0.062 * abs(across) + 0.046 * flutes * detail;
		}
	}
	base *= 1.0 + 0.1 * wash + 0.072 * fleck;
	ALBEDO = mix(base, SNOW, snow_cover * 0.5);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
