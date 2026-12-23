shader_type spatial;
// Limewash, oiled boards and woven wool share the room's bounced light.
#include "noise.gdshaderinc"

uniform sampler2D contacts : filter_linear, repeat_disable;
uniform float night;
uniform bool clapboard;
uniform bool alpine;
uniform vec3 pigment : source_color;
uniform int finish = 0; // 0 plaster, 1 timber, 2 wool, 3 floor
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

void fragment() {
	vec3 tone = pigment;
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
		// Painted tongue-and-groove below the chair rail.
		if (room.y < .85 && abs(norm.y) < .5) {
			float plank = across * 3.44;
			float joint = abs(fract(plank) - .5);
			tone *= vec3(.35,.53,.47) * (.91 + .16 * hash21(vec2(floor(plank),0.)));
			tone *= 1.0 - .37 * smoothstep(.457,.49,joint);
			tone *= 1.0 + .15 * smoothstep(.41,.46,joint);
		}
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
		// A staggered line of blanket stitches around the round wool rugs.
		if (finish == 2 && panel_size == vec3(1.)) {
			float edge = length(local.xz);
			float angle = atan(local.z,local.x);
			float stitch = smoothstep(.15,.56,cos(angle * 104. + edge * 34.));
			float band = 1. - smoothstep(.006,.011,abs(edge - 1.048));
			tone = mix(tone,vec3(.86,.63,.31),band * stitch * .66);
		}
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
