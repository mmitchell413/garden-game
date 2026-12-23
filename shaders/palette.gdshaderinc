// Mesh colours and procedural washes are authored in the same sRGB palette.
// Convert once, after pigment mixing, before Forward+ lights the surface.
vec3 garden_albedo(vec3 pigment) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return pigment;
#else
	vec3 c = max(pigment, vec3(0.0));
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
#endif
}

// source_color uniforms and sampled illustrations already arrive linear on Vulkan.
vec3 garden_pigment(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
#else
	return mix(c * 12.92, 1.055 * pow(max(c, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
#endif
}
