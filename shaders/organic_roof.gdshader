shader_type spatial;
render_mode cull_disabled;
#include "noise.gdshaderinc"
#include "season.gdshaderinc"

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	// The generator leaves the cap, rafters and bindings at UV zero.
	// The other two UV ranges each describe a single spot or palm bundle.
	vec2 p = vec2(local.x + 0.57 * local.z, local.y - 0.43 * local.z);
	float wash = value_noise(p * 3.4) - 0.5;
	float detail = 1.0 - smoothstep(0.005, 0.028, length(fwidth(p)));
	float grain = detail * (value_noise(p * 49.0) - 0.5);
	vec3 base = COLOR.rgb;
	if (UV.x > 2.5) {
		float x = (UV.x - 3.5) * 2.0;
		float along = UV.y;
		float bend = x + 0.047 * sin(along * 6.0 + wash * 3.0);
		float strands = value_noise(vec2(bend * 5.0 + 2.6 * (local.x + local.z), 2.0 * along + local.y));
		float fine = detail * (value_noise(vec2(bend * 16.0 + 4.0 * (local.x + local.z), along * 5.0)) - 0.5);
		// Round the end of the bundle and split its lip into uneven wisps.
		float fringe = 0.902 + 0.066 * (strands - 0.5) + 0.034 * fine;
		float edge = fringe - along - 0.138 * pow(abs(bend), 2.8);
		if (edge < 0.0) {
			discard;
		}
		base *= 0.93 + 0.14 * strands + 0.076 * fine + 0.12 * wash;
		base += vec3(0.13, 0.073, 0.018) * (1.0 - smoothstep(0.0, 0.065, edge));
	} else if (UV.x > 0.5) {
		vec2 spot = (UV - vec2(1.5, 0.5)) * 2.0;
		float radius = length(spot) + 0.037 * wash + 0.014 * grain;
		if (radius > 0.946) {
			discard;
		}
		float rim = smoothstep(0.704, 0.87, radius);
		base = mix(base, vec3(0.62, 0.19, 0.09), rim * 0.73);
		base *= 0.95 + 0.1 * wash + 0.054 * grain;
	} else {
		float stroke = value_noise(p * vec2(16.0, 10.0)) - 0.5;
		base *= 1.0 + 0.115 * wash + 0.079 * stroke + 0.049 * grain;
	}
	ALBEDO = mix(base * (1.0 - wet_ground * 0.12), SNOW,
		snow_on(dot(NORMAL, VIEW_MATRIX[1].xyz), wash + 0.5));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float diffuse = 0.65 * smoothstep(-0.54, 0.53, facing) + 0.27 * smoothstep(0.08, 1.0, facing);
	vec3 bounce = vec3(0.097, 0.10, 0.122) * (1.0 - diffuse);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * (bounce * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION)
		+ diffuse * ATTENUATION);
}
