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
	} else if (id == 4 && pos.y > 0.08) {
		vec2 q = vec2(p.x, pos.z);
		float spots = dab(q - vec2(0.054,-0.101), vec2(0.023,0.019))
			+ dab(q - vec2(0.086,-0.025), vec2(0.019,0.028))
			+ dab(q - vec2(0.044,0.044), vec2(0.023));
		base = mix(base, vec3(0.184,0.103,0.142), spots);
		base *= 0.47 + 0.53 * smoothstep(0.001, 0.005, p.x);
	} else if (id == 5 && pos.z > 0.108) {
		base = painted_eye(base, (pos.xy - vec2(side * 0.051, 0.107)) / 0.018, ivory, 0.78);
	} else if (id == 6 && pos.z < -0.09) {
		// Dwarf cheeks and eyes.
		base = painted_eye(base, (pos.xy - vec2(side * 0.076, 0.102)) / vec2(0.016, 0.022), dark, 0.92);
		float freckles = dab(p - vec2(0.117,0.059),vec2(0.0036)) + dab(p - vec2(0.138,0.065),vec2(0.004))
			+ dab(p - vec2(0.146,0.05),vec2(0.003));
		base = mix(base, vec3(0.66,0.335,0.18), freckles * 0.67);
		float smile = p.y + 0.008 - 5.4 * p.x * p.x;
		base = mix(base, vec3(0.45, 0.21, 0.15), dab(vec2(p.x, smile), vec2(0.043, 0.0042)));
	} else if (id == 7 && pos.z < -0.04) {
		// Robin, taper the buff brow into the crown.
		vec2 q = vec2((atan(p.x, (-pos.z-0.009)/1.06)-0.75)*0.14, p.y-0.037);
		base = mix(base, vec3(0.72, 0.42, 0.17), 0.77 * dab(vec2(q.x,q.y-0.031+10.0*q.x*q.x),vec2(0.026,0.004)));
		base = painted_eye(base, vec2(side*q.x,q.y) / vec2(0.021,0.021),gold,0.87);
	} else if (id == 8) {
		float band = min(abs(pos.z + 0.004), abs(pos.z - 0.043)) + 0.002 * sin(pos.y * 150.0);
		base = mix(vec3(0.32, 0.17, 0.145), base, smoothstep(0.009, 0.014, band));
	} else if (id == 9 && pos.z < -0.063) {
		vec2 q = pos.xy / tag.y;
		base = painted_eye(base, (q - vec2(side * 0.62,0.13)) / vec2(0.33,0.42),dark,0.95);
	} else if (id == 10) {
		// The same pigment wraps over both sides, including the scalloped rim.
		int pattern = int(round(abs(tag.y) * 0.25)) - 1;
		bool front = tag.y > 0.0;
		float t = (tag.x - 10.0) * 1.25 + 0.5;
		float s = abs(tag.y) - float(pattern + 1) * 4.0;
		float fine = 1.0 - smoothstep(0.08, 0.37, fwidth(s));
		float arc = t + 0.085 * s * s + 0.024 * sin(10.0 * s) * fine;
		float rim = max(arc, abs(s) * 0.95);
		float aa = clamp(fwidth(rim), 0.02, 0.12);
		vec3 ink = mix(dark, base, pattern == 6 ? 0.55 : 0.19);
		// Branch before the eyespots and taper into the darker wing margin.
		float rib = s + 0.34 * t - 0.13 + 0.07 * sin(t * 5.0);
		float fork = max(t - (front ? 0.31 : 0.42), 0.0);
		float vein = min(abs(rib), abs(rib - fork * (front ? 1.35 : -1.42)));
		float width = mix(0.054, 0.011, t);
		float line = 1.0 - smoothstep(0.0, width + 0.015, vein);
		base *= 1.0 - 0.185 * fine * line * (1.0 - smoothstep(0.43, 0.83, t));
		base = mix(base, ink, smoothstep(0.82-aa, 0.85+aa, rim));
		vec2 q = vec2(t, s);
		if (pattern == 4 || (pattern == 1 && !front)) {
			// Peacock eyes and a smaller blue hindwing spot.
			vec2 eye = (q - vec2(0.65, -0.12)) / vec2(0.128, 0.32);
			if (pattern == 1) eye *= 1.52;
			base = mix(base, gold, dab(eye, vec2(1.19)));
			base = mix(base, ink, dab(eye, vec2(0.94)));
			base = mix(base, vec3(0.54,0.87,0.88), dab(eye+vec2(0.17,0.23), vec2(0.44)));
		} else if (pattern == 8) {
			float band = abs(arc - (front ? 0.69 : 0.53));
			base = mix(base, ivory,
				0.78 * fine * (1.0 - smoothstep(0.025, 0.073, band)) * (1.0 - smoothstep(0.5,0.86,abs(s))));
		} else if (pattern == 5 || pattern == 2 || (front && (pattern == 3 || pattern == 6))) {
			base = mix(base, ink, dab(q-vec2(0.54,-0.27),vec2(0.073,0.13)));
			if (pattern == 5) base = mix(base, ink, dab(q-vec2(0.68,0.25),vec2(0.052,0.098)));
		}
		float dots = dab(q-vec2(0.91,-0.07),vec2(0.034,0.113))
			+ dab(q-vec2(0.865,0.49),vec2(0.027,0.085))
			+ dab(q-vec2(0.87,-0.54),vec2(0.028,0.09));
		base = mix(base, ivory, dots * fine);
	} else if (id == 11) {
		// The snail's whorl is a band of shell pigment.
		vec2 q = vec2(pos.z-0.023,pos.y-0.103);
		float r = length(q);
		float spiral = abs(fract((r-0.006)/0.055 - atan(q.y,q.x)/6.283185 + 0.5)-0.5);
		float stripe = 1.0 - smoothstep(0.053, 0.117, spiral);
		base = mix(base,vec3(0.99,0.73,0.35),stripe*smoothstep(0.005,0.017,r)*(1.0-smoothstep(0.084,0.106,r)));
	} else if (id == 12) {
		base = mix(base,dark,smoothstep(0.136,0.145,pos.y));
		if (pos.z < -0.17) {
			base = mix(base,ivory,dab(pos.xy-vec2(side*0.033-0.003,0.155),vec2(0.003)));
		}
	} else if (id == 13 && pos.z > 0.06) {
		base = mix(base,vec3(0.98,0.37,0.15),0.59*dab(p-vec2(0.138,-0.048),vec2(0.027,0.011)));
		base = painted_eye(base,(pos.xy-vec2(side*0.106,0.004))/vec2(0.045,0.059),ivory,0.71);
	} else if (id == 14) {
		// Integer bands encode species markings, with body depth in the remainder.
		int pattern = int(floor(tag.y * 0.25));
		vec2 q = vec2(pos.x, pos.y / max(0.4, mod(tag.y, 4.0)));
		vec3 ink = vec3(0.21,0.18,0.18);
		if (pattern <= 1) {
			float phase = pattern == 0 ? 65.0*q.x + 4.0*q.y : 32.0*(q.x + 0.32*q.y);
			float width = max(0.12, fwidth(phase)*0.5);
			float bars = smoothstep(-width,width,cos(phase));
			if (pattern == 0) {
				bars *= smoothstep(-0.08,0.08,q.y);
				ink = vec3(0.26,0.31,0.18);
			}
			base = mix(base,ink,bars*(1.0-smoothstep(0.25,0.32,abs(q.x))));
		} else if (pattern <= 4) {
			vec3 stripe = pattern == 2 ? ink : (pattern == 3 ? vec3(0.81,0.18,0.2) : vec3(0.97,0.52,0.58));
			base = mix(base,stripe,1.0-smoothstep(0.013,0.034,abs(q.y)));
		} else if (pattern == 5) {
			vec2 d = vec2(mod(q.x+.046,.092)-.046,q.y);
			base = mix(base,ink,dab(d,vec2(.029,.022)));
		} else if (pattern == 6 || pattern == 7) {
			base = mix(base,ink,dab(q-vec2(.255,0.0),vec2(.039)));
			if (pattern == 7) base = mix(base,ink,dab(q,vec2(.041)));
		} else if (pattern == 8 || pattern == 9) {
			base = mix(base,ink,dab(q-vec2(-.15,.045),vec2(.045,.035)));
			if (pattern == 8) base = mix(base,vec3(.96,.32,.15),dab(q-vec2(-.115,.045),vec2(.014,.021)));
		}
		if (pattern == 4 || pattern == 8 || (pattern >= 10 && pattern <= 14)) {
			// Stagger rounded dabs across the back. Avoid seams at cell boundaries.
			vec2 cell = q*vec2(11.0,13.0);
			cell.x += mod(floor(cell.y),2.0)*.5;
			vec2 d = fract(cell)-.5;
			float radius = .205+.062*cos(dot(floor(cell),vec2(7.5,3.7)));
			float spots = (1.0-smoothstep(radius-.05,radius+.05,length(d))) * smoothstep(-.21,-.145,q.x);
			spots *= smoothstep(pattern==4 ? .02 : -.09,pattern==4 ? .085 : .015,q.y);
			vec3 pigment = pattern == 11 || pattern == 12 ? ivory : ink;
			if (pattern == 8) pigment = vec3(1.0,.69,.26);
			if (pattern == 10) pigment = vec3(.62,.2,.15);
			base = mix(base,pigment,spots*(pattern==14 ? .28 : .9));
		}
		base = painted_eye(base,(pos.xy-vec2(-0.252,0.035))/0.053,ivory,0.77);
	}
	return base;
}

