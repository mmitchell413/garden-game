shader_type spatial;
#include "meadow.gdshaderinc"
uniform sampler2D loose_contacts : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D contacts : filter_linear_mipmap_anisotropic, repeat_disable;

// Distances in units: R to a path, G to the garden lawn (negative inside), B to the pond.
uniform sampler2D field : filter_linear, repeat_disable;
uniform sampler2D grass_roots : hint_default_black, filter_linear_mipmap_anisotropic, repeat_disable;
// Wheelbarrow position and its local right axis.
uniform vec4 barrow = vec4(0.0);
uniform float root_strength = 0.0;
uniform float ground_size = 128.0;
// Sand lies just above the sea, and bare rock on steep mountain slopes.
uniform float sea_level = -1000.0;
// 1 where white coral sand covers the shallows on the east side.
uniform float coral_sand = 0.0;
uniform float rockiness = 0.0;
// Loose stones on a mountain side: its direction, the cosine of half its width, and where it starts.
uniform vec4 loose_slope = vec4(1.0, 0.0, 2.0, 0.0);
// A shelf of tide-washed rock: its direction, the cosine of half its width, and where it starts.
uniform vec4 rock_shelf = vec4(1.0, 0.0, 2.0, 0.0);
const vec3 ROCK = vec3(0.60, 0.59, 0.62);
uniform vec3 path_color : source_color = vec3(0.74, 0.60, 0.43);
uniform vec3 sand_color : source_color = vec3(0.78, 0.68, 0.51);
uniform vec3 mud_color : source_color = vec3(0.36, 0.38, 0.28);

// What is built on each square of the lawn: 1 stepping stones, 2 gravel, 3 brick, 4 bark, 5 flagstones,
// 6 clay tiles, 7 boardwalk, 8 crushed shell, 9 mossy stones, 10 cobbles, and 99 a bed.
uniform sampler2D built : filter_nearest, repeat_disable;
uniform vec2 built_half = vec2(14.4, 9.6);
uniform vec3 gravel_color : source_color = vec3(0.62, 0.53, 0.45);
uniform vec3 brick_color : source_color = vec3(0.62, 0.35, 0.26);
uniform vec3 mortar_color : source_color = vec3(0.49, 0.41, 0.34);
uniform vec3 shell_color : source_color = vec3(0.90, 0.84, 0.76);
uniform vec3 moss_color : source_color = vec3(0.36, 0.42, 0.19);
const float BED = 50.0;
uniform bool pastures = false;
// Where they begin, a little past the edge of the garden.
uniform float pasture_start = 48.0;
uniform vec3 bark_color : source_color = vec3(0.41, 0.262, 0.193);

varying vec3 world_position;
varying float steepness;

#include "droplets.gdshaderinc"

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	steepness = 1.0 - normalize(NORMAL).y;
}

float built_at(vec2 at) {
	vec2 square = at / (built_half * 2.0) + 0.5;
	return square == clamp(square, 0.0, 1.0) ? floor(texture(built, square).r + 0.5) : 0.0;
}

vec3 brick_pattern(vec2 at) {
	vec2 brick = at / vec2(0.4, 0.2);
	brick.x += 0.5 * mod(floor(brick.y), 2.0);
	vec2 inside = fract(brick);
	vec2 d = abs(inside - 0.5) * vec2(2.0, 1.0) - vec2(0.79, 0.30);
	float gap = 0.155 - length(max(d, vec2(0.0))) + 0.036 * (value_noise(at * 24.0) - 0.5);
	vec3 tone = garden_pigment(brick_color) * (0.79 + 0.28 * hash21(floor(brick)) + 0.12 * value_noise(at * 8.0));
	// Dark firing marks break up the rolled edge of each brick.
	float clay = pigment_noise(at * vec2(35.0, 63.0));
	float pit = smoothstep(0.73, 0.85, clay) * smoothstep(0.0, 0.08, gap);
	tone *= 0.88 + 0.12 * smoothstep(0.01, 0.086, gap) - 0.15 * pit;
	tone += vec3(0.079, 0.053, 0.026) * smoothstep(0.74, 0.93, inside.y);
	return mix(garden_pigment(mortar_color) * 0.83, tone, smoothstep(-0.019, 0.036, gap));
}

