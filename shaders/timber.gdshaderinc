// Stagger broad washes and finer broken strokes. Fade small marks before
// they become subpixel in the character picker or on a distant neighbour.
float daubs(vec2 uv) {
	float fade = 1.0 - smoothstep(0.25, 1.0, length(fwidth(uv)));
	return (smoothstep(0.12, 0.88, value_noise(uv)) - 0.5) * fade;
}

// A dark fibre and its pale edge share the same bend. Leave gaps along
// the grain and fade both together as the projected spacing contracts.
float cut_fibre(float phase, float coverage) {
	float width = fwidth(phase);
	float visible = 1.0 - smoothstep(0.45, 1.65, width);
	float wave = sin(phase);
	float groove = smoothstep(0.77, 0.98, wave);
	float lip = smoothstep(0.25, 0.89, wave) * (1.0 - groove);
	return visible * coverage * (0.085 * lip - 0.165 * groove);
}

// Coordinates run across and then along a single plank. Bend the growth
// rings around one small knot and break their edges into short fibres.
float timber(vec2 board, float seed) {
	vec2 q = board - vec2(0.085 * (seed - 0.5), 0.61 * seed - 0.32);
	float r = length(q * vec2(27.0, 16.0));
	float knot = smoothstep(0.31, 0.59, seed) * (1.0 - smoothstep(0.65, 2.45, r));
	board.x -= q.x * knot * 0.71;
	board.x += 0.006 * sin(board.y * 9.0 + seed * 19.0) + seed;
	float fibre = daubs(board * vec2(71.0, 6.0));
	float phase = 168.0 * board.x + fibre * 1.65;
	float visible = 1.0 - smoothstep(1.1, 3.6, fwidth(phase));
	float line = smoothstep(0.48, 0.94, sin(phase));
	float cut = smoothstep(-0.29, 0.27, daubs(board * vec2(29.0, 3.6)));
	float pattern = (0.042 - 0.205 * line) * cut + 0.069 * fibre;
	// Split growth rings close to the knot, with gaps along the far side.
	float ring = 9.0 * r + 0.74 * fibre;
	pattern += cut_fibre(ring, knot * (0.7 + 0.55 * fibre));
	pattern += cut_fibre(phase * 2.37 + fibre, cut * smoothstep(-0.32, 0.12, fibre));
	pattern -= knot * (0.18 + 0.105 * cos(ring));
	return 1.0 + pattern * visible + 0.13 * daubs(board * vec2(19.0, 3.1));
}
