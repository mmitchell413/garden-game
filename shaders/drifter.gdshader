shader_type spatial;
render_mode unshaded, depth_draw_never;

uniform vec3 tint : source_color;
uniform float glow = 0.0;
varying float visibility;

void vertex() {
	// Face the camera while retaining each particle's pulsing scale.
	vec3 center = MODELVIEW_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	visibility = smoothstep(1.4, 4.0, -center.z);
	POSITION = PROJECTION_MATRIX * vec4(center + VERTEX * size, 1.0);
}

void fragment() {
	vec2 p = 2.0 * UV - 1.0;
	float radius = length(p);
	float close = 1.0 - smoothstep(0.15, 0.65, fwidth(radius));
	float core = 1.0 - smoothstep(0.09, 0.53 - 0.16 * close * min(glow, 1.0), radius);
	float halo = 1.0 - smoothstep(0.0, 1.0, radius);
	ALBEDO = tint * (1.0 + glow * core);
	ALPHA = visibility * (0.52 * core + 0.22 * halo);
}
