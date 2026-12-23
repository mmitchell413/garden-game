shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// Netting and cloth over a bed. UVs are in units, so the weave is the same on every bed.
#include "noise.gdshaderinc"
#include "season.gdshaderinc"

uniform vec4 color : source_color = vec4(0.95, 0.95, 0.92, 0.5);
uniform bool glass = false;
uniform bool is_net = true;
uniform float mesh_size = 0.16;

uniform float bay = 3.2;
uniform float eave = 1.87;

varying float height;

void vertex() {
	height = VERTEX.y;
}

#include "model_light.gdshaderinc"

void fragment() {
	garden_position = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float wash = value_noise(UV * 3.0);
	float grain = pigment_noise(UV * vec2(38.0, 12.0) + wash);
	vec3 dye = garden_pigment(color.rgb);
	vec3 pigment = dye * (0.9 + 0.13 * wash + 0.074 * grain);
	float cover = color.a;
	if (glass) {
		// Broken, sky-coloured brush marks and a pooling of teal along the rails.
		float diagonal = UV.x * 2.3 - UV.y * 1.7 + 0.48 * wash;
		float shine = smoothstep(0.42, 1.0, sin(diagonal)) * (0.25 + 0.42 * grain);
		float glint = 1.0 - smoothstep(0.014, 0.062, abs(sin(diagonal) - 0.69));
		shine += 0.18 * glint * smoothstep(0.29, 0.69, grain);
		float rim = 1.0 - smoothstep(0.03, 0.21, min(abs(UV.y - eave), abs(UV.y - 0.5 * eave)));
		pigment = mix(pigment, vec3(0.96, 0.99, 0.85), shine);
		pigment *= 1.0 - 0.27 * rim;
		cover *= 0.75 + 0.5 * shine + 0.37 * rim;
	} else {
		// Stop at the tension rail so the cloth never shows through the timber.
		if (height < 0.73) {
			discard;
		}
		float roll = value_noise(UV * vec2(5.2, 0.47));
		pigment *= 0.78 + 0.29 * roll;
		cover *= 0.89 + 0.15 * roll;
		if (is_net) {
			// A little uneven tension in the two sets of woven threads.
			vec2 weave = vec2(UV.x + UV.y, UV.x - UV.y) / mesh_size;
			weave += 0.24 * vec2(wash, roll) + 0.022 * sin(weave.yx * 3.14);
			vec2 blur = fwidth(weave);
			vec2 dist = abs(fract(weave + 0.5) - 0.5);
			vec2 thread = 1.0 - smoothstep(vec2(0.035) - 0.55 * blur, vec2(0.145) + 0.55 * blur, dist);
			float detail = 1.0 - smoothstep(0.2, 0.64, max(blur.x, blur.y));
			cover *= mix(0.32, max(thread.x, thread.y), detail);
			pigment *= 0.91 + 0.2 * thread.x * detail;
		}
		// Bound selvedge over each cane, with a fine line of running stitches.
		float seam = abs(fract(UV.x / bay + 0.5) - 0.5) * bay;
		float d = min(seam, height - 0.73);
		float aa = max(0.002, fwidth(UV.x));
		float band = 1.0 - smoothstep(0.048 - aa, 0.061 + aa, d + 0.006 * (grain - 0.5));
		float stitches = (1.0 - smoothstep(0.002, 0.005 + aa, abs(d - 0.038)))
			* smoothstep(-0.45, 0.35, sin((seam < height - 0.73 ? UV.y : UV.x) * 125.0)) * (1.0 - smoothstep(0.004, 0.025, fwidth(UV.y)));
		vec3 binding = mix(dye, vec3(0.84, 0.59, 0.29), 0.16) * (0.69 + 0.26 * grain + 0.14 * wash);
		binding *= 1.0 - 0.27 * smoothstep(0.02, 0.056, d);
		pigment = mix(pigment, binding + stitches * vec3(0.37, 0.23, 0.09), band);
		cover = mix(cover, 0.83, band);
	}
	vec3 world_normal = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	ALBEDO = garden_albedo(mix(pigment, SNOW, snow_on(abs(world_normal.y), 0.3)));
	ALPHA = cover * (1.0 - planning * 0.75);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sunlight = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? garden_sun(LIGHT, INV_VIEW_MATRIX, TIME) : 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * model_light(NORMAL, LIGHT, VIEW, VIEW_MATRIX[1].xyz,
		sunlight, LIGHT_IS_DIRECTIONAL, 0.16);
}
