shader_type spatial;
render_mode cull_disabled, unshaded;
#include "palette.gdshaderinc"

void vertex() {
	float phase = TIME * 3.2 + dot(MODEL_MATRIX[3].xyz, vec3(0.91, 0.48, 1.31));
	float tilt = sin(phase) * 1.26;
	VERTEX.yz = mat2(vec2(cos(tilt), sin(tilt)), vec2(-sin(tilt), cos(tilt))) * VERTEX.yz;
	VERTEX.x += 0.18 * sin(phase * 0.56);
}

void fragment() {
	float vein = 1.0 - smoothstep(0.0, 0.09, abs(UV.x));
	float ribs = abs(fract(4.7 * UV.y - 0.54 * abs(UV.x)) - 0.5);
	float gold = 0.22 * vein + 0.105 * (1.0 - smoothstep(0.0, 0.12, ribs));
	ALBEDO = COLOR.rgb * (0.71 + 0.26 * UV.y + 0.11 * UV.x) + vec3(1.0, 0.72, 0.25) * gold;
	ALBEDO = garden_albedo(ALBEDO);
}
