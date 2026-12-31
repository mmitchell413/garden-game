shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// Theora has no alpha channel. Decode two square images from one video
// frame so the premultiplied artwork and its opacity always stay in sync.
void fragment() {
	vec2 uv = UV * vec2(0.5, 1.0);
	vec3 ink = texture(TEXTURE, uv).rgb;
	float mask = texture(TEXTURE, uv + vec2(0.5, 0.0)).r;
	// Ignore compression noise in transparent pixels and on solid fills.
	float alpha = clamp((mask - 0.01) / 0.98, 0.0, 1.0);
	// Fade the premultiplied colour along with its opacity.
	COLOR = vec4(min(ink, vec3(alpha)), alpha) * COLOR.a;
}
