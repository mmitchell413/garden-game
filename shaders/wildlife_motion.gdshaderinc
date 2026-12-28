// Per-instance poses. Local coordinates and UV regions still describe the
// rest mesh so eyes, scales and feather markings follow the animal.
instance uniform float blink = 0.0;
instance uniform vec3 bird_pose = vec3(0.0); // tail direction, feet tucked, tail lift
instance uniform float feather_bend = 0.0;
instance uniform float insect_tuck = 0.0;
instance uniform float wing_flex = 0.0;
instance uniform vec2 frog_pose = vec2(0.0); // throat, hind leg extension
instance uniform vec4 beetle_step = vec4(0.0); // stride, lift, direction across the log
instance uniform vec2 snail_pose = vec2(0.0); // neck reach, feeler tilt
instance uniform vec2 fish_tail = vec2(0.0); // sweep at the wrist and the tip

void pose_animal(inout vec3 p, inout vec3 n, float region) {
	if (bird_pose.x != 0.0 && region < 0.5) {
		// Tail feathers and feet have no paint tag. Fold the feet up under
		// the belly in flight and let the tail pivot behind the rump.
		float foot = (1.0 - smoothstep(0.015, 0.14, p.y)) * bird_pose.y;
		p.y += 0.108 * foot;
		p.z += bird_pose.x * 0.084 * foot;
		float tail = max(0.0, p.z * bird_pose.x - 0.13);
		p.y += tail * bird_pose.z;
		if (tail > 0.0) {
			n.z -= bird_pose.x * bird_pose.z * n.y;
		}
	} else if (feather_bend != 0.0) {
		// In the folded mesh the long flight feathers point along Z.
		float reach = max(0.0, abs(p.z) - 0.08);
		p.x += reach * reach * feather_bend;
		n.z -= sign(p.z) * 2.0 * reach * feather_bend * n.x;
	} else if (insect_tuck != 0.0 && region < 0.5) {
		float leg = smoothstep(0.012, 0.063, -p.y) * smoothstep(0.021, 0.035, abs(p.x));
		p.yz += vec2(0.026, 0.029) * leg * insect_tuck;
	} else if (wing_flex != 0.0) {
		// Soft trailing edge. Tips lag behind the hinge at each reversal.
		float bend = max(0.0, p.x - 0.035) * wing_flex;
		p.y += bend * (p.x - 0.035);
		n.x -= 2.0 * bend * n.y;
	} else if (frog_pose != vec2(0.0)) {
		if (region < 0.5) {
			float bib = smoothstep(0.13, 0.23, p.z) * (1.0 - smoothstep(0.045, 0.11, abs(p.x)));
			p.z += 0.042 * frog_pose.x * bib;
		} else if (abs(region - 3.0) < 0.5) {
			float ankle = (1.0 - smoothstep(0.03, 0.101, p.y)) * frog_pose.y;
			p.z -= 0.19 * ankle;
			p.y -= 0.075 * ankle;
		}
	} else if (beetle_step != vec4(0.0) && region < 0.5) {
		// Front and rear legs move with the opposite middle leg.
		float foot = smoothstep(0.093, 0.132, abs(p.x));
		float group = sign(p.x) * (abs(p.z) > 0.052 ? 1.0 : -1.0);
		p.z += group * foot * beetle_step.x;
		p.y += foot * max(0.0, group * beetle_step.y);
		// Reach around the rounded bark without bending the shell.
		float across = dot(p.xz, beetle_step.zw);
		p.y -= foot * across * across * 2.1;
		if (p.z > 0.14) {
			p.x += smoothstep(0.125, 0.17, p.y) * beetle_step.y;
		}
	} else if (snail_pose != vec2(0.0) && abs(region - 64.0) > 0.5) {
		// The shell stays rigid while the head and eyestalks reach ahead.
		p.z -= smoothstep(0.04, 0.14, -p.z) * snail_pose.x;
		if (abs(region - 65.0) < 0.5) {
			float tip = smoothstep(0.09, 0.15, p.y);
			p.x += tip * snail_pose.y;
			p.y += tip * sign(p.x) * snail_pose.y * 0.48;
		}
	} else if (fish_tail != vec2(0.0)) {
		float spine = max(0.0, p.x + 0.14);
		float fin = max(0.0, p.x - 0.28);
		p.z += spine * spine * fish_tail.x + fin * fish_tail.y;
		n.x -= (2.0 * spine * fish_tail.x + step(0.28, p.x) * fish_tail.y) * n.z;
	}
	n = normalize(n);
}
