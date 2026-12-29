shader_type spatial;
// Limewash, oiled boards and woven wool share the room's bounced light.
#include "noise.gdshaderinc"

uniform sampler2D contacts : filter_linear, repeat_disable;
uniform float night;
uniform bool clapboard;
uniform bool alpine;
uniform vec3 pigment : source_color;
uniform int finish = 0; // 0 plaster, 1 timber, 2 wool, 3 floor, 4 a floor laid over the boards
// Wallpaper: the sheet on the wall, and the roll that comes down over it. See interior.gd.
uniform int facing; // The way the wall faces, in quarter turns.
uniform bool under_is_paper;
uniform bool over_is_paper;
uniform float rolled : hint_range(0., 1.);
uniform sampler2D under_sheet : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D over_sheet : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 under_line : source_color;
uniform vec3 over_line : source_color;
uniform vec3 under_boards : source_color;
uniform vec3 over_boards : source_color;
const float RAIL = .925;
const float BEAM = 3.015;
instance uniform vec3 room_origin;
instance uniform vec3 grain_axis = vec3(1.,0.,0.);
instance uniform vec3 panel_size;
varying vec3 room;
varying vec3 local;
varying vec3 n;

void vertex() {
	room = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz - room_origin;
	local = VERTEX;
	n = NORMAL;
}

// Counted from left to right, and so that the pattern meets itself in every corner.
float along_wall(vec3 at) {
	if (facing == 0) return at.x;
	if (facing == 1) return 1. - at.z;
	if (facing == 2) return -at.x;
	return at.z + 1.;
}

// How much of a pixel this wide a line from one height to another covers.
float printed(float at, float from, float to, float pixel) {
	return max(0., min(to, at + pixel * .5) - max(from, at - pixel * .5)) / pixel;
}

// Two printed lines along each edge, and the hair-thin joint between two strips.
vec3 trimmed(vec3 sheet, vec3 line, float along, float high) {
	float from_edge = min(high - .94, 3. - high);
	float pixel = max(fwidth(high), .002);
	float bands = printed(from_edge, .019, .049, pixel) + printed(from_edge, .061, .07, pixel);
	sheet = mix(sheet, line, .85 * bands);
	float joint = abs(fract(along) - .5) * 2.;
	return sheet * (1. - .1 * smoothstep(.994,.999,joint)) * (1. + .05 * smoothstep(.982,.992,joint) * smoothstep(.998,.993,joint));
}

