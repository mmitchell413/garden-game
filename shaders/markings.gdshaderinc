// Model.mark stores one region number per connected surface. All marks
// follow local coordinates through animation and share the surface normal.
float dab(vec2 point, vec2 radii) {
	float d = length(point / radii);
	float blur = clamp(0.58 * fwidth(d), 0.055, 1.0);
	return (1.0 - smoothstep(1.0 - blur, 1.0 + blur, d)) / max(1.0, 0.45 * fwidth(d));
}

vec3 painted_eye(vec3 base, vec2 p, vec3 rim, float pupil) {
	// Close the lids to a fine curved line, hiding the glints first.
	p.y = (p.y + blink * (0.16 - 0.19 * p.x * p.x)) / (1.0 - 0.88 * blink);
	float d = length(p);
	vec3 ink = mix(vec3(0.165, 0.082, 0.105), vec3(0.31, 0.165, 0.135), smoothstep(0.1, 1.0, -p.y));
	vec3 iris = mix(rim * (0.79 - 0.21 * p.y), ink, dab(p, vec2(pupil)));
	iris = mix(iris, vec3(1.0, 0.94, 0.78), dab(p - vec2(-0.26, 0.38), vec2(0.185)));
	iris += vec3(0.38, 0.42, 0.47) * dab(p - vec2(0.33, -0.28), vec2(0.086));
	return mix(base, mix(iris, ink, smoothstep(0.4, 0.88, blink)), dab(p, vec2(1.0)));
}

vec3 markings(vec3 base, vec3 pos, vec2 tag) {
	int id = int(tag.x + 0.5);
	vec2 p = vec2(abs(pos.x), pos.y);
	vec3 gold = vec3(0.94, 0.69, 0.31);
	vec3 ivory = vec3(1.0, 0.87, 0.62);
	vec3 dark = vec3(0.24, 0.116, 0.145);
	float side = sign(pos.x);
	if (id == 1 && pos.z > 0.13) {
		// Frog muzzle, with a tapered smile and soft patches below the eyes.
		vec2 cheek = p - vec2(0.147, 0.295);
		base = mix(base, vec3(0.88, 0.39, 0.13), 0.62 * exp(-dot(cheek * vec2(31.0, 58.0), cheek * vec2(31.0, 58.0))));
		float spots = dab(cheek - vec2(-0.019, 0.012), vec2(0.006, 0.005))
			+ dab(cheek - vec2(0.003, 0.018), vec2(0.004)) + dab(cheek, vec2(0.005));
		base = mix(base, ivory, spots * 0.68);
		base = mix(base, vec3(0.285, 0.36, 0.13), dab(p - vec2(0.05, 0.329), vec2(0.008, 0.006)));
		float smile = p.y - 0.256 - 0.89 * p.x * p.x;
		base = mix(base, vec3(0.46, 0.225, 0.123), dab(vec2(p.x, smile), vec2(0.154, 0.0042)));
		base = painted_eye(base, (pos.xy - vec2(side * 0.115, 0.403)) / vec2(0.061, 0.059), gold, 0.81);
	} else if (id == 3 && pos.y > 0.128) {
		vec2 q = vec2(p.x - 0.26, pos.z + 0.087);
		float spots = dab(q, vec2(0.019, 0.027)) + dab(q - vec2(0.026, 0.05), vec2(0.01, 0.015))
			+ dab(q + vec2(0.026, 0.047), vec2(0.014, 0.018));
		base = mix(base, vec3(0.305, 0.46, 0.19), spots * 0.78);
	} else if (id == 6 && pos.z < -0.09) {
		// Dwarf cheeks and eyes. Freckles and the smile are darker on darker skin.
		vec3 tone = min(garden_pigment(tint), vec3(1.0));
		float dark_skin = smoothstep(0.30, 0.72, 1.0 - tone.g);
		// The blush is painted for light skin and would turn dark red.
		vec3 calm = base.r * vec3(1.0, 0.745, 0.548) * tone / max(tone.r, 0.01);
		base = mix(base, max(base, calm), 0.62 * dark_skin);
		// A soft light around the eyes keeps them clear.
		base *= 1.0 + 0.20 * dark_skin * (1.0 - smoothstep(0.3, 1.0, length((p - vec2(0.076, 0.101)) / vec2(0.044, 0.052))));
		base = painted_eye(base, (pos.xy - vec2(side * 0.076, 0.102)) / vec2(0.016, 0.022), dark, 0.92);
		float freckles = dab(p - vec2(0.117,0.059),vec2(0.0036)) + dab(p - vec2(0.138,0.065),vec2(0.004))
			+ dab(p - vec2(0.146,0.05),vec2(0.003));
		base = mix(base, vec3(0.66,0.335,0.18) * tone, freckles * 0.67);
		float smile = p.y + 0.008 - 5.4 * p.x * p.x;
		base = mix(base, vec3(0.45, 0.21, 0.15) * tone * (1.0 - 0.6 * dark_skin), dab(vec2(p.x, smile), vec2(0.043, 0.0042)));
	}
	return base;
}

