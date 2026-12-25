shader_type spatial;
render_mode cull_disabled, world_vertex_coords, alpha_to_coverage;
// Baked leaf shading is multiplied by each instance's tint.
// INSTANCE_CUSTOM: r is 1 if it turns in autumn, g picks which color, b is 1 for blossom
// trees, and a is 1 if it drops its leaves.
#include "meadow.gdshaderinc"

uniform float sway = 0.10;
/// 1 for firs, pines and cypresses: feathered needle sprays instead of round leaves.
uniform float needle = 0.0;

global uniform float autumn;
global uniform float bare;
global uniform float blossom;

const vec3 GOLD = vec3(0.86, 0.66, 0.29);
const vec3 RUST = vec3(0.74, 0.36, 0.22);
const vec3 BLOSSOM = vec3(0.91, 0.68, 0.73);

varying vec3 round_normal;
varying vec3 leaf_color;
varying float grain;
varying vec2 brush;
varying vec2 cross_brush;
varying float blade;
varying float distance_fade;

void vertex() {
	round_normal = normalize(NORMAL);
	blade = step(0.06, UV2.x);
	// A whole spray shares a fall time. Sample paint before applying wind.
	brush = VERTEX.xy + vec2(0.73, -0.48) * VERTEX.z;
	cross_brush = vec2(VERTEX.z, 0.73 * VERTEX.x - 0.48 * VERTEX.y);
	float has_dropped = step(UV.x * 0.98 + 0.01, bare * INSTANCE_CUSTOM.a);

	// Neighboring leaves turn at slightly different times.
	float turned = smoothstep(0.0, 0.5, autumn * 1.5 - UV.x * 0.5) * INSTANCE_CUSTOM.r;
	leaf_color = mix(COLOR.rgb, BLOSSOM * (0.76 + 0.3 * UV.x), blossom * INSTANCE_CUSTOM.b);
	leaf_color = mix(leaf_color, mix(GOLD, RUST, INSTANCE_CUSTOM.g), turned);
	grain = fract(UV.x * 7.0);
	float gust = wind_at(VERTEX.xz + VERTEX.y * 0.042, TIME);
	// Bend the free tips while the petioles follow the branch.
	float tip = blade * smoothstep(0.18, 1.0, UV2.x);
	float flutter = sin(TIME * 4.6 + UV.x * 31.0 + VERTEX.x);
	VERTEX += (vec3(0.8, 0.15, 0.55) + round_normal * tip * flutter * mix(0.36, 0.12, needle)) * gust * sway * UV.y;
	VERTEX = mix(VERTEX, MODEL_MATRIX[3].xyz, has_dropped);
}

// Overlapping dabs fill gaps between the modelled leaves. Jitter each
// impression and fade it at distance to keep the skyline quiet.
float dab(vec2 uv) {
	vec2 cell = floor(uv);
	float seed = hash21(cell);
	vec2 at = fract(uv) - 0.5;
	at.x += (seed - 0.5) * (0.23 + at.y * 0.82);
	at.y += (fract(seed * 17.0) - 0.5) * 0.19;
	// A pointed, leaning stroke with a pale shoulder and a shadow below.
	at.x *= 1.12 + abs(at.y) * 1.47;
	float body = 1.0 - smoothstep(0.086, 0.212, dot(at, at));
	return body * (seed * 0.64 - 0.34 + at.y * 0.74 + at.x * 0.29);
}