void fragment() {
	// Braided rugs carry their colors on the mesh.
	vec3 tone = pigment * COLOR.rgb;
	vec3 norm = normalize(n);
	float across = abs(norm.x) > 0.6 ? room.z : room.x;
	vec2 wall = vec2(across, room.y);
	vec2 plane = abs(norm.y) > 0.6 ? room.xz : wall;
	float mottling = value_noise(plane * 4.1) - .5;
	float fine = value_noise(plane * 37.0) - .5;
	if (finish == 0) {
		tone *= 1.0 + .078 * mottling + .033 * fine;
		if (clapboard || alpine) {
			float board = room.y * 3.62;
			float join = fract(board);
			tone *= .9 + .12 * hash21(vec2(floor(board),1.));
			tone *= .72 + .28 * smoothstep(.0,.08,join);
			tone *= 1. + .15 * smoothstep(.9,.99,join);
			if (alpine) {
				float grain = value_noise(wall * vec2(1.7,47.) + .52 * mottling);
				tone *= vec3(.53,.37,.265) * (.87 + .23 * grain);
			}
		}
		// Paper goes over plaster and boards alike.
		float along = along_wall(room);
		vec2 on_sheet = vec2(along * .5, clamp((BEAM - room.y) / (BEAM - RAIL), .007, .993));
		vec3 under = trimmed(texture(under_sheet, on_sheet).rgb, under_line, along, room.y);
		vec3 over = trimmed(texture(over_sheet, on_sheet).rgb, over_line, along, room.y);
		float worn = 1. + .05 * mottling + .02 * fine;
		vec3 paint = vec3(.35,.53,.47) * tone;
		if (under_is_paper) {
			tone = under * worn;
			paint = under_boards;
		}
		if (over_is_paper && rolled > .0 && room.y > .85) {
			// Up to the edge it hangs flat. Below that is the rest of the roll, and its shadow.
			float low = mix(BEAM, RAIL, rolled);
			float thick = mix(.17,.08,rolled) * smoothstep(1.,.97,rolled);
			float around = (low - room.y) / max(thick,.001);
			if (around < 0.) {
				tone = over * worn;
			} else if (around < 1.) {
				float bulge = sqrt(1. - pow(around * 2. - 1.,2.));
				tone = mix(over_line, vec3(.87,.78,.62), .8) * mix(.5,1.08,bulge) * mix(1.1,.72,around);
				tone *= 1. + .06 * fine;
			} else if (thick > .001) {
				tone *= mix(vec3(.6,.52,.58),vec3(1.),smoothstep(1.,2.1,around));
			}
		}
		if (over_is_paper) {
			paint = mix(paint, over_boards, smoothstep(.3,.6,rolled));
		}
		// Painted tongue-and-groove below the chair rail.
		if (room.y < .85 && abs(norm.y) < .5) {
			float plank = across * 3.44;
			float joint = abs(fract(plank) - .5);
			tone = paint * (.91 + .16 * hash21(vec2(floor(plank),0.)));
			// Joints finer than a pixel would break into dots.
			float seen = min(.05 / max(fwidth(across) * 3.44,.001),1.);
			tone *= 1.0 - .37 * seen * smoothstep(.457,.49,joint);
			tone *= 1.0 + .15 * seen * smoothstep(.41,.46,joint);
		}
	} else if (finish == 4) {
		// New floors are laid from the bed towards the door. Where there is none, the boards show.
		vec2 on_sheet = room.xz / vec2(4.,3.);
		float laid = rolled * 1.04 - (room.z + 3.) / 6. - .006 * value_noise(vec2(room.x * 3., 1.));
		bool is_over = over_is_paper && laid > 0.;
		if (!is_over && !under_is_paper) discard;
		vec3 under = texture(under_sheet, on_sheet).rgb;
		vec3 over = texture(over_sheet, on_sheet).rgb;
		tone = is_over ? over : under;
		if (over_is_paper && rolled > 0. && rolled < 1.) {
			tone *= is_over ? mix(1.25, 1., smoothstep(.0,.008,laid)) : mix(.5, 1., smoothstep(.0,.02,-laid));
		}
		// The pattern comes back every few steps, so wear and shade go their own way.
		tone *= 1. + .13 * mottling + .1 * (value_noise(room.xz * .9 + 7.) - .5);
	} else if (finish == 1 || finish == 3) {
		float lengthwise = dot(room, grain_axis);
		float widthwise = dot(room, vec3(1.) - grain_axis);
		vec2 wood = vec2(lengthwise * .93, widthwise * 8.0);
		wood.y += .63 * value_noise(wood * vec2(.84,.41)) + .12 * sin(lengthwise * 4.);
		float grain = value_noise(wood * vec2(.8,3.1)) - .5;
		float fibre = value_noise(wood * vec2(3.,14.)) - .5;
		tone *= 1. + .22 * grain + .09 * fibre + .08 * mottling;
		if (finish == 3) {
			float seam = abs(local.x) / .25;
			tone *= 1. - .39 * smoothstep(.953,1.,seam);
			tone *= 1. + .065 * smoothstep(.90,.958,seam);
		} else {
			vec3 d = max(panel_size * .5 - abs(local),vec3(0.));
			float edge = min(max(d.x,d.y), min(max(d.y,d.z),max(d.z,d.x)));
			tone *= 1. + .18 * (1. - smoothstep(.0,.022,edge));
		}
	} else {
		vec2 warp = plane * 295.;
		float weave = sin(warp.x) * cos(warp.y);
		float lod = 1. - smoothstep(1.,3.5,length(fwidth(warp)));
		tone *= 1. + .065 * weave * lod + .14 * fine + .06 * mottling;
	}
	vec2 to_wall = vec2(4.,3.) - abs(room.xz);
	float distance_in = min(to_wall.x, to_wall.y);
	float corner = abs(norm.y) > .65 ? distance_in : (abs(norm.x) > .6 ? to_wall.y : to_wall.x);
	float occlusion = smoothstep(-.12,.65,corner);
	if (abs(norm.y) < .65) {
		occlusion *= smoothstep(-.14,.43,min(room.y,3.25-room.y));
	}
	tone *= mix(vec3(.56,.48,.49),vec3(1.),occlusion);
	tone *= mix(.72,1.,smoothstep(-.65,.75,norm.y));
	if (room.y < .08 && norm.y > .5) {
		float shade = texture(contacts, room.xz / vec2(8.,6.) + .5).r;
		tone *= mix(vec3(1.), vec3(.49,.43,.43), shade);
	}
	ALBEDO = tone * mix(vec3(1.), vec3(.78,.67,.61),night);
	ROUGHNESS = 1.;
	SPECULAR = 0.;
}

void light() {
	float diff = dot(NORMAL, LIGHT);
	float rim = pow(1.0 - max(0.,dot(NORMAL,VIEW)), 3.);
	float wrap = smoothstep(-.36,1.,diff);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * (wrap * (.91 + .26 * rim) * ATTENUATION + (LIGHT_IS_DIRECTIONAL ? .044 : .0));
}
