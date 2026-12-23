shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "wind.gdshaderinc"

varying float age;
varying float offset;

void vertex() {
	float width = length(MODEL_MATRIX[0].xyz);
	age = 1.0 - COLOR.a;
	offset = MODEL_MATRIX[3].y;
	vec3 breeze = vec3(0.8, 0.0, 0.55) * (0.52 + wind_at(MODEL_MATRIX[3].xz, TIME) * 0.29);
	MODELVIEW_MATRIX[3].xyz += (VIEW_MATRIX * vec4(breeze * age * age * 1.42, 0.0)).xyz;
	MODELVIEW_MATRIX[0].xyz = vec3(width, 0.0, 0.0);
	MODELVIEW_MATRIX[1].xyz = vec3(0.0, width, 0.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float wash = value_noise(p * 2.75 + offset * 0.66);
	p.x += 0.16 * sin(4.0 * p.y + offset * 2.2);
	float curl = value_noise(p * 5.4 + vec2(offset, age * 0.65)) - 0.5;
	float edge = length(p) + (wash - 0.5) * 0.32 + 0.12 * curl * (1.0 - age);
	float wisp = 1.0 - smoothstep(0.31, 0.96, edge);
	ALBEDO = mix(vec3(0.76, 0.73, 0.78), vec3(1.0, 0.95, 0.83), wash);
	ALPHA = wisp * 0.34 * (1.0 - smoothstep(0.18, 1.0, age)) * smoothstep(0.0, 0.052, age);
}
