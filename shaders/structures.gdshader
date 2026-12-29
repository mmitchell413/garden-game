shader_type spatial;
#include "noise.gdshaderinc"
#include "season.gdshaderinc"

instance uniform float thins_out = 0.0;
// From 0 to 1, for the roof of a building that makes way for the view.
instance uniform float melted = 0.0;
// The dry part below the roof of a building: half its width and depth, its middle in Z and its height.
instance uniform vec4 roofed = vec4(0.0);
// The paint somebody gave it, with alpha 0 for bare wood. The alpha of COLOR marks what takes
// paint and how light that spot is. See tools/models/paint_marks.py, which has the same scale.
instance uniform vec4 coat : source_color = vec4(0.0);
const float PAINT_SCALE = 0.6;
// Colors ribbons and paper that are modelled in white.
uniform vec3 tint : source_color = vec3(1.0);
varying vec3 local;

void vertex() {
	local = VERTEX;
	// Tufts at the foot of a piece stay outside when it stands in the cottage, far below the garden.
	if (UV.x < -0.5 && UV.x > -1.5 && (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).y < -20.0) {
		VERTEX = vec3(0.0);
	}
}

#include "model_light.gdshaderinc"
#include "timber.gdshaderinc"

// Painted festival faces follow the turned wood, including pumpkin grooves.
float prize_mark(vec2 p, vec2 size) {
	float d = length(p / size);
	float fade = clamp(fwidth(d) * 0.58, 0.045, 0.86);
	return 1.0 - smoothstep(1.0 - fade, 1.0 + fade, d);
}

