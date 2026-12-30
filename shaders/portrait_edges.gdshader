shader_type canvas_item;
// A close portrait fades into the paper at the sides, instead of ending in a hard line.

uniform float fade = 0.0;

void fragment() {
	vec2 near = min(UV, 1.0 - UV) / vec2(max(fade, 0.0001), max(fade * 0.62, 0.0001));
	COLOR.a *= smoothstep(0.0, 1.0, near.x) * smoothstep(0.0, 1.0, near.y);
}
