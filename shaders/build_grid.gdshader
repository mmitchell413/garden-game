shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Chalk lines between the squares of the lawn, shown while building.

uniform vec3 color : source_color = vec3(0.97, 0.92, 0.83);
uniform vec2 squares = vec2(18.0, 12.0);

void fragment() {
	vec2 at = UV * squares;
	vec2 blur = fwidth(at);
	vec2 from_line = 0.5 - abs(fract(at) - 0.5);
	vec2 lines = 1.0 - smoothstep(vec2(0.012), vec2(0.022) + blur * 1.2, from_line);
	ALBEDO = color;
	ALPHA = max(lines.x, lines.y) * 0.42;
}