// Stones, tiles and boards that end in a straight edge.
bool is_laid(float kind) {
	return kind == 5.0 || kind == 6.0 || kind == 7.0 || kind == 10.0;
}

// The paint below loose paving, and how much of the turf it covers.
vec4 loose_color(float kind) {
	if (kind == 2.0)
		return vec4(garden_pigment(gravel_color), 1.0);
	if (kind == 4.0)
		return vec4(garden_pigment(bark_color), 1.0);
	if (kind == 8.0)
		return vec4(garden_pigment(shell_color), 1.0);
	if (kind == 9.0)
		return vec4(garden_pigment(moss_color), 1.0);
	return vec4(0.0);
}

// What shows between the stones nearby. Far off, where the stones have sunk away, it takes their color.
vec3 laid_bed(float kind, vec2 at, float distance_out) {
	vec3 joint = vec3(0.50, 0.43, 0.31);
	vec3 face = vec3(0.70, 0.63, 0.52);
	vec2 size = vec2(0.6, 0.4);
	if (kind == 6.0) {
		joint = vec3(0.50, 0.40, 0.31);
		face = vec3(0.70, 0.46, 0.33);
		size = vec2(0.4);
	} else if (kind == 7.0) {
		joint = vec3(0.21, 0.165, 0.12);
		face = vec3(0.57, 0.50, 0.41);
		vec2 square = at / (built_half * 2.0) + 0.5;
		size = texture(built, square).g > 0.5 ? vec2(0.229, 1.6) : vec2(1.6, 0.229);
	} else if (kind == 10.0) {
		joint = vec3(0.33, 0.29, 0.22);
		face = vec3(0.49, 0.47, 0.44);
		size = vec2(0.2);
	}
	joint = garden_pigment(joint) * (0.66 + 0.3 * value_noise(at * 9.0) + 0.24 * pigment_noise(at * 47.0));
	face = garden_pigment(face) * (0.76 + 0.22 * hash21(floor(at / size)) + 0.12 * value_noise(at * 6.0));
	return mix(joint, face, smoothstep(32.0, 38.0, distance_out));
}

