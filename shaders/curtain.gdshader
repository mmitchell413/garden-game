shader_type spatial;
render_mode cull_disabled;
// Two halves of a curtain, or the ruffle along the top. UV.x goes from the outer edge to the middle
// of the window (-side to side over the ruffle), and UV.y from the rod down. See window_curtains.gd.
#include "noise.gdshaderinc"

uniform sampler2D cloth : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float night;
uniform bool ruffle;
uniform float half_wide = .8;
uniform float inner = .5; // How far from the middle an open half ends.
uniform float drop = 1.3;
uniform float closed : hint_range(0., 1.);
uniform float let_down : hint_range(0., 1.) = 1.;
uniform float flutter;
instance uniform float side = 1.;
const float CLOTH = .62; // The cloth repeats after this much.
const float FULLNESS = 1.45; // Cloth for each unit of the half when it is closed.
const float TIE = .64;
varying float fold;
varying float tied;
varying vec3 room_way;

float tie_at(float v) {
	return exp(-pow((v - TIE) / (v < TIE ? .3 : .16), 2.));
}

vec3 hang(vec2 at) {
	if (ruffle) {
		float wave = at.x * 62.8 + .9 * sin(at.x * 9.);
		float loose = .35 + .65 * at.y;
		return vec3((at.x - .5) * 2. * (half_wide + .03) + .008 * sin(wave * .5) * at.y, -at.y * drop * let_down, .046 + .026 * loose * sin(wave));
	}
	float open = 1. - closed;
	float wide = half_wide - inner * open;
	// Tied back halfway down, and falling loose again below that.
	float gather = 1. - .56 * open * tie_at(at.y);
	float x = half_wide - wide * at.x * gather;
	float wave = at.x * 28.3 + .8 * sin(at.x * 7. + 1.3) + .35 * sin(at.y * 4. + at.x * 5.) * open;
	float deep = mix(.034, .021, closed) * mix(1., .55, open * tie_at(at.y)) * (.55 + .45 * smoothstep(.0, .2, at.y));
	float sway = flutter * at.y * at.y * .06 * sin(TIME * 5. + at.x * 2.);
	float y = -at.y * drop * let_down - .02 * open * at.x * at.y;
	return vec3(side * x, y, deep * sin(wave) + sway + .012 * open * tie_at(at.y));
}

void vertex() {
	vec3 here = hang(UV);
	vec3 across = hang(UV + vec2(.004, 0.)) - here;
	vec3 down = hang(UV + vec2(0., .004)) - here;
	VERTEX = here;
	NORMAL = normalize(cross(down, across)) * (ruffle ? 1. : -side);
	if (NORMAL.z < 0.) NORMAL = -NORMAL;
	float wave = ruffle ? UV.x * 62.8 + .9 * sin(UV.x * 9.) : UV.x * 28.3 + .8 * sin(UV.x * 7. + 1.3) + .35 * sin(UV.y * 4. + UV.x * 5.) * (1. - closed);
	fold = sin(wave);
	tied = 1. - closed;
}

void fragment() {
	float high = UV.y * drop;
	// Wide scallops along the ruffle.
	float edge = ruffle ? 1. - .17 * (1. - abs(sin(UV.x * 31.4))) : 1.;
	if (UV.y > edge) discard;
	float along = ruffle ? UV.x * 2. * half_wide * 1.25 : UV.x * half_wide * FULLNESS;
	vec3 tone = texture(cloth, vec2(along, high + (ruffle ? .1 : 0.)) / CLOTH).rgb;
	vec3 plain = textureLod(cloth, vec2(.5), 9.).rgb;
	// A hem with a row of stitches, and the gathered edge at the top.
	float from_hem = (edge - UV.y) * drop;
	float hem = smoothstep(.052, .048, from_hem);
	tone = mix(tone, mix(plain, vec3(1., .95, .84), .3), .55 * hem);
	float stitch = smoothstep(.004, .002, abs(from_hem - .056)) * step(.4, fract(along * 26.));
	tone = mix(tone, plain * .55, .7 * stitch);
	// Deep between the folds, and light on top of them.
	tone *= mix(vec3(.62, .53, .58), vec3(1.07, 1.05, 1.), smoothstep(-1., .55, fold));
	if (ruffle) {
		tone *= mix(.7, 1., smoothstep(.0, .3, UV.y));
	} else {
		tone *= mix(.62, 1., smoothstep(.1, .3, high));
		float pulled = abs(UV.y - TIE + .03 * UV.x);
		tone *= mix(1., .66 + .34 * smoothstep(.016, .06, pulled), tied);
		// The band that holds it back.
		if (tied > .35 && pulled < .021) {
			float round_ = pulled / .021;
			tone = mix(plain * .5, vec3(.79, .6, .3), .75) * (1.1 - .5 * round_ * round_) * (.88 + .12 * sin(UV.x * 150. + UV.y * 300.));
		}
	}
	// The right half is the same sheet turned about, so its front is its back.
	bool is_front = FRONT_FACING == (ruffle || side < 0.);
	if (!is_front) tone *= .72;
	if (!ruffle && side > 0.) NORMAL = -NORMAL;
	ALBEDO = tone * mix(vec3(1.), vec3(.78, .67, .61), night);
	// Daylight comes through it a little.
	EMISSION = tone * vec3(1., .9, .72) * .05 * (1. - night);
	ROUGHNESS = 1.;
	SPECULAR = 0.;
}

void light() {
	float wrap = smoothstep(-.4, 1., dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * (wrap * .93 * ATTENUATION + (LIGHT_IS_DIRECTIONAL ? .044 : .0));
}
