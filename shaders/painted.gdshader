shader_type spatial;
// Close-up garden kit. Brush coordinates follow the unanimated model, even
// when the arms stretch, the head turns or the camera moves around a prop.
#include "wind.gdshaderinc"
#include "season.gdshaderinc"

uniform vec3 tint : source_color = vec3(1.0);
// Cloth takes this color wherever UV2.x is above a half.
uniform vec3 trim : source_color = vec3(1.0);
uniform int finish : hint_enum("Wool", "Felt", "Hair", "Skin", "Leather", "Tin", "Tool", "Wicker", "Bark", "Masonry", "Slate", "Joinery", "Gourd", "Wildlife", "Botanical", "Picket", "Clay", "Cotton") = 0;
global uniform float bloom;
// 1 coat hem, 2 pennant, 3 high branches, 4 woodland flowers. Keep seams and roots fixed.
instance uniform float flutter = 0.0;
instance uniform float lily_pad = 0.0;
instance uniform float bank_stone = 0.0;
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
const int CLAY = 16;
const int COTTON = 17;
varying vec3 local;
varying vec3 axis;
varying float metal;

#include "wildlife_motion.gdshaderinc"

void vertex() {
	local = VERTEX;
	axis = NORMAL;
	if (finish == WILDLIFE) {
		pose_animal(VERTEX, NORMAL, UV.x);
	}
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

#include "timber.gdshaderinc"
#include "model_light.gdshaderinc"

#include "markings.gdshaderinc"

void fragment() {
	garden_position = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	metal = 0.0;
	vec3 dye = tint;
	if (finish == WOOL || finish == COTTON) {
		float soft = max(fwidth(UV2.x), 0.02);
		dye = mix(tint, trim, smoothstep(0.5 - soft, 0.5 + soft, UV2.x));
	}
	vec3 base = COLOR.rgb * garden_pigment(dye);
	if (finish == WILDLIFE && UV.x > 75.5) {
		base = russet(COLOR.rgb, UV, UV2);
	} else if (finish == WILDLIFE && UV.x > 73.5) {
		base = starry_shell(COLOR.rgb, UV, UV2);
	} else if (finish == WILDLIFE && UV.x > 69.5) {
		base = golden(COLOR.rgb, UV, UV2);
	} else if (finish == WILDLIFE && UV.x > 59.5) {
		base = tuxedo(COLOR.rgb, UV, UV2);
	} else if ((finish == WILDLIFE || finish == SKIN) && UV.x > 0.5) {
		base = markings(base, local, UV);
	}
	if (finish == PICKET || finish == BARK || finish == TOOL || (finish == JOINERY && (UV.x < 52.5 || UV.x > 57.5))) {
		base = oak_tone(base);
	} else if (finish == MASONRY || (finish == JOINERY && UV.x < 53.5)) {
		// Log walls share this finish with the stone ones.
		base = oak_tone(stone_tone(base));
	} else if (finish == SLATE && (UV.x < 43.0 || UV.x > 45.0)) {
		// Eaves and ridge boards around the tiles.
		base = oak_tone(base);
	}
	vec3 n = normalize(axis);
	vec2 p = vec2(local.x + 0.68 * local.z, local.y - 0.42 * local.z);
	float wash = daubs(p * 12.0);
	vec2 brush = p;
	vec3 warm = vec3(1.0, 0.77, 0.48);
	float edge = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
	float lightness = 0.068;
	// The mill, walkway and well share one mesh per assembly. Each board
	// carries its own grain direction, even on the revolving wheel.
	bool fitted = finish == JOINERY && UV.x > 51.5 && UV.x < 57.5;
	if (fitted) {
		float seed = UV.y;
		brush = UV2 * vec2(1.0, 0.18);
		wash = daubs(UV2 * 4.5 + seed * 9.0);
		if (UV.x < 52.5) {
			vec2 plank = UV2 + vec2(0.0, 0.36 * sin(seed * 17.3));
			float streak = daubs(plank * vec2(33.0, 5.4) + seed);
			float bleached = smoothstep(0.14, 0.37, streak + 0.33 * wash);
			float knot_seed = seed > 0.79 ? seed * 0.82 : seed * 0.33;
			base *= (0.965 + 0.052 * seed) * mix(1.0, timber(plank, knot_seed), 0.79);
			base += warm * (0.037 * bleached + 0.019 * edge);
			// Water marks follow world height on rotating paddles.
			float stain = 1.0 - smoothstep(-0.09, 0.048, garden_position.y + 0.06 * wash);
			base *= mix(vec3(1.0), vec3(0.55, 0.65, 0.69), stain);
		} else if (UV.x < 53.5) {
			// Soft limestone with a pale upper shoulder and a broken damp foot.
			float grit = daubs(UV2 * 61.0 + seed);
			float foot = 1.0 - smoothstep(-0.108, -0.025, UV2.y + 0.023 * wash);
			float moss = (1.0 - smoothstep(0.06, 0.29, local.y + wash * 0.24));
			base *= 1.0 - 0.23 * foot + 0.14 * wash + 0.062 * grit;
			base += warm * 0.045 * smoothstep(0.062, 0.11, UV2.y);
			base = mix(base, vec3(0.19, 0.24, 0.072), 0.62 * moss);
		} else if (UV.x < 54.5) {
			float lip = smoothstep(0.105, 0.159, UV2.y + wash * 0.017);
			base *= 0.77 + 0.22 * smoothstep(-0.08, 0.11, UV2.y) + 0.078 * wash;
			base += warm * (0.067 * lip + 0.021 * daubs(UV2 * vec2(52.0, 16.0)));
		} else if (UV.x < 55.5) {
			base += vec3(0.084, 0.096, 0.102) * edge + warm * 0.025 * wash;
			metal = 0.43;
		} else if (UV.x < 56.5) {
			base *= 0.955 + cut_fibre(UV2.y * 245.0 + UV2.x * 58.0, 0.79);
		} else {
			base += vec3(0.046, 0.092, 0.104) * (0.5 + wash);
		}
	} else if (finish == BOTANICAL) {
		// Let thin petals and leaves catch sky light without cloth grain.
		vec3 up = VIEW_MATRIX[1].xyz;
		float sky = smoothstep(-0.8, 0.66, dot(NORMAL, up));
		base *= mix(vec3(0.74, 0.78, 0.83), vec3(1.02, 1.01, 0.95), sky);
		base += warm * (0.048 * edge + 0.024 * sky);
		NORMAL = normalize(mix(NORMAL, up, 0.19));
		if (lily_pad > 0.5) {
			vec2 q = local.xz;
			float r = length(q);
			float fan = atan(q.y, q.x + 0.0001) * 5.0 + 0.7 * r;
			float veins = 1.0 - smoothstep(0.008, 0.044, abs(sin(fan)) * r);
			float near_pad = 1.0 - smoothstep(0.009, 0.043, length(fwidth(q)));
			base *= 0.82 + 0.23 * smoothstep(0.05, 0.47, r);
			base += vec3(0.11, 0.10, 0.026) * veins * near_pad * (1.0 - smoothstep(0.13, 0.48, r));
			float bead = length(q - vec2(0.16, 0.13));
			base += vec3(0.31, 0.36, 0.32) * near_pad * (1.0 - smoothstep(0.006, 0.023, bead));
		}
		if (UV.x > 23.5 && UV.x < 24.5) {
			// Tapered fibres on the cream stalk under the mushroom skirt.
			float ribs = volume_noise(local * vec3(48.0, 6.0, 48.0));
			float earth = smoothstep(0.08, 0.29, local.y + 0.094 * ribs);
			base *= mix(vec3(0.79, 0.67, 0.59), vec3(1.0), earth);
			base *= 0.94 + 0.13 * ribs - 0.13 * smoothstep(0.69, 0.84, ribs);
		}
		lightness = 0.045;
	} else if (finish == WILDLIFE) {
		// Keep tiny eye glints and the markings on wings distinct in shade.
		// Sweep down the robin's nape and away from Clover's muzzle.
		if (abs(UV.x - 7.0) < 0.5 || abs(UV.x - 13.0) < 0.5) {
			float bird = 1.0 - step(10.0, UV.x);
			float away = mix(-local.z, local.z, bird);
			vec2 lock = vec2(abs(local.x) + 0.43 * local.y + 0.24 * away, local.y - 0.38 * away);
			float tuft = daubs(lock * vec2(126.0, 39.0) + 0.51 * wash);
			float tips = smoothstep(0.02, 0.29, tuft) * smoothstep(-0.07, 0.05, away);
			base *= 1.0 + 0.16 * tips - 0.055 * smoothstep(-0.12, 0.28, -tuft);
		}
		if (abs(UV.x - 27.0) < 0.5) {
			// Rows of rounded breast and back feathers, each tip over the row below.
			float rows = 7.5 * asin(clamp((local.y - 0.28) / 0.2, -1.0, 1.0));
			float around = atan(local.x, -local.z) * 2.0690;
			float row = floor(rows);
			float u = fract(around + 0.5 * mod(row, 2.0)) - 0.5;
			float tip = rows - row - 1.35 * u * u - 0.16 * daubs(local.xy * 70.0);
			float near = 1.0 - smoothstep(0.35, 0.9, fwidth(rows));
			float girth = smoothstep(0.03, 0.1, length(local.xz)) * near * (0.75 + 0.9 * daubs(vec2(around, rows) * 0.8));
			base *= 1.0 + girth * (0.13 * smoothstep(0.0, 0.12, tip) * (1.0 - smoothstep(0.1, 0.7, tip))
				- 0.15 * (1.0 - smoothstep(-0.04, 0.08, tip)) * smoothstep(-0.45, -0.02, tip));
		} else if (abs(UV.x - 28.0) < 0.5) {
			// Short fur combed back from the head.
			vec2 lock = vec2(atan(local.x, local.y) * 5.0, local.z * 48.0);
			base *= 1.0 + 0.2 * daubs(lock * vec2(2.2, 0.8) + 0.4 * wash);
		}
		float sky = dot(NORMAL, VIEW_MATRIX[1].xyz);
		float pigment = smoothstep(0.15, 0.46, max(base.r, max(base.g, base.b)));
		base *= mix(vec3(0.78, 0.73, 0.83), vec3(1.02, 1.01, 0.97), smoothstep(-0.77, 0.64, sky));
		base += warm * pigment * (0.025 * edge + 0.019 * smoothstep(0.45, 0.92, sky));
		if (abs(UV.x - 60.0) < 0.5 || abs(UV.x - 62.0) < 0.5) {
			float lid = step(61.0, UV.x);
			// Once a lid is down its rim lies under the eye, and draws a smile there.
			float rim = lid * smoothstep(0.73, 0.80, UV.y) * smoothstep(0.15, -0.25, sky);
			// A lid is shaded as part of the brow above it, not as a ball of its own.
			NORMAL = normalize(NORMAL + lid * (0.9 * VIEW_MATRIX[1].xyz + 0.5 * VIEW));
			sky = dot(NORMAL, VIEW_MATRIX[1].xyz);
			// A soft sheen lets the shape of a black coat show.
			base += vec3(0.088, 0.086, 0.112) * (1.1 * edge * (1.0 - lid) + 0.6 * smoothstep(-0.1, 0.95, sky) + 0.15 * lid);
			base = mix(base, vec3(0.66, 0.58, 0.63), rim);
			// Shade never swallows him whole.
			EMISSION = vec3(0.0050, 0.0036, 0.0068) * (1.0 - step(0.0, UV.y) * (1.0 - lid));
		}
		if (abs(UV.x - 72.0) < 0.5) {
			// Junior's lids belong to the brow too, with a dark lash line.
			NORMAL = normalize(NORMAL + 1.2 * VIEW_MATRIX[1].xyz + 0.9 * VIEW);
			base = mix(base, vec3(0.30, 0.17, 0.13), smoothstep(0.80, 0.88, UV.y));
		}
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
		base = mix(base, vec3(dot(base, vec3(0.3, 0.59, 0.11))), 0.1) * 0.95;
		brush = vec2(local.y + 0.2 * local.x - 0.28 * local.z, local.x - 0.6 * local.z);
		lightness = 0.105;
		base += warm * (0.038 + 0.021 * smoothstep(0.18, 0.73, local.y));
		base *= mix(vec3(0.88, 0.84, 0.88), vec3(0.86, 1.08, 1.1), smoothstep(0.16, 0.78, local.y));
		// Worn band and a thin, lighter turn of the rolled hem.
		base += warm * (0.042 * smoothstep(0.36, 0.83, n.y) + 0.025 * edge);
	} else if (finish == SKIN) {
		lightness = 0.032;
		base *= vec3(0.96, 0.95, 0.91);
		// Under the brim and around the bulb of the nose.
		// Bare arms and legs have neither.
		float is_face = 1.0 - step(28.5, UV.x);
		float brim = smoothstep(0.004, 0.145, local.y + 0.15 * local.x - 0.24 * local.x * local.x);
		base *= mix(vec3(0.94, 0.87, 0.86), mix(vec3(1.0), vec3(0.76, 0.69, 0.74), brim), is_face);
		base *= mix(0.95, 0.91, is_face) + mix(0.07, 0.14, is_face) * smoothstep(-0.6, 0.7, n.y);
		base += warm * 0.065 * is_face * smoothstep(0.22, 0.86, n.y) * (1.0 - smoothstep(-0.26, -0.225, local.z));
	} else if (finish == LEATHER) {
		base = mix(base, vec3(0.61, 0.42, 0.29), 0.10);
		base *= 0.86 + 0.19 * smoothstep(-0.49, 0.66, n.y);
		base += warm * smoothstep(0.2, 0.85, n.y) * 0.059;
		float polish = smoothstep(0.19, 0.76, n.y + wash * 0.23);
		// Small worn creases wrap over knuckles without stretching down the sides.
		float grain = volume_noise(local * vec3(67.0, 112.0, 42.0));
		float close = 1.0 - smoothstep(0.002, 0.008, length(fwidth(local)));
		float crease = 1.0 - smoothstep(0.014, 0.085, abs(grain - 0.36));
		base *= 0.94 + 0.08 * polish + 0.086 * (grain - 0.5) * close;
		base *= 1.0 - 0.077 * crease * close * smoothstep(0.06, 0.38, wash);
		base += vec3(0.042, 0.024, 0.012) * edge * polish;
		base += vec3(0.064, 0.036, 0.018) * smoothstep(0.36, 0.83, edge) * (0.6 + wash);
		lightness = 0.118;
	} else if (finish == TIN || (finish == TOOL && COLOR.b > COLOR.r)) {
		// Broad reflections follow the view. Keep oxidation on the metal itself.
		vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
		// Isolated burnished patches and short tooling marks around the can.
		// Tool blades instead carry the strokes along their cutting edge.
		vec3 scale = finish == TIN ? vec3(18.0, 148.0, 18.0) : vec3(16.0, 62.0, 141.0);
		float patina = daubs(p * 31.0);
		float scuff = volume_noise(local * scale + patina);
		float close = 1.0 - smoothstep(0.25, 0.94, length(fwidth(local * scale)));
		float scratch = smoothstep(0.72, 0.82, scuff) * close * smoothstep(-0.21, 0.19, patina);
		float sky = smoothstep(-0.27, 0.34, ray.y + patina * 0.054);
		float band = smoothstep(0.69, 0.98, dot(ray, vec3(-0.62, 0.26, 0.74)));
		float rolled = smoothstep(0.71, 0.97, abs(n.y)) * smoothstep(0.26, 0.72, edge);
		base += vec3(0.18, 0.16, 0.13) * rolled * sky;
		metal = 0.86 + patina * 0.24;
		base *= mix(vec3(0.65, 0.565, 0.493), vec3(0.93, 0.99, 1.05), sky);
		base *= 0.99 + 0.061 * patina + 0.085 * (scuff - 0.5) * close;
		base += vec3(0.078, 0.072, 0.061) * scratch;
		base += vec3(0.13, 0.14, 0.16) * (band + edge * 0.82);
		lightness = 0.127;
	} else if (finish == TOOL) {
		// Draw the grain along the shaft and catch the turned edges.
		vec2 shaft = vec2(local.x + 0.65 * local.y + 0.003 * sin(17.0 * local.z), local.z);
		float fibre = daubs(shaft * vec2(165.0, 8.0));
		float ash = smoothstep(0.085, 0.17, base.g - base.b) * (1.0 - smoothstep(0.75, 0.81, base.r));
		float cut = cut_fibre(shaft.x * 532.0 + fibre * 1.8, smoothstep(-0.42, 0.12, fibre));
		float rings = length(local.xy + vec2(0.013, 0.006)) * 310.0;
		float end_cap = smoothstep(0.73, 0.98, abs(n.z));
		base *= 1.0 + ash * mix(cut + 0.15 * fibre, cut_fibre(rings, 0.77), end_cap);
		base += warm * (0.034 * edge + 0.026 * abs(n.z));
		lightness = 0.125;
	} else if (finish == WOOL) {
		brush = vec2(p.x + 0.009 * sin(p.y * 36.0), p.y * 0.66);
		base *= 0.85 + 0.13 * smoothstep(-0.65, 0.6, n.y);
		base += warm * (0.014 * edge + 0.014 * smoothstep(0.15, 0.83, n.y));
		// Broken diagonal stitches follow the curled lower edge of the coat.
		if (flutter > 0.5 && flutter < 1.5) {
			float hem = abs(UV.y - 0.065);
			float thread = smoothstep(0.0, 0.54, sin(UV.x * TAU * 39.0 + UV.y * 52.0));
			float close = 1.0 - smoothstep(0.004, 0.013, fwidth(UV.x));
			base += warm * 0.16 * thread * close * (1.0 - smoothstep(0.004, 0.013, hem));
		}
		lightness = 0.115;
	} else if (finish == COTTON) {
		// Smooth jersey: soft folds, a faint slub and none of the nap of wool.
		brush = vec2(p.x, p.y * 0.5);
		base *= 0.88 + 0.13 * smoothstep(-0.65, 0.6, n.y);
		base += warm * (0.012 * edge + 0.016 * smoothstep(0.15, 0.83, n.y));
		float close = 1.0 - smoothstep(0.002, 0.007, length(fwidth(local)));
		base *= 1.0 + 0.025 * close * daubs(p * vec2(110.0, 190.0));
		lightness = 0.082;
	} else if (finish == CLAY) {
		float wheel = local.y * 198.0 + 1.4 * wash;
		float pores = smoothstep(0.24, 0.41, daubs(p * 86.0));
		base *= 0.91 + 0.11 * smoothstep(-0.22, 0.23, local.y) + cut_fibre(wheel, 0.47) - 0.23 * pores;
		base += vec3(0.085, 0.042, 0.012) * smoothstep(0.27, 0.98, n.y);
	} else if (finish == MASONRY) {
		wash = daubs(p * 2.7);
		// Keep limestone bands continuous around corners and across the reveals.
		float deposit = volume_noise(local * vec3(5.5, 18.0, 6.5) + wash);
		float mineral = deposit - 0.5 + 0.36 * daubs(p * 39.0);
		float line = 1.0 - smoothstep(0.015, 0.067, abs(deposit - 0.61));
		float nearby = 1.0 - smoothstep(0.006, 0.034, length(fwidth(local)));
		base *= 1.0 - 0.115 * line * nearby * smoothstep(-0.11, 0.29, wash);
		float damp = 1.0 - smoothstep(0.0, 0.62, local.y + 0.24 * wash);
		base *= mix(vec3(1.0), vec3(0.84, 0.85, 0.73), damp);
		if (bank_stone > 0.5) {
			// Match the pond plane, with a narrow tide mark above the wet band.
			float level = garden_position.y + 0.35 + 0.046 * mineral;
			base *= mix(vec3(0.49, 0.56, 0.63), vec3(1.0), smoothstep(0.03, 0.17, level));
			base += vec3(0.061, 0.046, 0.023) * (1.0 - smoothstep(0.006, 0.027, abs(level - 0.145)));
		}
		base *= 0.995 + 0.078 * mineral;
		base += vec3(0.03, 0.024, 0.017) * smoothstep(0.28, 0.59, mineral);
		base *= mix(vec3(0.84, 0.81, 0.78), vec3(1.04, 1.02, 0.96), smoothstep(-0.65, 0.48, n.y));
		base += warm * 0.031 * smoothstep(0.23, 0.81, n.y);
		brush = vec2(p.y + p.x * 0.14, p.x) * 0.28;
		// The centre of each fieldstone sits proud of the lime mortar.
		if (UV.x > 47.0 && UV.x < 49.0) {
			vec2 rock = UV - vec2(48.0, 0.0);
			float border = max(abs(rock.x), abs(rock.y));
			float mineral_edge = border + 0.046 * mineral;
			float lip = smoothstep(0.34, 0.48, mineral_edge);
			float fleck = volume_noise(local * 37.0);
			float lichen = smoothstep(0.59, 0.75, fleck * 0.37 + deposit * 0.63);
			float joint = smoothstep(0.36, 0.49, mineral_edge);
			base *= mix(vec3(1.09, 1.08, 1.04), vec3(0.92, 0.87, 0.8), joint);
			base = mix(base, vec3(0.26, 0.29, 0.094), lichen * lip * (0.23 + 0.52 * damp));
			float grit = smoothstep(0.76, 0.875, fleck) * (1.0 - smoothstep(0.01, 0.04, length(fwidth(local))));
			base *= 1.0 + 0.064 * mineral + 0.1 * rock.y - 0.135 * lip;
			base += vec3(0.072, 0.054, 0.035) * (grit + lip * smoothstep(0.16, 0.44, rock.y));
		}
		lightness = 0.128;
	} else if (finish == SLATE) {
		wash = daubs(local.xz * 2.1);
		float flake = daubs(local.xz * vec2(5.0, 15.0) + wash);
		base *= 0.976 + 0.05 * flake + 0.063 * wash;
		base += vec3(0.028, 0.029, 0.042) * smoothstep(0.12, 0.48, flake);
		base *= vec3(0.93, 0.96, 0.93) * (0.87 + 0.15 * smoothstep(-0.2, 0.68, n.y));
		base += warm * 0.045 * smoothstep(0.44, 0.96, n.y);
		brush = vec2(local.x + 0.24 * local.z, local.z + 0.36 * local.y) * 0.26;
		if (UV.x > 43.0 && UV.x < 45.0) {
			// A chipped lower edge fades into the shadow of the course above.
			vec2 tile = UV - vec2(44.0, 0.0);
			float rim = tile.y + 0.047 * flake + 0.028 * wash;
			float worn = 1.0 - smoothstep(-0.46, -0.36, rim);
			float seam = smoothstep(0.413, 0.505, abs(tile.x) + 0.022 * flake);
			float split = daubs(vec2(local.x * 8.0, tile.y * 38.0 + wash));
			// A short split just behind the exposed edge of a slate.
			float ledge = 1.0 - smoothstep(0.005, 0.028, abs(rim + 0.343 + 0.044 * split));
			float close = 1.0 - smoothstep(0.012, 0.061, fwidth(tile.y));
			base *= 1.0 - 0.19 * close * ledge * smoothstep(-0.21, 0.13, flake);
			base *= 1.015 - 0.17 * seam - 0.19 * smoothstep(0.04, 0.32, rim);
			base += (vec3(0.069, 0.06, 0.048) * worn + vec3(0.044, 0.04, 0.038) * split) * (0.32 + 0.68 * close);
		}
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
			base *= timber(vec2(local.x + 0.46 * local.z, local.y), seed);
			float fibre = daubs(brush * vec2(24.0, 7.0));
			base *= 0.97 + fibre * 0.112 + 0.055 * seed;
			base += warm * 0.041 * smoothstep(0.26, 0.53, local.y + fibre * 0.08);
		} else if (UV.x > 31.0 && UV.x < 41.0) {
			// The frame of reference follows each door plank, shutter and strap.
			bool strap = UV.x > 39.0;
			float u = UV.x - (strap ? 40.0 : (UV.x > 35.0 ? 36.0 : 32.0));
			float slat = floor((UV.y + 0.8) * 0.25);
			float seed = hash21(vec2(slat, floor(dot(MODEL_MATRIX[3].xz, vec2(7.0, 11.0)))));
			float height = UV.y - 4.0 * slat;
			height -= UV.x < 34.0 ? 0.37 + 0.84 * seed : 0.17 * sin(slat);
			vec2 board = strap ? vec2(UV.y * 0.09, u * 0.39) : vec2(u * 0.16, height);
			brush = vec2(board.x, board.y * 0.21);
			float fade = 1.0 - smoothstep(0.04, 0.21, fwidth(u));
			float wear = smoothstep(0.35, 0.49, abs(strap ? UV.y : u) + 0.073 * wash);
			// Keep knots occasional. The quieter slats still carry fine fibres.
			float grain_seed = seed > 0.76 ? 0.51 + 0.18 * seed : 0.38 * seed;
			base *= mix(1.0, timber(board, strap ? 0.12 : grain_seed), 0.61);
			float chip = smoothstep(0.08, 0.31, daubs(board * vec2(51.0, 15.0)));
			base *= 1.0 - 0.19 * fade * smoothstep(0.46, 0.5, abs(strap ? UV.y : u));
			base += vec3(0.106, 0.078, 0.039) * wear * fade * (0.61 + 0.39 * chip);
			if (strap) {
				vec2 pin = vec2((abs(u) - 0.342) * 4.4, UV.y);
				float blur = min(0.24, 0.52 * length(fwidth(pin)));
				float tack = 1.0 - smoothstep(0.19 - blur, 0.21 + blur, length(pin));
				vec3 iron = mix(vec3(0.22, 0.15, 0.11), vec3(0.73, 0.53, 0.29), smoothstep(0.0, 0.17, pin.y));
				base = mix(base, iron, tack * fade);
			}
		} else if (UV.x > 21.5 && UV.x < 23.5) {
			float seed = hash21(floor(MODEL_MATRIX[3].xz * 17.0));
			vec2 board = UV.x > 22.5 ? local.xy : local.yx;
			board.x += 0.45 * local.z;
			brush = board * vec2(1.0, 0.18);
			base *= mix(1.0, timber(board, seed), 0.78);
		}
		lightness = finish == PICKET ? 0.131 : 0.093;
	} else if (finish == BARK) {
		// Grain runs up the trunk. Fade into the shade under the crown.
		brush = vec2(local.x + 0.58 * local.z + 0.012 * sin(local.y * 21.0), local.y * 0.43);
		base *= 1.02 - 0.17 * smoothstep(0.24, 0.64, local.y);
		base += warm * (0.024 * edge + 0.018 * smoothstep(0.25, 0.8, n.y));
		// Overlapping strips of bark have a dark fissure and a pale lifted side.
		vec3 bark = local * vec3(48.0, 8.0, 48.0);
		float twist = volume_noise(bark) - 0.5;
		bark.xz += vec2(0.69, -0.48) * twist + 0.29 * sin(local.y * 21.0);
		float close = 1.0 - smoothstep(0.003, 0.013, length(fwidth(local.xz)));
		float ridge = (volume_noise(bark * 2.54) - 0.5) * close;
		float split = smoothstep(0.22, 0.47, ridge + 0.24 * twist);
		float lip = smoothstep(0.14, 0.31, ridge) * (1.0 - split);
		base *= 1.0 + 0.21 * twist - 0.22 * split + 0.086 * lip;
		base += vec3(0.026, 0.018, 0.008) * lip;
		float moss = (1.0 - smoothstep(0.03, 0.17, local.y + twist * 0.085 + ridge * 0.026));
		base = mix(base, vec3(0.33, 0.38, 0.15) * (0.91 + ridge * 0.28), moss * 0.69);
		lightness = 0.105;
	} else if (finish == WICKER) {
		// Catch fine horizontal fibres on the lighter faces of the reeds.
		float reed = smoothstep(0.19, 0.26, base.r - base.g);
		brush = vec2(local.y + 0.002 * wash, p.x * 0.6);
		float strand = daubs(brush * vec2(204.0, 19.0));
		float split = cut_fibre(brush.x * 790.0 + strand, smoothstep(-0.28, 0.2, strand));
		base *= 1.0 + reed * (0.15 * strand + split);
		base *= 0.97 + 0.09 * n.y;
		base += warm * 0.022 * edge;
		lightness = 0.084;
	} else {
		brush = vec2(p.x + 0.27 * p.y, p.y);
		base += warm * (0.018 + 0.028 * smoothstep(0.1, 0.89, n.y));
	}
	brush.x += wash * 0.019;
	// Reserve directional grain for wood, wicker and locks of hair.
	bool grain = finish == PICKET || (finish == JOINERY && (!fitted || UV.x < 52.5)) || finish == BARK || finish == WICKER || finish == HAIR;
	float stroke = grain ? daubs(brush * vec2(64.0, 21.0)) : 0.0;
	bool fabric = finish == WOOL || finish == FELT;
	float tooth = fabric ? daubs(p * 143.0 + 8.0) + 0.48 * daubs(p * 67.0) : 0.0;
	if (fabric) {
		// Broken tufts along the nap, with quiet areas between them.
		float nap = daubs(brush * vec2(238.0, 86.0));
		float tuft = smoothstep(0.17, 0.33, nap) * smoothstep(-0.18, 0.28, tooth);
		base *= 0.985 + 0.035 * tooth + (finish == FELT ? 0.036 : 0.075) * tuft;
		base += vec3(0.047, 0.039, 0.026) * edge * (0.78 + tooth * 0.34);
	}
	lightness *= grain ? 0.62 : 0.39;
	base *= 1.0 + lightness * (wash + 0.6 * stroke + 0.72 * tooth);
	base += warm * lightness * (0.19 * stroke + 0.2 * wash);
	vec3 up = VIEW_MATRIX[1].xyz;
	float cover = snow_on(dot(NORMAL, up), wash + 0.5 + stroke * 0.21 - 0.11 * smoothstep(0.08, 0.3, -wash)) * (1.0 - sheltered);
	vec3 powder = mix(vec3(0.54, 0.59, 0.76), vec3(0.94, 0.92, 0.90), cover * 0.9 + wash * 0.18 + tooth * 0.06);
	ALBEDO = mix(base * (1.0 - wet_ground * 0.12 * (1.0 - sheltered)), powder, cover);
	ALBEDO = garden_albedo(ALBEDO);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

// Direct light on Zen, who would turn grey in a bright room.
const float BLACK_COAT = 0.78;

void light() {
	float sunlight = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? garden_sun(LIGHT, INV_VIEW_MATRIX, TIME) : 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * model_light(NORMAL, LIGHT, VIEW, VIEW_MATRIX[1].xyz,
		sunlight, LIGHT_IS_DIRECTIONAL, 0.36) * (finish == WILDLIFE && UV.x > 59.5 && UV.x < 69.5 && (UV.y < 0.0 || UV.x > 61.5) ? BLACK_COAT : 1.0);
	if (finish == BOTANICAL || (finish == JOINERY && metal < 0.01) || finish == PICKET || finish == MASONRY || finish == SLATE) {
		float face = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
		float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float soft = max(dot(reflect(-LIGHT, NORMAL), VIEW), 0.0);
		float sheen = finish == BOTANICAL ? 0.105 * rim * rim : 0.046 * pow(soft, 4.0);
		SPECULAR_LIGHT += LIGHT_COLOR / PI * vec3(1.0, 0.83, 0.59) * (sheen * face * sunlight);
	} else if (finish == LEATHER || finish == WOOL || finish == FELT || finish == COTTON) {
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
