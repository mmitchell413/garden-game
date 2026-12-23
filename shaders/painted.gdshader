shader_type spatial;
// Close-up garden kit. Brush coordinates follow the unanimated model, even
// when the arms stretch, the head turns or the camera moves around a prop.
#include "wind.gdshaderinc"
#include "season.gdshaderinc"

uniform vec3 tint : source_color = vec3(1.0);
uniform int finish : hint_enum("Wool", "Felt", "Hair", "Skin", "Leather", "Tin", "Tool", "Wicker", "Bark", "Masonry", "Slate", "Joinery", "Gourd", "Wildlife", "Botanical", "Picket") = 0;
global uniform float bloom;
// 1 coat hem, 2 pennant, 3 high branches, 4 woodland flowers. Keep seams and roots fixed.
instance uniform float flutter = 0.0;
instance uniform float sheltered = 0.0;

const int WOOL = 0;
const int FELT = 1;
const int HAIR = 2;
const int SKIN = 3;
const int LEATHER = 4;
const int TIN = 5;
const int TOOL = 6;
const int WICKER = 7;
const int BARK = 8;
const int MASONRY = 9;
const int SLATE = 10;
const int JOINERY = 11;
const int GOURD = 12;
const int WILDLIFE = 13;
const int BOTANICAL = 14;
const int PICKET = 15;
varying vec3 local;
varying vec3 axis;
varying float metal;

void vertex() {
	local = VERTEX;
	axis = NORMAL;
	if (flutter > 0.5) {
		float gust = wind_at(MODEL_MATRIX[3].xz, TIME);
		if (flutter > 3.5) {
			float bud = fract(dot(MODEL_MATRIX[3].xz, vec2(7.31, 3.17)));
			VERTEX.xz += vec2(0.8, 0.55) * gust * local.y * 0.14;
			VERTEX *= smoothstep(bud * 0.91, bud * 0.91 + 0.09, bloom);
		} else if (flutter > 2.5) {
			VERTEX.xz += vec2(0.008, 0.006) * gust * smoothstep(0.28, 0.86, local.y);
		} else if (flutter > 1.5) {
			VERTEX.z += smoothstep(0.05, 0.51, local.x) * (0.072 * gust + 0.026 * wind_strength * sin(TIME * 3.8 - local.x * 8.0));
		} else {
			VERTEX.xz += vec2(0.011, 0.007) * (1.0 - UV.y) * gust * (1.0 - smoothstep(0.26, 0.42, local.y));
		}
	}
}

// Stagger broad washes and finer broken strokes. Fade small marks before
// they become subpixel in the character picker or on a distant neighbour.
float daubs(vec2 uv) {
	float fade = 1.0 - smoothstep(0.25, 1.0, length(fwidth(uv)));
	return (smoothstep(0.12, 0.88, value_noise(uv)) - 0.5) * fade;
}

#include "model_light.gdshaderinc"

#include "markings.gdshaderinc"

