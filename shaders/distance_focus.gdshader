shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;

uniform sampler2D scene_color : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

// Reconstruct view distance using the active camera's projection.
float distance_at(vec2 uv, mat4 inv_projection) {
	float z = textureLod(scene_depth, uv, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z = z * 2.0 - 1.0;
#endif
	vec4 view = inv_projection * vec4(uv * 2.0 - 1.0, z, 1.0);
	return -view.z / view.w;
}

// Compare opposing samples so a flat slope doesn't shade itself.
float contact(vec2 uv, vec2 offset, float depth, mat4 inv_projection) {
	float a = depth - distance_at(uv + offset, inv_projection);
	float b = depth - distance_at(uv - offset, inv_projection);
	float gap = max(abs(a), abs(b));
	return smoothstep(0.006, 0.044, a + b) * (1.0 - smoothstep(0.068, 0.22, gap));
}

void fragment() {
	float depth = distance_at(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec2 pixel = vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0) / 720.0;
	vec3 center = textureLod(scene_color, SCREEN_UV, 0.0).rgb;
	// Leave the working garden clear, including when looking down in build mode.
	float far_field = smoothstep(13.0, 48.0, depth);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// Forward+ handles contact shadows in the opaque pass with SSAO.
	if (depth < 9.0) {
		vec2 reach = pixel * min(9.0, 23.0 * PROJECTION_MATRIX[1].y / depth);
		float shade = contact(SCREEN_UV, reach * vec2(0.41, 0.12), depth, INV_PROJECTION_MATRIX)
			+ contact(SCREEN_UV, reach * vec2(-0.08, 0.54), depth, INV_PROJECTION_MATRIX)
			+ contact(SCREEN_UV, reach * vec2(0.67, 0.67), depth, INV_PROJECTION_MATRIX)
			+ contact(SCREEN_UV, reach * vec2(0.78, -0.78), depth, INV_PROJECTION_MATRIX);
		center *= 1.0 - vec3(0.044, 0.048, 0.035) * min(shade, 3.0) * (1.0 - smoothstep(5.0, 9.0, depth));
	}
#endif
	if (far_field < 0.01) {
		ALBEDO = center;
	} else {
		vec2 radius = pixel * (1.08 + 0.61 * smoothstep(52.0, 165.0, depth)) * far_field;
		vec3 sum = center * 2.0;
		float total = 2.0;
		// Reject nearer samples to keep the edges of close leaves and hats clean.
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 2.399963;
			vec2 uv = SCREEN_UV + vec2(cos(a), sin(a)) * radius * sqrt((float(i) + 1.0) / 8.0);
			float weight = smoothstep(9.0, 16.0, distance_at(uv, INV_PROJECTION_MATRIX));
			sum += textureLod(scene_color, uv, 0.0).rgb * weight;
			total += weight;
		}
		ALBEDO = sum / total;
	}
}
