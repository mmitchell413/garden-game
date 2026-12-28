shader_type spatial;
render_mode unshaded;
#include "noise.gdshaderinc"
#include "season.gdshaderinc"

// A distant, softly focused valley seen through the small panes.
uniform float night;
global uniform float autumn;
global uniform float bare;
uniform bool lagoon;
uniform bool alpine;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

// A row of little firs in the snow: how much of one is here, and in Y how much snow lies on it.
// "around" goes from 0 to 1 all the way round, and has room for "count" of them. "blur" softens far rows.
vec2 firs(float around, float count, float y, float row, float ground, float tall, float blur) {
	float at = around * count + .37 * row;
	float cell = mod(floor(at), count);
	float luck = fract(sin(cell * 12.99 + row * 78.2) * 437.5);
	float other = fract(sin(cell * 41.3 + row * 19.7) * 917.3);
	float up = (y - ground - .02 * other) / (tall * (.45 + .75 * luck));
	// Boughs droop towards their tips, and no two tiers are alike.
	float aside = abs(fract(at) - .5 - .24 * (other - .5));
	float tier = fract(up * (3. + other) + aside * .9);
	float half_wide = (.3 + .13 * other) * (1. - up) * (1. - .36 * tier);
	float here = smoothstep(blur, -blur, aside - half_wide) * smoothstep(-.02, .02, up) * step(up, 1.) * step(.5, fract(luck * 7.3 + other));
	float patches = step(.5, value_noise(vec2(at * 9., y * 70.)) + .12 * (1. - tier));
	return vec2(here, smoothstep(.55, .12, tier) * patches);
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
	float white = lagoon ? 0. : smoothstep(.12,.5,snow_cover);
	sky = mix(sky,mix(vec3(.72,.77,.84),vec3(.6,.67,.77),smoothstep(0.,.4,y)),white * .85);
	vec3 result = mix(mix(vec3(.48,.61,.67),vec3(.6,.68,.77),white),sky,smoothstep(peak-.013,peak+.013,y));
	// The leaves turn and fall out there too, and snow lies on the hills.
	float leaves = value_noise(vec2(x*7.,y*33.));
	float turned = max(autumn, bare * .7);
	vec3 slopes = mix(vec3(.48,.63,.31), vec3(.66,.55,.32), turned * .8);
	vec3 trees = mix(vec3(.26,.47,.13), mix(vec3(.62,.3,.09),vec3(.68,.47,.13),leaves), autumn);
	trees = mix(trees, vec3(.33,.27,.2), bare * .85);
	slopes = mix(slopes, vec3(.86,.9,.96), snow_cover * smoothstep(.05,.45,leaves + .3));
	if (lagoon) {
		slopes = vec3(.48,.63,.31);
		trees = vec3(.26,.47,.13);
	}
	result = mix(slopes, result,smoothstep(hill-.012,hill+.012,y));
	result = mix(trees * (.87 + .36 * leaves),result,max(white,smoothstep(crowns-.012,crowns+.012,y)));
	if (white > 0.) {
		// Under snow the wood is a white slope with firs on it.
		vec3 field = mix(vec3(.6,.69,.83),vec3(.86,.89,.94),smoothstep(-.4,.1,y + .09 * value_noise(vec2(x * 1.3,y * 7.))));
		result = mix(result,field,white * (1.-smoothstep(hill-.022,hill+.012,y)));
		float around = atan(ray.x,-ray.z) / TAU + .5;
		for (int i = 0; i < 4; i++) {
			float row = float(i);
			vec2 fir = firs(around,107. - 17. * row,y,row,hill - .04 - .105 * row,.08 + .05 * row,.09 - .02 * row);
			vec3 tint = mix(vec3(.5,.59,.67),vec3(.2,.32,.28),row / 3.);
			result = mix(result,mix(tint,mix(vec3(.62,.7,.82),vec3(.87,.9,.94),row / 3.),.8 * fir.y),white * fir.x);
		}
	}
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
