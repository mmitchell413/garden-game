shader_type spatial;
render_mode cull_disabled, depth_draw_never, unshaded;
uniform int kind : hint_enum("Rain", "Snow", "Hail");
#include "roofs.gdshaderinc"

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 axis = MODEL_MATRIX[1].xyz;
	vec3 center = MODEL_MATRIX[3].xyz;
	if (kind == 0) {
		// Keep the streak aligned with its flight even when seen sideways.
		vec3 side = cross(axis, INV_VIEW_MATRIX[2].xyz);
		MODELVIEW_MATRIX[0].xyz = (VIEW_MATRIX * vec4(side, 0.0)).xyz;
	} else {
		MODELVIEW_MATRIX[0].xyz = vec3(size, 0.0, 0.0);
		MODELVIEW_MATRIX[1].xyz = vec3(0.0, size, 0.0);
		if (kind == 1) {
			float drift = TIME * 1.65 + dot(center, vec3(1.4, 0.28, 0.9));
			VERTEX.xy += vec2(sin(drift), 0.32 * cos(drift * 1.3)) * 0.21;
		}
	}
	if (is_under_roof(center)) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float fade = smoothstep(0.24, 1.15, length(VERTEX)) * (1.0 - smoothstep(9.0, 16.0, length(VERTEX)));
	if (kind == 0) {
		float width = 0.81 - 0.36 * p.y;
		ALPHA = fade * 0.64 * (1.0 - smoothstep(0.01, 1.0, length(vec2(p.x / width, p.y))));
		ALBEDO = vec3(0.79, 0.88, 0.94);
	} else {
		float r = length(p);
		// A soft six-lobed silhouette appears on nearby flakes only.
		if (kind == 1) {
			float detail = 1.0 - smoothstep(0.08, 0.29, fwidth(r));
			r *= 1.0 + 0.115 * detail * cos(6.0 * atan(p.y, p.x + 0.00001));
		}
		float glow = 1.0 - smoothstep(0.0, 0.64, length(p + vec2(0.19, 0.24)));
		ALBEDO = mix(vec3(0.70, 0.79, 0.94), vec3(1.0, 0.99, 0.90), glow + 0.22);
		ALPHA = fade * (1.0 - smoothstep(kind == 1 ? 0.43 : 0.62, 0.98, r));
	}
}
