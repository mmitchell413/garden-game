shader_type spatial;
render_mode cull_disabled;
#include "wind.gdshaderinc"
#include "season.gdshaderinc"

varying vec3 local;

void vertex() {
	local = VERTEX;
	float hem = smoothstep(-0.45, 0.86, UV.y);
	VERTEX.z += hem * wind_at(MODEL_MATRIX[3].xz + vec2(local.x, 0.0), TIME) * 0.046;
}

#include "model_light.gdshaderinc"

void fragment() {
	garden_position = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Follow the fabric from the roof over the rolled front and down the valance.
	vec2 cloth = vec2(local.x, local.z - local.y);
	float wash = value_noise(cloth * 4.7) - 0.5;
	float grain = value_noise(cloth * vec2(38.0, 19.0)) - 0.5;
	float detail = 1.0 - smoothstep(0.002, 0.012, length(fwidth(cloth)));
	float tooth = detail * (pigment_noise(cloth * 156.0) - 0.5);
	vec3 base = COLOR.rgb * (0.915 + 0.09 * wash + 0.039 * grain + 0.053 * tooth);

	// The binding follows an ellipse on the scallop and continues into the seam.
	float x = abs(2.0 * UV.x - 1.0);
	float border = 1.0 - length(vec2(0.97 * x, max(0.0, UV.y)));
	float seam = (1.0 - x) * 2.55 + 0.038;
	float edge = mix(seam, border, smoothstep(-0.38, 0.26, UV.y)) + 0.009 * grain + 0.006 * tooth;
	float blur = 0.014 + min(0.035, fwidth(edge));
	vec3 ochre = mix(vec3(0.66, 0.39, 0.13), vec3(0.98, 0.735, 0.32),
		smoothstep(0.0, 0.067, edge));
	ochre *= 1.0 + 0.12 * wash + 0.09 * grain;
	float band = 1.0 - smoothstep(0.119 - blur, 0.119 + blur, edge);
	base *= 0.86 + 0.14 * smoothstep(0.11, 0.21, edge);
	base = mix(base, ochre, band);

	// Short dashes run round the inside of the hem. Fade before they alias.
	float arc = atan(max(0.001, UV.y), 0.97 * (2.0 * UV.x - 1.0));
	// A row of embroidered daisies across the hanging scallops.
	vec2 q = vec2((UV.x - 0.5) * 2.55, UV.y - 0.29);
	float theta = atan(q.y, q.x + 0.00001);
	float r = length(q);
	float aa = clamp(fwidth(r) * 0.62, 0.004, 0.09);
	float petal = r - 0.218 - 0.064 * cos(6.0 * theta);
	float motif = 1.0 - smoothstep(-aa, aa, petal);
	float pollen = 1.0 - smoothstep(0.075 - aa, 0.075 + aa, r);
	vec3 thread = mix(vec3(1.0, 0.898, 0.667), vec3(0.73, 0.324, 0.13), smoothstep(0.53, 0.76, min(COLOR.r, COLOR.g)));
	base = mix(base, mix(thread, vec3(1.0, 0.646, 0.15), pollen), motif * 0.89);
	// Follow the warp and weft over the curved hem and into the embroidery.
	vec2 threads = cloth * vec2(362.0, 407.0) + 0.8 * grain;
	float weave = sin(threads.x) * sin(threads.y);
	float weave_fade = 1.0 - smoothstep(0.78, 2.65, length(fwidth(threads)));
	float piping = 1.0 - smoothstep(0.004, 0.012 + blur, abs(edge - 0.089));
	base *= 1.0 - 0.16 * piping * (1.0 - smoothstep(0.02, 0.05, blur));
	float faded = smoothstep(0.32, 0.87, dot(NORMAL, VIEW_MATRIX[1].xyz));
	base = mix(base, vec3(0.93, 0.76, 0.5), faded * (0.074 + 0.08 * grain));
	base *= 1.0 + 0.089 * weave * weave_fade + 0.041 * grain;
	float stitch = smoothstep(-0.26, 0.22, sin(arc * 32.0 + grain)) * smoothstep(0.01, 0.12, UV.y)
		* (1.0 - smoothstep(0.012, 0.044, abs(border - 0.206))) * (1.0 - smoothstep(0.04, 0.14, fwidth(border)));
	base = mix(base, vec3(1.0, 0.83, 0.52), 0.84 * stitch);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
		base *= vec3(0.78, 0.72, 0.76);
	}
	ALBEDO = mix(base * (1.0 - wet_ground * 0.12), SNOW,
		snow_on(dot(NORMAL, VIEW_MATRIX[1].xyz), wash + 0.5));
	ALBEDO = garden_albedo(ALBEDO);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sunlight = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? garden_sun(LIGHT, INV_VIEW_MATRIX, TIME) : 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * model_light(NORMAL, LIGHT, VIEW, VIEW_MATRIX[1].xyz,
		sunlight, LIGHT_IS_DIRECTIONAL, 0.20);
}