// Zen, whose coat follows the unposed cat through every turn. The tag holds how far a point
// lies inside the white, and "spot" is where it was before he moved.
vec3 tuxedo(vec3 shade, vec2 tag, vec2 spot) {
	if (tag.x > 62.5) {
		return shade;
	}
	const vec3 BLACK = vec3(0.152, 0.134, 0.170);
	if (tag.x > 61.5) {
		return BLACK;
	}
	if (tag.x > 60.5) {
		float d = length(spot);
		vec3 iris = mix(vec3(0.30, 0.62, 0.24), vec3(0.66, 0.86, 0.36), smoothstep(0.45, -0.75, spot.y));
		iris *= 1.0 - 0.5 * smoothstep(0.66, 0.93, d);
		iris = mix(iris, vec3(0.05, 0.045, 0.06), dab(spot, vec2(0.36, 0.60)));
		iris = mix(iris, vec3(1.0, 0.98, 0.9), dab(spot - vec2(-0.27, 0.36), vec2(0.19)));
		iris += vec3(0.25, 0.3, 0.22) * dab(spot - vec2(0.28, -0.34), vec2(0.10));
		return iris;
	}
	float tuft = daubs(spot * vec2(26.0, 38.0));
	float blur = max(0.006, fwidth(tag.y));
	float snowy = smoothstep(-blur, blur, tag.y + mix(0.005, 0.018, smoothstep(0.26, 0.42, spot.y)) * tuft);
	float lock = daubs(spot * vec2(13.0, 47.0) + 0.4 * tuft);
	vec3 coat = mix(BLACK * (1.0 + 0.22 * lock), vec3(0.95, 0.92, 0.86) * (1.0 + 0.05 * lock), snowy);
	return coat * shade;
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
		float side = abs(spot.x + 0.05 * brush);
		float blur = max(0.03, fwidth(spot.x));
		float wide = 0.17 + 0.13 * tag.y;
		ray = 1.0 - smoothstep(wide - blur, wide + blur, side);
		base = mix(DARK, WARM, 0.55 + 0.25 * brush);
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

// Hazel. Her colors are painted on, and this adds the lie of the hair. "spot" is where a point was
// before she moved. The tag 77 is a dark eye.
vec3 russet(vec3 shade, vec2 tag, vec2 spot) {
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
// and "spot" is where a point was before he moved, so his hair keeps its lie.
vec3 golden(vec3 shade, vec2 tag, vec2 spot) {
	if (tag.x > 72.5) {
		return shade;
	}
	const vec3 RED = vec3(0.67, 0.40, 0.185);
	const vec3 GOLD = vec3(0.83, 0.605, 0.345);
	const vec3 CREAM = vec3(0.965, 0.85, 0.655);
	if (tag.x > 71.5) {
		return GOLD * 0.97;
	}
	if (tag.x > 70.5) {
		float d = length(spot);
		vec3 iris = mix(vec3(0.27, 0.125, 0.06), vec3(0.50, 0.27, 0.11), smoothstep(0.35, -0.75, spot.y));
		iris *= 1.0 - 0.72 * smoothstep(0.66, 0.90, d);
		iris = mix(iris, vec3(0.055, 0.035, 0.045), dab(spot, vec2(0.47, 0.51)));
		iris = mix(iris, vec3(1.0, 0.98, 0.9), dab(spot - vec2(-0.27, 0.36), vec2(0.20)));
		iris += vec3(0.28, 0.24, 0.18) * dab(spot - vec2(0.28, -0.34), vec2(0.10));
		return iris;
	}
	// Long wavy locks that run back and down.
	float wave = daubs(spot * vec2(7.0, 5.0));
	vec2 lie = vec2(spot.x + 0.55 * spot.y, spot.y - 0.55 * spot.x) + 0.035 * wave;
	float lock = daubs(lie * vec2(11.0, 40.0));
	float hair = daubs(lie * vec2(24.0, 96.0) + 0.5 * wave);
	float pale = tag.y + 0.13 * lock + 0.05 * wave;
	vec3 coat = mix(RED, GOLD, smoothstep(-0.45, 0.12, pale));
	coat = mix(coat, CREAM, smoothstep(0.12, 0.92, pale));
	return coat * (1.0 + 0.09 * lock + 0.06 * hair) * mix(vec3(0.80, 0.66, 0.62), vec3(1.0), smoothstep(0.45, 1.0, shade.r)) * mix(0.86, 1.0, shade.r);
}
