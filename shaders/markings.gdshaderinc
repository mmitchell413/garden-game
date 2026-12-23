// Model.mark stores one region number per connected surface. All marks
// follow local coordinates through animation and share the surface normal.
float dab(vec2 point, vec2 radii) {
	float d = length(point / radii);
	float blur = clamp(0.58 * fwidth(d), 0.055, 1.0);
	return (1.0 - smoothstep(1.0 - blur, 1.0 + blur, d)) / max(1.0, 0.45 * fwidth(d));
}

vec3 painted_eye(vec3 base, vec2 p, vec3 rim, float pupil) {
	float d = length(p);
	vec3 ink = mix(vec3(0.165, 0.082, 0.105), vec3(0.31, 0.165, 0.135), smoothstep(0.1, 1.0, -p.y));
	vec3 iris = mix(rim * (0.79 - 0.21 * p.y), ink, dab(p, vec2(pupil)));
	iris = mix(iris, vec3(1.0, 0.94, 0.78), dab(p - vec2(-0.26, 0.38), vec2(0.185)));
	iris += vec3(0.38, 0.42, 0.47) * dab(p - vec2(0.33, -0.28), vec2(0.086));
	return mix(base, iris, dab(p, vec2(1.0)));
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
		} else if (pattern == 3 || pattern == 6) {
			float band = abs(arc - (front ? 0.69 : 0.53));
			base = mix(base, pattern == 3 ? ivory : vec3(0.98,0.96,1.0),
				0.78 * fine * (1.0 - smoothstep(0.025, 0.073, band)) * (1.0 - smoothstep(0.5,0.86,abs(s))));
		} else if (pattern == 5 || pattern == 2) {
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
	} else if (id == 14 || id == 15 || id == 21) {
		vec2 q = vec2(pos.x,pos.y/tag.y);
		base = painted_eye(base,(pos.xy-vec2(-0.252,0.035))/0.053,ivory,0.77);
		for (int i = 0; i < 3; i++) {
			vec2 d = q - vec2(-0.078+float(i)*0.091, i == 1 ? 0.07 : 0.026);
			float pattern = id == 14 ? dab(d,vec2(0.022)) : dab(vec2(d.x+0.12*d.y,(q.y-0.072)*(i == 1 ? 0.86 : 1.09)),vec2(0.025,0.076));
			base = mix(base,id == 21 ? vec3(0.29,0.436,0.254) : ivory,pattern);
		}
	}
	return base;
}
