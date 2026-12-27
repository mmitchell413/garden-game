shader_type spatial;
render_mode unshaded, shadows_disabled;

void fragment() {
	float rim = 1.0 - smoothstep(0.12, 0.68, dot(NORMAL, VIEW));
	float glint = smoothstep(0.94, 0.99, dot(NORMAL, normalize(vec3(-0.38, 0.54, 0.75))));
	ALBEDO = mix(vec3(0.19, 0.79, 0.87), vec3(0.93, 1.0, 1.0), max(rim, glint));
	ALPHA = 0.35 + 0.65 * max(rim, glint);
}
