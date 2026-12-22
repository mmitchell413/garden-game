shader_type canvas_item;
// Eyes closing: a soft-edged shutter that covers the screen from top and bottom.

uniform float closed : hint_range(0.0, 1.0) = 0.0;
uniform vec3 tint : source_color = vec3(0.07, 0.06, 0.12);

void fragment() {
	float from_middle = abs(UV.y - 0.5) * 2.0 + 0.12 * (1.0 - pow(abs(UV.x - 0.5) * 2.0, 2.0));
	float opening = (1.0 - closed) * 1.5;
	COLOR = vec4(tint, smoothstep(opening - 0.35, opening, from_middle + 0.0001) * step(0.001, closed));
}