// Zen. The tag says whether a lock is black or white, and "spot" is a place on that lock, across
// and along it. The shade carries the light on each lock.
vec3 tuxedo(vec3 shade, vec2 tag, vec2 spot) {
	if (tag.x > 62.5) {
		return shade;
	}
	const vec3 BLACK = vec3(0.152, 0.134, 0.170);
	if (tag.x > 60.5) {
		float d = length(spot);
		vec3 iris = mix(vec3(0.30, 0.62, 0.24), vec3(0.66, 0.86, 0.36), smoothstep(0.45, -0.75, spot.y));
		iris *= 1.0 - 0.5 * smoothstep(0.66, 0.93, d);
		iris = mix(iris, vec3(0.05, 0.045, 0.06), dab(spot, vec2(0.36, 0.60)));
		iris = mix(iris, vec3(1.0, 0.98, 0.9), dab(spot - vec2(-0.27, 0.36), vec2(0.19)));
		iris += vec3(0.25, 0.3, 0.22) * dab(spot - vec2(0.28, -0.34), vec2(0.10));
		return iris;
	}
	// Fine hairs run along each lock, and its tip catches a soft charcoal light.
	float hair = daubs(spot * vec2(95.0, 9.0)) + 0.6 * daubs(spot * vec2(190.0, 14.0));
	float snowy = smoothstep(-0.12, 0.12, tag.y);
	vec3 dark = BLACK * mix(0.60, 1.42, smoothstep(0.25, 1.0, shade.r)) * (1.0 + 0.12 * hair);
	vec3 pale = vec3(0.97, 0.94, 0.885) * mix(vec3(0.83, 0.79, 0.82), vec3(1.0), smoothstep(0.25, 0.85, shade.r)) * (1.0 + 0.035 * hair);
	return mix(dark, pale, snowy);
}

// The box turtle's shell: yellow rays from the oldest part of each plate, and a bar on each small
// plate of the rim. "spot" is where a point lies on its plate, and the tag holds the plate's number.
vec3 starry_shell(vec3 shade, vec2 tag, vec2 spot) {
	const vec3 DARK = vec3(0.215, 0.135, 0.095);
	const vec3 WARM = vec3(0.40, 0.25, 0.145);
	const vec3 RAY = vec3(0.95, 0.735, 0.33);
	float ray;
	float brush = daubs(spot * vec2(46.0, 46.0) + tag.y * 9.0);
	vec3 base;
	if (tag.x > 74.5) {
		float side = abs(spot.x + 0.02 * brush);
		float blur = max(0.03, fwidth(spot.x));
		float wide = 0.17 + 0.13 * tag.y;
		ray = 1.0 - smoothstep(wide - blur, wide + blur, side);
		// Soft ridges, one for each year she has grown.
		base = mix(DARK, WARM, 0.50 + 0.16 * sin(spot.x * 11.0 + 0.5 * brush));
	} else {
		float away = length(spot);
		float number = floor(tag.y * 13.0 + 0.5);
		float count = number < 4.5 ? 9.0 : 8.0;
		float turn = atan(spot.x, spot.y) * count + 1.7 * sin(number * 2.4) + 0.55 * sin(away * 24.0 + number) + 0.35 * brush;
		float blur = max(0.10, fwidth(spot.x) * count / max(away, 0.03));
		// The rays broaden on their way out, and no two are alike.
		float edge = 0.52 - 0.5 * away + 0.24 * sin(floor(turn / TAU + 0.25) * 2.7 + number);
		ray = smoothstep(edge - blur, edge + blur, sin(turn)) * smoothstep(0.035, 0.07, away);
		ray = max(ray, smoothstep(0.078, 0.058, away + 0.010 * brush));
		base = mix(DARK, WARM, 0.75 * smoothstep(0.32, 0.04, away) + 0.12 * brush);
	}
	vec3 color = mix(base, RAY * (1.0 + 0.10 * brush), 0.94 * ray * smoothstep(0.68, 0.88, shade.r));
	return color * shade;
}

