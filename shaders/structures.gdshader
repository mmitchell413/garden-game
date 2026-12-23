shader_type spatial;
#include "noise.gdshaderinc"
#include "season.gdshaderinc"

instance uniform float thins_out = 0.0;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

#include "model_light.gdshaderinc"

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
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 paper = vec2(local.x + local.z * 0.61, local.y - local.z * 0.37);
	float wash = value_noise(paper * 4.2);
	float stroke = value_noise(paper * vec2(4.5, 28.0) + wash);
	float grain = value_noise(paper * 97.0);
	float fade = 1.0 - smoothstep(0.007, 0.04, length(fwidth(paper)));
	vec3 base = COLOR.rgb * (0.93 + 0.14 * wash + fade * (0.062 * (stroke - 0.5) + 0.052 * (grain - 0.5)));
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
	float oak = smoothstep(0.13, 0.42, COLOR.r - COLOR.b) * smoothstep(0.32, 0.64, COLOR.g);
	base += vec3(0.063, 0.049, 0.027) * oak * (0.57 + 0.43 * wash);
	ALBEDO = mix(base * (1.0 - wet_ground * 0.12), SNOW, snow_on(n.y, wash));
	ALBEDO = garden_albedo(ALBEDO);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sunlight = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? garden_sun(LIGHT, INV_VIEW_MATRIX, TIME) : 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * model_light(NORMAL, LIGHT, VIEW, VIEW_MATRIX[1].xyz,
		sunlight, LIGHT_IS_DIRECTIONAL, 0.26);
}