// Paths laid on the lawn. Loose ones have ragged edges and laid ones have straight ones.
vec3 with_paving(vec3 color, vec2 at, float distance_out) {
	float kind = built_at(at);
	// Every other row of cobbles reaches half a stone into the next square.
	float shifted = built_at(at - vec2(0.1 * mod(floor((at.y + built_half.y) / 0.2), 2.0), 0.0));
	if ((kind == 10.0 || shifted == 10.0) && max(kind, shifted) < BED)
		kind = shifted;
	if (kind == 3.0) {
		return brick_pattern(at);
	}
	if (is_laid(kind)) {
		return laid_bed(kind, at, distance_out);
	}
	// Only feather loose paving into open turf. Two materials sharing a
	// boundary must never reveal a thin green seam.
	vec2 wobble = (vec2(value_noise(at * 4.1), value_noise(at * 4.1 + 7.0)) - 0.5) * 0.21;
	vec4 here = loose_color(kind);
	vec4 loose = vec4(0.0);
	float trodden = 0.0;
	for (int i = 0; i < 4; i++) {
		// Four looks close together, for a crumbled edge that is neither sharp nor see-through.
		vec2 near = vec2(i < 2 ? -0.022 : 0.022, (i & 1) == 0 ? -0.022 : 0.022);
		float other = built_at(at + wobble + near);
		loose += 0.25 * (here.a > 0.0 && (other == 3.0 || is_laid(other)) ? here : loose_color(other));
		trodden += is_laid(other) ? 0.25 : 0.0;
	}
	// Bare earth shows here and there along stones and boards.
	if (kind == 0.0)
		color = mix(color, garden_pigment(vec3(0.42, 0.34, 0.23)) * (0.7 + 0.5 * pigment_noise(at * 31.0)), 0.7 * trodden);
	if (loose.a > 0.0) {
		float wash = value_noise(at * 6.7);
		float grit = pigment_noise(at * 31.0);
		float flecks = pigment_noise(at * vec2(113.0, 86.0));
		loose.rgb *= 0.5 + 0.29 * wash + 0.24 * grit + 0.18 * flecks;
		if (here.a > 0.0 && kind != 9.0) {
			vec2 square = at / (built_half * 2.0) + 0.5;
			float angle = texture(built, square).g;
			vec2 cell = square * vec2(textureSize(built, 0));
			vec2 tile = fract(cell) - 0.5;
			mat2 turn = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle)));
			vec3 contact = textureGrad(loose_contacts, turn * tile + 0.5, turn * dFdx(cell), turn * dFdy(cell)).rgb;
			float fade = 1.0 - smoothstep(16.0, 20.0, distance_out);
			loose.rgb *= 1.0 - fade * (kind == 2.0 ? 0.54 * contact.r : kind == 4.0 ? 0.54 * contact.g : 0.4 * contact.b);
		}
		color = color * (1.0 - loose.a) + loose.rgb;
	}
	// The board casts a soft contact shadow just outside planted beds.
	vec2 stride = built_half * 2.0 / vec2(textureSize(built, 0));
	vec2 side = fract((at + built_half) / stride) - 0.5;
	vec2 gap = (0.5 - abs(side)) * stride;
	float shadow = 0.0;
	if (gap.x < 0.37 && built_at(at + vec2(sign(side.x) * stride.x, 0.0)) > BED)
		shadow = 1.0 - smoothstep(0.12, 0.37, gap.x);
	if (gap.y < 0.37 && built_at(at + vec2(0.0, sign(side.y) * stride.y)) > BED)
		shadow = max(shadow, 1.0 - smoothstep(0.12, 0.37, gap.y));
	return color * (1.0 - 0.36 * shadow);
}

// A few muddy boot marks leading up to the trug, worn through in the middle.
float boot_print(vec2 at, float brush) {
	vec2 delta = at - barrow.xy;
	if (dot(delta, delta) > 9.0) {
		return 0.0;
	}
	vec2 p = vec2(dot(delta, barrow.zw), dot(delta, vec2(-barrow.w, barrow.z)));
	float step_id = floor((p.x - 0.88) / 0.41);
	if (step_id < 0.0 || step_id > 3.0) {
		return 0.0;
	}
	float side = mod(step_id, 2.0) * 2.0 - 1.0;
	p -= vec2(1.08 + 0.41 * step_id, 0.52 + 0.106 * side + step_id * 0.061);
	p.y -= p.x * (0.17 + side * 0.14);
	float toe = length((p + vec2(0.056, 0.0)) * vec2(9.7, 12.8));
	float heel = length((p - vec2(0.103, 0.0)) * vec2(19.8, 16.3));
	float mark = min(toe, heel) + (brush - 0.5) * 0.46;
	return (1.0 - smoothstep(0.59, 1.13, mark)) * (1.0 - step_id * 0.15);
}

// A bent, tapering stroke. Keep it inside its cell even with jitter.
float straw(vec2 q, float aa) {
	float t = q.x + 0.22;
	float half_width = 0.046 * (1.0 - smoothstep(0.08, 0.47, t));
	float d = max(abs(q.y - 0.46 * q.x * q.x) - half_width, abs(t - 0.22) - 0.22);
	return 1.0 - smoothstep(-aa, aa, d);
}

