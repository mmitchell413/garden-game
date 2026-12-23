// Shared cartoon lighting: one soft step from shadow to light, plus a gentle rim.
// Include this in a spatial shader and it supplies light().

const float TOON_STEP = 0.285;
const vec3 RIM_COLOR = vec3(0.22, 0.146, 0.068);

void light() {
	float facing = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float lit = smoothstep(0.5 - TOON_STEP, 0.5 + TOON_STEP, facing);
	// A second, faint step keeps large round shapes from looking flat.
	lit *= 0.72 + 0.28 * smoothstep(0.58, 0.96, facing);
	lit *= ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		lit *= garden_sun(LIGHT, INV_VIEW_MATRIX, TIME);
	}
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	// Keep silhouettes warm without lighting the entire lawn at eye level.
	float up = dot(NORMAL, VIEW_MATRIX[1].xyz);
	rim *= 1.0 - smoothstep(0.5, 0.95, up);
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * garden_bounce(up, lit) * 0.65;
	}
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit * (mix(vec3(1.0, 0.84, 0.92), vec3(1.0), lit) + rim * RIM_COLOR);
}
