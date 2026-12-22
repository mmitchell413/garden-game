shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A chalk outline around the slots a tool would work on.

uniform vec3 color : source_color = vec3(0.97, 0.92, 0.83);
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform vec2 size = vec2(1.0);
uniform float line = 0.045;

void fragment() {
	vec2 from_edge = (0.5 - abs(UV - 0.5)) * size;
	float edge = min(from_edge.x, from_edge.y);
	float outline = smoothstep(0.02, 0.035, edge) * (1.0 - smoothstep(line + 0.02, line + 0.04, edge));
	ALBEDO = color;
	ALPHA = (outline * 0.8 + 0.07) * strength;
}