// Chips on the path give way to paired blades in the gaps between tufts.
vec3 litter(vec3 base, vec2 at, float path, float patch) {
	vec2 cell = at * 6.5;
	float footprint = length(fwidth(cell));
	float fade = 1.0 - smoothstep(0.065, 0.29, footprint);
	if (fade > 0.0) {
		float seed = hash21(floor(cell));
		vec2 offset = fract(vec2(17.3, 53.8) * seed) - 0.5;
		vec2 p = fract(cell) - 0.5 - offset * 0.32;
		float a = seed * 6.283;
		vec2 axis = vec2(cos(a), sin(a));
		vec2 q = vec2(dot(p, axis), dot(p, vec2(-axis.y, axis.x)));
		float scale = 0.94 + 0.74 * fract(seed * 8.3);
		q *= scale;
		float mask = fade * smoothstep(0.51, 0.86, seed + (patch - 0.5) * 0.55);
		float aa = clamp(0.48 * footprint * scale, 0.006, 0.052);
		float pair = straw(q, aa);
		vec2 small = vec2(q.x + 0.048, q.y + 0.54 * q.x + 0.104);
		pair += 0.66 * straw(small * 1.46, aa) * smoothstep(0.25, 0.68, patch);
		vec2 chip = q * vec2(3.8, 6.0);
		float d = dot(chip, chip);
		float face = mix(pair, 1.0 - smoothstep(0.56, 1.06, d), path);
		vec3 tint = mix(vec3(1.26, 1.21, 0.92), vec3(0.73, 0.81, 0.76), fract(seed * 31.0));
		float hollow = mix(0.07, 0.20, path) * (1.0 - smoothstep(0.31, 1.58, d));
		base *= 1.0 - mask * hollow;
		base += mask * face * (base * (tint - 0.83) + vec3(0.068, 0.049, 0.022));
	}
	return base;
}

