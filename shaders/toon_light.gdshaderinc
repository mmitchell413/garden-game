// Shared cartoon lighting: one soft step from shadow to light, plus a gentle rim.
// Include this in a spatial shader and it supplies light().

const float TOON_STEP = 0.10;
const vec3 RIM_COLOR = vec3(0.30, 0.22, 0.12);

void light() {
	float facing = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float lit = smoothstep(0.5 - TOON_STEP, 0.5 + TOON_STEP, facing);
	// A second, faint step keeps large round shapes from looking flat.
	lit *= 0.86 + 0.14 * smoothstep(0.72, 0.86, facing);
	lit *= ATTENUATION;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit * (1.0 + rim * RIM_COLOR);
}
