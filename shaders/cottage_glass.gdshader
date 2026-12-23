shader_type spatial;
render_mode unshaded;
#include "noise.gdshaderinc"

// A distant, softly focused valley seen through the small panes.
uniform float night;
uniform bool lagoon;
uniform bool alpine;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec3 ray = normalize(world - CAMERA_POSITION_WORLD);
	float x = (ray.x + ray.z * .72) * 9.;
	float y = ray.y - .069;
	float cloud = smoothstep(.46,.66,value_noise(vec2(x*.87,y*13.5)));
	vec3 sky = mix(vec3(1.12,1.07,.94), vec3(.24,.53,1.04),smoothstep(.01,.39,y));
	sky += vec3(.34,.27,.21) * cloud;
	float peak = .096 + .048 * sin(x * 1.46) + .067 * value_noise(vec2(x*2.,3.));
	float hill = .046 + .047 * sin(x * 1.8 + 2.);
	float crowns = -.05 + .135 * value_noise(vec2(x*4.,7.));
	vec3 result = mix(vec3(.48,.61,.67),sky,smoothstep(peak-.013,peak+.013,y));
	result = mix(vec3(.48,.63,.31), result,smoothstep(hill-.012,hill+.012,y));
	result = mix(vec3(.26,.47,.13) * (.87 + .36 * value_noise(vec2(x*7.,y*33.))),result,smoothstep(crowns-.012,crowns+.012,y));
		if (alpine) {
		float ridge = .154 + .048 * sin(x * 2.) + .036 * value_noise(vec2(x * 6.,4.));
		float snow = smoothstep(.15,.185,y + .043 * value_noise(vec2(x * 3.,y * 24.)));
		vec3 mountain = mix(vec3(.28,.42,.62),vec3(.88,.94,1.),snow);
		result = mix(result,mountain,smoothstep(hill,hill+.02,y) * (1.-smoothstep(ridge,ridge+.009,y)));
	}
	if (lagoon) {
		vec3 water = mix(vec3(.054,.71,.64),vec3(.085,.43,.69),smoothstep(-.06,.117,y));
		water += .18 * smoothstep(.61,.78,value_noise(vec2(x * 2.,y * 185.)));
		result = mix(water,result,smoothstep(.092,.101,y));
	}
	vec3 dusk = result * vec3(.048,.095,.23) + vec3(.018,.029,.053);
	ALBEDO = mix(result + vec3(.15,.12,.087),dusk,night);
}