// Clover's eye, one unit across. Her lid comes down over it from the top and meets the lower one in a
// curve of lashes.
vec3 bird_eye(vec2 spot) {
	float d = length(spot);
	vec3 eye = mix(vec3(0.12, 0.062, 0.058), vec3(0.58, 0.32, 0.18), smoothstep(0.30, -0.75, spot.y) * smoothstep(0.38, 0.70, d));
	eye *= 1.0 - 0.7 * smoothstep(0.80, 0.97, d);
	eye = mix(eye, vec3(1.0, 0.98, 0.9), dab(spot - vec2(-0.27, 0.36), vec2(0.22)));
	eye += vec3(0.26, 0.22, 0.18) * dab(spot - vec2(0.30, -0.36), vec2(0.12));
	float shut = smoothstep(0.0, 1.0, blink);
	float bow = 0.42 * spot.x * spot.x;
	float upper = spot.y - mix(1.25, -0.34 + bow, shut);
	float lower = mix(-1.25, -0.34 + bow, smoothstep(0.35, 1.0, shut)) - spot.y;
	float blur = max(0.03, fwidth(spot.y));
	eye = mix(eye, vec3(0.45, 0.68, 0.75), smoothstep(-blur, blur, upper));
	eye = mix(eye, vec3(0.97, 0.86, 0.70), smoothstep(-blur, blur, lower));
	float line = min(abs(upper), abs(lower));
	return mix(eye, vec3(0.20, 0.12, 0.13), (1.0 - smoothstep(0.05, 0.05 + 2.0 * blur, line)) * step(0.001, blink));
}

// Puddle and Hazel. Their colors are painted on, and this adds the lie of the hair or the feathers.
// "spot" is where a point was before she moved. With the tag 78, for Hazel and Clover, it is a place on
// one lock or feather, across and along it. The tag 77 is a dark eye.
vec3 russet(vec3 shade, vec2 tag, vec2 spot) {
	if (tag.x > 78.5) {
		return bird_eye(spot);
	}
	if (tag.x > 77.5) {
		float strand = daubs(spot * vec2(150.0, 15.0)) + 0.6 * daubs(spot * vec2(290.0, 24.0));
		return shade * (1.0 + 0.09 * strand);
	}
	if (tag.x > 76.5) {
		float d = length(spot);
		vec3 eye = mix(vec3(0.115, 0.065, 0.045), vec3(0.30, 0.165, 0.09), smoothstep(0.30, -0.80, spot.y) * smoothstep(0.35, 0.65, d));
		eye *= 1.0 - 0.75 * smoothstep(0.72, 0.95, d);
		eye = mix(eye, vec3(1.0, 0.98, 0.9), dab(spot - vec2(-0.27, 0.36), vec2(0.21)));
		eye += vec3(0.24, 0.20, 0.15) * dab(spot - vec2(0.28, -0.36), vec2(0.11));
		return eye;
	}
	float wave = daubs(spot * vec2(9.0, 8.0));
	vec2 lie = vec2(spot.x, spot.y - 0.30 * spot.x) + 0.02 * wave;
	float lock = daubs(lie * vec2(17.0, 64.0));
	float hair = daubs(lie * vec2(40.0, 150.0) + 0.5 * wave);
	return shade * (1.0 + 0.13 * lock + 0.09 * hair + 0.05 * wave);
}

// Junior. The tag runs from the red gold of his ears at -0.4 to the cream of his feathers at 1,
// and "spot" is a place on a lock of hair, across and along it.
vec3 golden(vec3 shade, vec2 tag, vec2 spot) {
	if (tag.x > 72.5) {
		return shade;
	}
	const vec3 RED = vec3(0.67, 0.40, 0.185);
	const vec3 GOLD = vec3(0.83, 0.605, 0.345);
	const vec3 CREAM = vec3(0.965, 0.85, 0.655);
	if (tag.x > 70.5) {
		float d = length(spot);
		vec3 iris = mix(vec3(0.27, 0.125, 0.06), vec3(0.50, 0.27, 0.11), smoothstep(0.35, -0.75, spot.y));
		iris *= 1.0 - 0.72 * smoothstep(0.66, 0.90, d);
		iris = mix(iris, vec3(0.055, 0.035, 0.045), dab(spot, vec2(0.47, 0.51)));
		iris = mix(iris, vec3(1.0, 0.98, 0.9), dab(spot - vec2(-0.27, 0.36), vec2(0.20)));
		iris += vec3(0.28, 0.24, 0.18) * dab(spot - vec2(0.28, -0.34), vec2(0.10));
		return iris;
	}
	// Fine hairs run along each lock, which is lit on its tip and shaded where another lies over it.
	float hair = daubs(spot * vec2(82.0, 8.0)) + 0.6 * daubs(spot * vec2(170.0, 13.0));
	float lit = smoothstep(0.25, 0.95, shade.r);
	float pale = tag.y + 0.10 * hair + 0.14 * (lit - 0.6);
	vec3 coat = mix(RED, GOLD, smoothstep(-0.45, 0.12, pale));
	coat = mix(coat, CREAM, smoothstep(0.12, 0.92, pale));
	return coat * (1.0 + 0.06 * hair) * mix(vec3(0.86, 0.76, 0.68), vec3(1.03), lit);
}