void fragment() {
	garden_position = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	metal = 0.0;
	vec3 base = COLOR.rgb * garden_pigment(tint);
	if ((finish == WILDLIFE || finish == SKIN) && UV.x > 0.5) {
		base = markings(base, local, UV);
	}
	vec3 n = normalize(axis);
	vec2 p = vec2(local.x + 0.68 * local.z, local.y - 0.42 * local.z);
	float wash = daubs(p * 12.0);
	vec2 brush = p;
	vec3 warm = vec3(1.0, 0.77, 0.48);
	float edge = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
	float lightness = 0.068;
	if (finish == BOTANICAL) {
		// Let thin petals and leaves catch sky light without cloth grain.
		vec3 up = VIEW_MATRIX[1].xyz;
		float sky = smoothstep(-0.8, 0.66, dot(NORMAL, up));
		base *= mix(vec3(0.74, 0.78, 0.83), vec3(1.02, 1.01, 0.95), sky);
		base += warm * (0.048 * edge + 0.024 * sky);
		NORMAL = normalize(mix(NORMAL, up, 0.19));
		lightness = 0.045;
	} else if (finish == WILDLIFE) {
		// Keep tiny eye glints and the markings on wings distinct in shade.
		float sky = dot(NORMAL, VIEW_MATRIX[1].xyz);
		float pigment = smoothstep(0.15, 0.46, max(base.r, max(base.g, base.b)));
		base *= mix(vec3(0.78, 0.73, 0.83), vec3(1.02, 1.01, 0.97), smoothstep(-0.77, 0.64, sky));
		base += warm * pigment * (0.025 * edge + 0.019 * smoothstep(0.45, 0.92, sky));
		lightness = 0.03;
	} else if (finish == HAIR) {
		// Let adjacent locks share a rounded mass. Pull the strokes down
		// towards the chin, then out to the sides across the moustache.
		float jaw = smoothstep(0.01, 0.10, -local.y);
		float curl = local.x * (1.0 + 1.85 * jaw * abs(local.y));
		brush = vec2(curl + 0.26 * local.z + 0.012 * sin(local.y * 30.0), local.y);
		float lip = smoothstep(-0.067, -0.006, local.y) * (1.0 - smoothstep(-0.228, -0.188, local.z));
		brush = mix(brush, vec2(local.y + 0.23 * abs(local.x), local.x), lip);
		vec3 round_n = normalize(vec3(local.x * 4.0, local.y * 2.7, local.z * 3.0 - 0.1));
		vec3 rounded = (VIEW_MATRIX * MODEL_MATRIX * vec4(round_n, 0.0)).xyz;
		NORMAL = normalize(mix(NORMAL, normalize(rounded), 0.34));
		base *= mix(vec3(0.91, 0.86, 0.81), vec3(1.04, 1.015, 0.99), smoothstep(-0.76, 0.35, n.y));
		// Glaze in the contact shadow just below the swept moustache.
		float chin = length((local.xy - vec2(0.0, -0.045)) * vec2(6.8, 21.0));
		float contact = (1.0 - smoothstep(0.2, 1.2, chin)) * smoothstep(-0.28, -0.236, local.z);
		base *= 1.0 - 0.28 * contact;
		base *= vec3(0.91, 0.89, 0.82);
		brush.y *= 0.52;
		lightness = 0.104;
	} else if (finish == GOURD) {
		// Carry warm vertical scuffs down the lobes and glaze the base.
		brush = vec2(local.x + 0.78 * local.z, local.y * 0.31);
		float stripe = daubs(brush * vec2(9.0, 2.8));
		base *= mix(vec3(0.68, 0.52, 0.64), vec3(1.0), smoothstep(0.02, 0.75, local.y));
		base += vec3(0.084, 0.052, 0.008) * stripe;
		lightness = 0.052;
	} else if (finish == FELT) {
		brush = vec2(local.y + 0.2 * local.x - 0.28 * local.z, local.x - 0.6 * local.z);
		lightness = 0.105;
		base += warm * (0.038 + 0.021 * smoothstep(0.18, 0.73, local.y));
		base *= mix(vec3(0.9, 0.81, 0.86), vec3(0.87, 1.21, 1.13), smoothstep(0.16, 0.78, local.y));
		// Worn band and a thin, lighter turn of the rolled hem.
		base += warm * (0.042 * smoothstep(0.36, 0.83, n.y) + 0.025 * edge);
	} else if (finish == SKIN) {
		lightness = 0.032;
		base *= vec3(0.96, 0.95, 0.91);
		// Under the brim and around the bulb of the nose.
		float brim = smoothstep(0.004, 0.145, local.y + 0.15 * local.x - 0.24 * local.x * local.x);
		base *= mix(vec3(1.0), vec3(0.76, 0.69, 0.74), brim);
		base *= 0.91 + 0.14 * smoothstep(-0.6, 0.7, n.y);
		base += warm * 0.065 * smoothstep(0.22, 0.86, n.y) * (1.0 - smoothstep(-0.26, -0.225, local.z));
	} else if (finish == LEATHER) {
		brush = vec2(p.y - p.x * 0.36, p.x);
		base = mix(base, vec3(0.61, 0.42, 0.29), 0.10);
		base *= 0.86 + 0.19 * smoothstep(-0.49, 0.66, n.y);
		base += warm * smoothstep(0.2, 0.85, n.y) * 0.059;
		float polish = smoothstep(0.19, 0.76, n.y + wash * 0.23);
		base *= 0.94 + 0.08 * polish + 0.13 * daubs(brush * 46.0);
		base += vec3(0.042, 0.024, 0.012) * edge * polish;
		lightness = 0.118;
	} else if (finish == TIN || (finish == TOOL && COLOR.b > COLOR.r)) {
		// Broad reflections follow the view. Keep oxidation on the metal itself.
		vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
		float patina = daubs(p * 43.0) + 0.58 * daubs(p * 123.0);
		float sky = smoothstep(-0.36, 0.42, ray.y + patina * 0.16);
		float band = smoothstep(0.69, 0.98, dot(ray, vec3(-0.62, 0.26, 0.74)));
		metal = 0.86 + patina * 0.24;
		base *= mix(vec3(0.65, 0.565, 0.493), vec3(0.93, 0.99, 1.05), sky);
		base *= 0.99 + 0.113 * patina;
		base += vec3(0.13, 0.14, 0.16) * (band + edge * 0.82);
		lightness = 0.127;
	} else if (finish == TOOL) {
		// Draw the grain along the shaft and catch the turned edges.
		brush = vec2(local.x + 0.65 * local.y, local.z * 0.25);
		brush.x += 0.003 * sin(17.0 * local.z);
		base += warm * (0.034 * edge + 0.026 * abs(n.z));
		lightness = 0.125;
	} else if (finish == WOOL) {
		brush = vec2(p.x + 0.009 * sin(p.y * 36.0), p.y * 0.66);
		base *= 0.92 + 0.13 * smoothstep(-0.65, 0.6, n.y);
		base += warm * (0.014 * edge + 0.014 * smoothstep(0.15, 0.83, n.y));
		lightness = 0.115;
	} else if (finish == MASONRY) {
		wash = daubs(p * 2.7);
		float mineral = daubs(p * 11.5 + wash) + 0.44 * daubs(p * 39.0);
		float damp = 1.0 - smoothstep(0.0, 0.62, local.y + 0.24 * wash);
		base *= mix(vec3(1.0), vec3(0.84, 0.85, 0.73), damp);
		base *= 0.995 + 0.078 * mineral;
		base += vec3(0.03, 0.024, 0.017) * smoothstep(0.28, 0.59, mineral);
		base *= mix(vec3(0.80, 0.76, 0.83), vec3(0.98, 0.97, 0.96), smoothstep(-0.65, 0.48, n.y));
		base += warm * 0.031 * smoothstep(0.23, 0.81, n.y);
		brush = vec2(p.y + p.x * 0.14, p.x) * 0.28;
		lightness = 0.128;
	} else if (finish == SLATE) {
		wash = daubs(local.xz * 2.1);
		float flake = daubs(local.xz * vec2(5.0, 15.0) + wash);
		base *= 0.972 + 0.081 * flake + 0.095 * wash;
		base += vec3(0.028, 0.029, 0.042) * smoothstep(0.12, 0.48, flake);
		base *= vec3(0.93, 0.96, 0.93) * (0.87 + 0.15 * smoothstep(-0.2, 0.68, n.y));
		base += warm * 0.045 * smoothstep(0.44, 0.96, n.y);
		brush = vec2(local.x + 0.24 * local.z, local.z + 0.36 * local.y) * 0.26;
		lightness = 0.106;
	} else if (finish == JOINERY || finish == PICKET) {
		wash = daubs(p * 4.0);
		base *= mix(vec3(0.86, 0.77, 0.79), vec3(1.0, 0.99, 0.98), smoothstep(-0.71, 0.39, n.y));
		base += warm * 0.044 * smoothstep(0.26, 0.91, n.y);
		// Broken grain follows the broad face and softens at a turn.
		brush = vec2(p.y + 0.008 * sin(p.x * 6.0), p.x * 0.13);
		if (finish == PICKET) {
			// Seed each board from its placement so neighbouring posts differ.
			float seed = hash21(floor(MODEL_MATRIX[3].xz * 17.0));
			brush = vec2(p.x + 0.008 * sin(p.y * 9.0 + seed * 6.28) + seed, p.y * 0.18);
			vec2 knot = local.xy - vec2((seed - 0.5) * 0.15, seed * 0.58 - 0.39);
			float ring = length(knot * vec2(32.0, 18.0));
			float curl = (1.0 - smoothstep(0.45, 2.2, ring)) * smoothstep(0.34, 0.61, seed);
			brush.x -= knot.x * curl * 0.63;
			base *= 1.0 - curl * (0.12 + 0.071 * cos(ring * 8.0));
			float fibre = daubs(brush * vec2(24.0, 7.0));
			base *= 0.97 + fibre * 0.112 + 0.055 * seed;
			base += warm * 0.041 * smoothstep(0.26, 0.53, local.y + fibre * 0.08);
		}
		lightness = finish == PICKET ? 0.131 : 0.093;
	} else if (finish == BARK) {
		// Grain runs up the trunk. Fade into the shade under the crown.
		brush = vec2(local.x + 0.58 * local.z + 0.012 * sin(local.y * 21.0), local.y * 0.43);
		base *= 1.02 - 0.17 * smoothstep(0.24, 0.64, local.y);
		base += warm * (0.024 * edge + 0.018 * smoothstep(0.25, 0.8, n.y));
		lightness = 0.105;
	} else if (finish == WICKER) {
		brush = vec2(local.y, p.x * 0.6);
		base *= 0.97 + 0.09 * n.y;
		base += warm * 0.022 * edge;
		lightness = 0.084;
	} else {
		brush = vec2(p.x + 0.27 * p.y, p.y);
		base += warm * (0.018 + 0.028 * smoothstep(0.1, 0.89, n.y));
	}
	brush.x += wash * 0.019;
	// Reserve directional grain for wood, wicker and locks of hair.
	bool grain = finish == PICKET || finish == JOINERY || finish == BARK || finish == WICKER || finish == HAIR;
	float stroke = grain ? daubs(brush * vec2(64.0, 21.0)) : 0.0;
	bool fabric = finish == WOOL || finish == FELT;
	float tooth = fabric ? daubs(p * 143.0 + 8.0) + 0.48 * daubs(p * 67.0) : 0.0;
	if (fabric) {
		base *= 0.984 + 0.045 * tooth;
		base += vec3(0.047, 0.039, 0.026) * edge * (0.78 + tooth * 0.34);
	}
	lightness *= grain ? 0.62 : 0.39;
	base *= 1.0 + lightness * (wash + 0.6 * stroke + 0.72 * tooth);
	base += warm * lightness * (0.19 * stroke + 0.2 * wash);
	vec3 up = VIEW_MATRIX[1].xyz;
	float cover = snow_on(dot(NORMAL, up), wash + 0.5 + stroke * 0.21) * (1.0 - sheltered);
	vec3 powder = mix(vec3(0.54, 0.59, 0.76), vec3(0.94, 0.92, 0.90), cover * 0.9 + wash * 0.18 + tooth * 0.06);
	ALBEDO = mix(base * (1.0 - wet_ground * 0.12 * (1.0 - sheltered)), powder, cover);
	ALBEDO = garden_albedo(ALBEDO);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sunlight = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? garden_sun(LIGHT, INV_VIEW_MATRIX, TIME) : 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * model_light(NORMAL, LIGHT, VIEW, VIEW_MATRIX[1].xyz,
		sunlight, LIGHT_IS_DIRECTIONAL, 0.36);
	if (finish == BOTANICAL || finish == JOINERY || finish == PICKET || finish == MASONRY || finish == SLATE) {
		float face = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
		float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float soft = max(dot(reflect(-LIGHT, NORMAL), VIEW), 0.0);
		float sheen = finish == BOTANICAL ? 0.105 * rim * rim : 0.046 * pow(soft, 4.0);
		SPECULAR_LIGHT += LIGHT_COLOR / PI * vec3(1.0, 0.83, 0.59) * (sheen * face * sunlight);
	} else if (finish == LEATHER || finish == WOOL || finish == FELT) {
		// A broad reflection on worn leather, grazing light on the nap of cloth.
		float facing = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
		float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float gloss = max(0.0, dot(reflect(-LIGHT, NORMAL), VIEW));
		float response = finish == LEATHER ? 0.064 * pow(gloss, 7.0) : 0.072 * rim * rim;
		SPECULAR_LIGHT += LIGHT_COLOR / PI * vec3(1.0, 0.78, 0.53) * (response * facing * sunlight);
	} else if (metal > 0.0) {
		float glint = max(0.0, dot(reflect(-LIGHT, NORMAL), VIEW));
		float sheen = 0.22 * pow(glint, 8.0) + 0.36 * pow(glint, 39.0);
		SPECULAR_LIGHT += LIGHT_COLOR / PI * (metal * sheen * sunlight);
	}
}