void fragment() {
	garden_position = (MODEL_MATRIX * vec4(local, 1.0)).xyz;
	if (thins_out > 0.5 && is_thinned(garden_position, FRAGCOORD.xy)) {
		discard;
	}
	if (melted > 0.0 && fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) < melted) {
		discard;
	}
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 paper = vec2(local.x + local.z * 0.61, local.y - local.z * 0.37);
	float wash = value_noise(paper * 4.2);
	float stroke = value_noise(paper * vec2(4.5, 28.0) + wash);
	float grain = pigment_noise(paper * 97.0);
	float fade = 1.0 - smoothstep(0.007, 0.04, length(fwidth(paper)));
	float painted = coat.a * (1.0 - step(0.9, COLOR.a));
	float shade = COLOR.a / PAINT_SCALE;
	vec3 pigment = oak_tone(COLOR.rgb);
	// Paint evens out the wood below it. Pale colors keep warm, light shadows instead of gray ones.
	float pale = smoothstep(0.25, 0.75, dot(coat.rgb, vec3(0.3, 0.59, 0.11)));
	float lit = min(pow(shade, mix(0.8, 0.5, pale)), 1.12);
	vec3 brushed = coat.rgb * lit * (0.95 + 0.08 * wash) * mix(vec3(1.0), mix(vec3(1.06, 0.98, 0.86), vec3(1.0), smoothstep(0.5, 1.0, lit)), pale);
	// The lamps of the cottage are strong, and bright paint would glow under them.
	brushed *= garden_position.y < -20.0 ? 0.84 : 1.0;
	float worn = smoothstep(1.12, 1.26, shade) * smoothstep(0.6, 0.74, value_noise(paper * 31.0));
	pigment = mix(pigment, mix(brushed, pigment, 0.5 * worn), painted);
	vec3 base = pigment * tint * (0.93 + 0.14 * wash + fade * (0.062 * (stroke - 0.5) + 0.052 * (grain - 0.5)));
	// Sparse, crisp strokes of a loaded brush, lighter and darker, where no other texture is.
	float bare = 1.0 - step(1.5, abs(UV.x));
	vec2 sweep = vec2(paper.x * 9.0 + 0.7 * wash, paper.y * 34.0 + 2.6 * wash);
	float dab = value_noise(sweep);
	float gap = smoothstep(0.42, 0.62, value_noise(paper * 6.5 + 17.0));
	base *= 1.0 + bare * fade * gap * (0.11 * smoothstep(0.66, 0.74, dab) - 0.1 * (1.0 - smoothstep(0.24, 0.31, dab)));
	// Map material only to authored surfaces, leaving nails and reliefs clean.
	vec3 smooth_base = base;
	if (UV.x > 1.5 && UV.x < 2.5) {
		// Planks that run away from the player, along Z.
		base *= timber(vec2(local.x + 0.39 * local.y, local.z), UV.y);
	} else if (UV.x > 21.5 && UV.x < 23.5) {
		vec2 board = UV.x > 22.5 ? local.xy : local.yx;
		board.x += 0.39 * local.z;
		base *= timber(board, UV.y);
	} else if (UV.x > 24.5 && UV.x < 25.5) {
		float furrow = volume_noise(local * vec3(41.0, 41.0, 5.0));
		base *= 0.92 + 0.25 * furrow - 0.22 * smoothstep(0.65, 0.81, furrow) * fade;
	} else if (UV.x > 25.5 && UV.x < 26.5) {
		float chip = volume_noise(local * vec3(39.0, 29.0, 39.0));
		base *= 0.89 + 0.17 * chip + 0.105 * smoothstep(0.62, 0.73, chip) * fade;
	} else if (UV.x > 28.0) {
		// Local coordinates on the sawn ends. Offset the heart and break a
		// ring open at the edge with a short drying crack.
		vec2 q = UV - vec2(30.0, 0.0);
		float r = length(q) + 0.046 * (value_noise(q * 3.0) - 0.5);
		float rings = sin(r * 32.0 + 0.53 * sin(q.y * 9.0));
		float visible = 1.0 - smoothstep(0.045, 0.125, fwidth(r));
		float crack = abs(q.y - 0.24 * q.x + 0.045 * sin(9.0 * q.x));
		float split = smoothstep(0.29, 0.85, q.x) * (1.0 - smoothstep(0.012, 0.049, crack));
		base *= 1.0 - visible * (0.24 * smoothstep(0.45, 0.98, rings) + 0.54 * split);
		base *= 0.76 + 0.24 * smoothstep(0.09, 0.39, r);
	}
	// Paint fills most of the grain.
	base = mix(base, smooth_base, 0.45 * painted);
	if (UV.x > 15.5 && UV.x < 19.5 && local.z > 0.045) {
		int prize = int(UV.x + 0.5) - 16;
		vec2 layout_face = prize == 0 ? vec2(0.797, 0.085) : (prize == 1 ? vec2(0.819, 0.092)
			: (prize == 2 ? vec2(0.591, 0.071) : vec2(0.944, 0.077)));
		vec2 q = vec2(abs(local.x), local.y - layout_face.x);
		vec2 eye = q - vec2(layout_face.y, 0.0);
		float smile = prize_mark(vec2(q.x,q.y+0.059-8.1*q.x*q.x),vec2(0.048,0.005));
		base = mix(base,vec3(0.24,0.13,0.098),max(smile,prize_mark(eye,vec2(0.021,0.03))));
		base = mix(base,vec3(1.0,0.95,0.8),prize_mark(eye-vec2(-0.005,0.011),vec2(0.006)));
		if (prize == 0) {
			base = mix(base,vec3(0.49,0.119,0.067),prize_mark(q+vec2(0.0,0.017),vec2(0.027,0.015)));
		} else if (prize == 1) {
			base = mix(base,vec3(0.89,0.21,0.032),0.74*prize_mark(q-vec2(0.162,-0.06),vec2(0.047,0.022)));
		}
	}
	float sky = smoothstep(-0.63, 0.54, n.y);
	base *= mix(vec3(0.78, 0.72, 0.78), vec3(1.0, 0.99, 0.97), sky);
	base *= 0.73 + 0.27 * smoothstep(-0.04, 0.32, local.y);
	base += vec3(0.054, 0.042, 0.023) * smoothstep(0.49, 0.98, n.y);
	// Keep a golden shoulder on tall wooden uprights facing the sun.
	float oak = smoothstep(0.13, 0.42, COLOR.r - COLOR.b) * smoothstep(0.32, 0.64, COLOR.g) * (1.0 - painted);
	base += vec3(0.063, 0.049, 0.027) * oak * (0.57 + 0.43 * wash);
	// Neither rain nor snow gets into the cottage.
	float outdoors = step(-20.0, garden_position.y);
	if (local.y < roofed.w) {
		vec2 from_eaves = roofed.xy - abs(local.xz - vec2(0.0, roofed.z));
		outdoors *= 1.0 - smoothstep(0.12, 0.5, min(from_eaves.x, from_eaves.y) + 0.12 * (wash - 0.5));
	}
	ALBEDO = mix(base * (1.0 - wet_ground * 0.12 * outdoors), SNOW, UV.x < -1.5 ? 0.0 : outdoors * snow_on(n.y, wash));
	ALBEDO = garden_albedo(ALBEDO);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sunlight = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? garden_sun(LIGHT, INV_VIEW_MATRIX, TIME) : 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * model_light(NORMAL, LIGHT, VIEW, VIEW_MATRIX[1].xyz,
		sunlight, LIGHT_IS_DIRECTIONAL, 0.26);
}