void fragment() {
	garden_position = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(round_normal, 0.0)).xyz);
	distance_fade = smoothstep(7.0, 31.0, length(VERTEX));
	float from_sky = normalize(round_normal).y * 0.5 + 0.5;
	// UV.x is a random value for each leaf.
	float wash = value_noise(brush * 2.5) - 0.5;
	float swipe = value_noise(vec2(brush.x - brush.y * 0.52, brush.y) * vec2(5.0, 10.0)) - 0.5;
	vec3 color = leaf_color * mix(vec3(0.80, 0.89, 0.99), vec3(1.02, 1.02, 1.01), from_sky);
	color *= 0.96 + 0.12 * UV.x + 0.16 * wash + 0.04 * swipe;
	color += vec3(0.045, 0.032, 0.012) * smoothstep(0.48, 0.96, from_sky + 0.26 * wash);
	color += vec3(0.031, 0.038, 0.026) * (1.0 - from_sky);
	vec2 patch_uv = vec2(brush.x + brush.y * 0.27, brush.y - brush.x * 0.28) * 4.8;
	float coverage = (1.0 - 0.75 * distance_fade) * (1.0 - blade) * (1.0 - smoothstep(0.14, 0.55, length(fwidth(patch_uv))));
	// Cross the strokes where the first projection runs along the surface.
	float angle = abs(dot(normalize(round_normal), normalize(vec3(-0.73,0.48,1.0))));
	float weight = smoothstep(0.08, 0.59, angle);
	// Break up the large strokes with overlapping leaf pairs in a second direction.
	vec2 jitter = mix(vec2(0.31, 0.12), vec2(-0.5, 0.47), swipe + 0.5);
	vec2 front = patch_uv + wash * 0.83 + jitter;
	vec2 side = cross_brush * 5.3 + 12.8 + jitter;
	mat2 tilt = mat2(vec2(1.19, 0.93), vec2(-0.93, 1.19));
	float marks = mix(dab(side), dab(front), weight);
	float overlap = mix(dab(tilt * side), dab(tilt * front), weight);
	marks = 0.65 * marks + 0.51 * overlap;
	marks += 0.32 * dab(patch_uv * 2.44 + vec2(swipe, wash));
	color *= 1.0 + coverage * (marks * 0.28 - 0.02);
	color += vec3(0.055, 0.044, 0.009) * coverage * marks;
	// Rounded leaves carry their own brush coordinates. Fade the fine
	// midrib and rim once they cover less than a few pixels.
	vec2 p = vec2((UV2.x - 0.55) / 0.43, (UV2.y - 0.5) / 0.48);
	float detail = (1.0 - distance_fade) * blade * (1.0 - smoothstep(0.065, 0.34, length(fwidth(p))));
	float daub = value_noise(p * vec2(2.8, 5.0) + 19.0 * UV.x) - 0.5;
	// A little asymmetry along the rolled edges. Keep the inner crown solid.
	float shoulder = p.y + 0.056 * sin(p.x * 7.0 + grain * 6.0);
	float taper = 1.02 + p.x * (0.14 + 0.42 * grain);
	float scallop = 0.064 * cos(12.0 * p.x + 2.0 * grain + p.y);
	float contour = p.x * p.x + shoulder * shoulder * (taper + scallop) + 0.07 * daub;
	float comb = 0.5;
	if (needle > 0.5) {
		// A pointed spray. Its needles sweep toward the tip, in fewer and broader tufts where
		// single needles would be too fine to draw, and closed far away.
		float along = (UV2.x - 0.12) / 0.86;
		float across = abs(p.y);
		float row = (along - across * 0.25) * 12.0 + grain * 3.0;
		float fine = fwidth(row);
		float tuft = 1.0 - abs(fract(row * 0.4) * 2.0 - 1.0);
		comb = mix(mix(0.1, 1.0, tuft), 0.5, smoothstep(0.5, 1.2, fine));
		comb = mix(1.0 - abs(fract(row) * 2.0 - 1.0), comb, smoothstep(0.16, 0.42, fine));
		float reach = smoothstep(-0.3, 0.3, along) * (1.0 - pow(clamp(along, 0.0, 1.0), 2.8));
		reach *= mix(0.42, 1.1, smoothstep(0.08, 0.72, comb));
		contour = 0.83 * across / max(reach, 0.02);
	}
	float feather = clamp(fwidth(contour), 0.014, 0.18 + 0.21 * distance_fade);
	ALPHA = 1.0 - blade * smoothstep(0.83 - feather, 0.83 + feather, contour);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA_ANTIALIASING_EDGE = 0.29;
	ALPHA_TEXTURE_COORDINATE = UV2 * 128.0;
	float edge = smoothstep(0.665, 0.84, contour) * (1.0 - 0.75 * needle);
	float midrib = (1.0 - smoothstep(0.0, 0.051, abs(p.y + 0.028 * sin(p.x * 4.0))))
		* (1.0 - smoothstep(0.24, 0.9, abs(p.x)));
	// Taper the secondary veins as they sweep from the midrib to the rim.
	float vein = p.x - 0.55 * abs(p.y) - 0.18 * p.y * p.y + 0.053 * daub;
	float width = mix(0.048, 0.014, smoothstep(0.0, 0.78, abs(p.y)));
	float fork = 1.0 - smoothstep(0.004, width, abs(fract(vein * 2.35 + 0.5) - 0.5) / 2.35);
	fork *= (1.0 - needle) * (1.0 - edge) * (1.0 - smoothstep(0.05, 0.72, abs(p.y)));
	color *= 1.0 + detail * (0.14 * daub + 0.16 * p.x - 0.055 * p.y);
	color += detail * vec3(0.086, 0.072, 0.022) * (edge * 0.91 + midrib * mix(1.28, 0.32, needle) + fork * 0.88 + 0.18 * daub);
	color *= 1.0 + needle * blade * (0.34 * comb - 0.17) * (1.0 - distance_fade);
	// Let distant leaf clusters read as a single warm, shaded crown.
	// Follow the resting branches so patches of light stay with the foliage in wind.
	float bough = value_noise(cross_brush * 0.84 + brush * 0.37 + wash * 0.13);
	float glow = smoothstep(0.24, 0.87, bough * 0.64 + from_sky * 0.52);
	vec3 hue = mix(vec3(0.89, 0.93, 1.03), mix(vec3(1.19, 1.06, 0.79), vec3(1.08, 1.04, 0.90), needle), glow);
	// Pull the outer sprays toward the shadow colour of their parent bough.
	color *= mix(vec3(1.0), hue, 0.27 + 0.62 * distance_fade);
	color *= 1.0 - blade * (0.05 + 0.08 * distance_fade) * (1.0 - glow);
	color += vec3(0.056, 0.042, 0.013) * glow * distance_fade * canopy_light;
	// Pockets of cool shade collect under each spray. Keep sky-facing tips warm.
	float pocket = (1.0 - glow) * (1.0 - from_sky) * (1.0 - distance_fade);
	color *= mix(vec3(1.0), vec3(0.76, 0.82, 0.94), pocket);
	float sun_tip = blade * detail * edge * smoothstep(0.52, 0.89, glow);
	color += vec3(0.092, 0.063, 0.009) * sun_tip * canopy_light;
	float rime = from_sky * (0.19 + 0.39 * sun_tip + 0.26 * smoothstep(0.48, 0.72, grain));
	color = mix(color, FROST, frost_cover * rime);
	// Green tips poke out of the snow on each spray.
	float needle_snow = 1.0 - needle * blade * max(0.5 * (1.0 - comb), 0.85 * smoothstep(0.5, 0.85, UV2.x + 0.18 * abs(p.y)));
	ALBEDO = mix(color, SNOW, snow_on(round_normal.y - 0.16 * needle, grain * mix(0.8, 0.25, needle)) * needle_snow);
	ALBEDO = garden_albedo(ALBEDO);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sunlight = (LIGHT_IS_DIRECTIONAL ? garden_sun(LIGHT, INV_VIEW_MATRIX, TIME) : 1.0);
	// Scatter sunlight through the leaves. Retain the stronger shadows
	// inside the crown, where the underlying branches meet.
	float facing = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.58, 0.71, facing);
	float sky = clamp(round_normal.y * 0.5 + 0.5, 0.0, 1.0);
	float through = LIGHT_IS_DIRECTIONAL ? mix(0.46, 0.59, blade) * (0.36 + 0.64 * sky) : 0.0;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// More sky reaches the outer crown than the understorey.
	lit = mix(lit, 1.0, 0.22 * sky * canopy_light);
#endif
	// At landscape scale, group the light across neighboring leaf faces.
	if (LIGHT_IS_DIRECTIONAL) {
		lit = mix(lit, 0.33 + 0.58 * sky, distance_fade * 0.52);
		through = mix(through, 0.53 + 0.22 * sky, distance_fade * 0.64);
	}
	float light = mix(ATTENUATION, 1.0, through) * sunlight;
	vec3 honey = vec3(1.0, 0.80, 0.46);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * garden_bounce(round_normal.y, lit * light) * 0.62;
	}
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * light * (0.065 + 0.935 * lit)
		* (1.0 + honey * (rim * 0.21 + 0.085 * blade * sky * canopy_light));
}