void fragment() {
	garden_position = world_position;
	vec2 at = world_position.xz;
	vec3 distances = texture(field, at / ground_size + 0.5).rgb;
	float ragged = (value_noise(at * 2.6) - 0.5) * 0.7 + (value_noise(at * 7.0) - 0.5) * 0.25;

	float lawn = 1.0 - smoothstep(-0.62, 0.89, distances.g + ragged * 0.68);
	float wash = value_noise(at * 1.23);
	float brush = value_noise(at * vec2(11.0, 6.2) + wash * 2.7);
	float fine = 1.0 - smoothstep(0.009, 0.042, length(fwidth(at)));
	float speck = mix(0.5, value_noise(at * 32.0), fine);
	vec3 color = meadow_color(at, lawn) * (0.95 + ragged * 0.064 + brush * 0.052 + speck * 0.018);
	float moss = smoothstep(0.48, 0.93, wash * 0.72 + brush * 0.28);
	color = mix(color, color * vec3(0.85, 0.91, 1.03), moss);
	color += vec3(0.022, 0.016, 0.004) * smoothstep(0.61, 0.86, brush);

	// Two scales of low turf fill the gaps between modelled blades. Let the
	// wash die away on the path and where it would shimmer at a distance.
	float carpet = fine * root_strength * smoothstep(0.89, 1.38, distances.r);
	if (carpet > 0.001) {
		vec2 nap = vec2(at.x + 0.48 * at.y, at.y - 0.48 * at.x);
		float clump = value_noise(nap * vec2(14.0, 34.0) + vec2(wash, brush + 2.0 * wash));
		vec3 dry_tips = vec3(0.073, 0.058, 0.014) * smoothstep(0.73, 0.83, clump) * brush;
		// Soft little hollows at the roots, with a broken rim of straw.
		float thatch = smoothstep(0.49, 0.66, brush + (speck - 0.5) * 0.42);
		color *= 1.0 - carpet * vec3(0.141, 0.095, 0.043) * (1.0 - thatch);
		color += carpet * (dry_tips - vec3(0.038, 0.033, 0.015) * (1.0 - smoothstep(0.18, 0.31, clump)));
	}
	// Retain a small contact shadow per tuft nearby. Mipmaps merge the
	// shadows at a distance instead of blurring the entire foreground.
	float roots = texture(grass_roots, at / ground_size + 0.5, mix(1.12, 0.32, fine)).r;
	float shade = smoothstep(0.0, 0.92, roots) * root_strength;
	color *= 1.0 - vec3(0.245, 0.209, 0.135) * shade;

	float crags = smoothstep(0.10, 0.17, steepness + ragged * 0.09) * rockiness;
	if (loose_slope.z < 1.0) {
		// Grey tongues run downhill between strips of grass. MapData.stoniness knows the same shape.
		float away = length(at);
		float turn = atan(at.y, at.x);
		float tongues = sin(turn * 41.0 + away * 0.35) + 0.6 * sin(turn * 97.0 - away * 0.2);
		float slope = smoothstep(0.0, 0.03, dot(at / max(away, 0.01), loose_slope.xy) - loose_slope.z);
		slope *= smoothstep(0.0, 3.0, away - loose_slope.w) * smoothstep(-0.75, -0.35, tongues + ragged * 0.5);
		crags = max(crags, slope);
	}
	color = mix(color, ROCK * (0.86 + 0.26 * value_noise(at * 0.7)), crags);
	float dry = world_position.y - sea_level;
	if (dry < 1.5) {
		float tide = dry + 0.085 * ragged + 0.032 * (brush - 0.5);
		float wet = 1.0 - smoothstep(0.05, 0.36, tide);
		float strand = 1.0 - smoothstep(0.014, 0.065, abs(tide - 0.24));
		vec3 sand = garden_pigment(sand_color) * (0.78 + 0.21 * wash + 0.13 * brush + 0.074 * speck);
		sand *= mix(vec3(1.0), vec3(0.66, 0.73, 0.82), wet);
		sand = mix(sand, vec3(0.6, 0.84, 0.75) * (0.8 + 0.16 * wash + 0.12 * brush), coral_sand * smoothstep(30.0, 42.0, at.x) * smoothstep(-0.02, -0.3, dry));
		// Short windrows of pale sand collect above the tide.
		float ridge = sin(62.0 * tide + 3.0 * brush + 1.5 * speck);
		sand *= 1.0 + 0.085 * fine * (1.0 - wet) * smoothstep(0.4, 0.75, brush) * ridge;
		sand += vec3(0.065, 0.05, 0.03) * strand * smoothstep(0.35, 0.77, brush);
		float ledge = smoothstep(0.0, 0.05, dot(at / max(length(at), 0.01), rock_shelf.xy) - rock_shelf.z + ragged * 0.03);
		ledge *= smoothstep(0.0, 3.0, length(at) - rock_shelf.w + ragged * 2.0);
		if (ledge > 0.001) {
			// Worn slabs, split by cracks that hold dark weed, with pale barnacles between.
			float slabs = value_noise(at * 0.62 + 3.0 * vec2(wash, brush * 0.12));
			float crack = 1.0 - smoothstep(0.0, 0.075, abs(slabs - 0.5) + 0.03 * brush);
			vec3 rock = vec3(0.45, 0.41, 0.375) * (0.76 + 0.26 * wash + 0.17 * brush + 0.12 * speck);
			rock = mix(rock, vec3(0.31, 0.34, 0.17), 0.62 * smoothstep(0.5, 0.78, value_noise(at * 0.43 + 9.0) + 0.2 * ragged));
			rock *= 1.0 - 0.3 * crack;
			rock += vec3(0.13, 0.125, 0.11) * smoothstep(0.78, 0.86, speck) * smoothstep(0.45, 0.7, wash);
			rock *= mix(vec3(1.0), vec3(0.68, 0.74, 0.82), wet);
			sand = mix(sand, rock, ledge);
		}
		color = mix(color, sand, 1.0 - smoothstep(0.69, 1.17, tide + ragged * 0.5));
	}

	float path = 1.0 - smoothstep(0.58, 1.09, distances.r + ragged * 0.82);
	float edge = smoothstep(0.24, 0.97, distances.r + ragged);
	float gravel = speck * 0.68 + brush * 0.32;
	float pebbles = smoothstep(0.713, 0.77, gravel) * fine;
	float socket = smoothstep(0.65, 0.71, gravel) * fine - pebbles;
	vec3 path_paint = garden_pigment(path_color) * (0.68 + 0.21 * wash + 0.13 * brush + 0.07 * speck - edge * 0.15);
	color = mix(color, path_paint * (1.0 - 0.13 * socket) + pebbles * vec3(0.107, 0.084, 0.049), path);

	color = mix(color, litter(color, at, path, wash), (1.0 - crags) * smoothstep(0.73, 1.3, dry));

	float bank = distances.b + ragged * 0.55;
	float shore = 1.0 - smoothstep(0.06, 0.97, bank);
	vec3 ochre = mix(garden_pigment(sand_color), garden_pigment(mud_color), 0.25 + 0.35 * brush);
	vec3 mud = mix(garden_pigment(mud_color) * 0.75, ochre, smoothstep(-0.55, 0.44, bank));
	float silt = smoothstep(0.57, 0.72, speck * 0.6 + brush * 0.4);
	color = mix(color, mud * (0.775 + 0.23 * wash + 0.098 * speck + 0.14 * silt), shore);

	// Patchwork beyond the walkable meadow. A warm strip on the uphill
	// side of each boundary separates the grass from the hedge below it.
	if (pastures && dot(at, at) > pasture_start * pasture_start && world_position.y > 0.0) {
		float drift = value_noise(at * 0.084);
		float seam = world_position.y * 0.168 + 0.73 * drift + dot(at, vec2(0.058, 0.031));
		float s = fract(seam + 0.067 * wash);
		float patch = value_noise(at * 0.19 + 5.8);
		float bank_edge = 1.0 - smoothstep(0.016, 0.066, abs(s - 0.42));
		float hay = smoothstep(0.45, 0.54, s) * (1.0 - smoothstep(0.61, 0.94, s));
		vec3 field_tint = mix(vec3(0.84, 0.96, 0.86), vec3(1.15, 1.03, 0.77), drift + 0.28 * hay);
		field_tint *= 1.0 - bank_edge * (0.05 + 0.21 * wash) * smoothstep(0.34, 0.66, patch);
		field_tint += vec3(0.10, 0.06, 0.01) * hay * smoothstep(0.41, 0.59, patch);
		color *= mix(vec3(1.0), field_tint, smoothstep(pasture_start, pasture_start + 6.0, length(at)));
	}
	color = with_paving(color, at, distance(at, CAMERA_POSITION_WORLD.xz));
	color = mix(color, FROST, frost_cover * 0.35 * (0.5 + 0.5 * value_noise(at * 9.0)));
	vec2 footprint = texture(contacts, at / ground_size + 0.5).rg;
	float shadow = footprint.r;
	color *= dapple(at, footprint.g, TIME);
	color *= mix(vec3(1.0), vec3(0.49, 0.425, 0.57), shadow);
	color *= 1.0 - wet_ground * (0.35 - 0.18 * wash);
	float pools = smoothstep(0.63, 0.76, 0.79 * wash + 0.21 * brush);
	color = mix(color, vec3(0.35, 0.41, 0.48), pools * wet_ground * path * 0.28);
	float under_water = 1.0 - smoothstep(-0.5, 0.0, distances.b);
	color = mix(color, SNOW * (0.83 + 0.13 * brush + 0.09 * wash - 0.24 * shadow), snow_on(1.0, wash * 0.56 + brush * 0.29 + speck * 0.15) * (1.0 - under_water));
	color += vec3(0.49, 0.56, 0.65) * splash(at, TIME, length(VERTEX)) * (1.0 - under_water);
	float print_ink = boot_print(at, speck) * (1.0 - smoothstep(5.0, 12.0, length(VERTEX)));
	color = mix(color, vec3(0.24, 0.138, 0.111), print_ink * (0.56 + 0.21 * wet_ground) * (1.0 - snow_cover));
	ALBEDO = garden_albedo(color * boot_shade(world_position));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sunlight = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? garden_sun(LIGHT, INV_VIEW_MATRIX, TIME) : 1.0);
	float lit = smoothstep(-0.53, 0.91, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * (turf_fill(lit * sunlight, LIGHT_IS_DIRECTIONAL, ATTENUATION) + 0.81 * lit * sunlight);
}
