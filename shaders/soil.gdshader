shader_type spatial;
// The top of a garden bed: loose earth with holes and mounds wherever they were made. Each
// soil square is one pixel of "squares": R is moisture and B is nutrients.
#include "noise.gdshaderinc"
#include "season.gdshaderinc"

uniform sampler2D squares : filter_nearest, repeat_disable;
uniform sampler2D contact : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_black;
uniform sampler2D roots : filter_nearest, repeat_disable;
uniform vec2 grid = vec2(6.0, 3.0);
// Where the bed starts on the lawn, so no two beds have the same crumbs.
uniform vec2 corner = vec2(0.0);
uniform vec3 dry : source_color = vec3(0.42, 0.312, 0.24);
uniform vec3 wet : source_color = vec3(0.288, 0.198, 0.158);

// 0 is the continuous bed, followed by clods, chunks and crumbs.
instance uniform float layer = 0.0;
varying vec2 at;
varying vec2 soil_world;
varying float relief;
varying float tint;

vec3 soil_at(vec2 uv) {
	// Water spreads, so nothing shows where one square ends and the next begins.
	vec2 cell = uv * grid - 0.5;
	cell += (vec2(value_noise(cell * 3.0), value_noise(cell * 3.0 + 9.0)) - 0.5) * 0.3;
	vec2 first = floor(cell);
	vec2 share = smoothstep(0.0, 1.0, cell - first);
	vec2 low = clamp(first, vec2(0.0), grid - 1.0) + 0.5;
	vec2 high = clamp(first + 1.0, vec2(0.0), grid - 1.0) + 0.5;
	vec3 near = mix(texture(squares, low / grid).rgb, texture(squares, vec2(high.x, low.y) / grid).rgb, share.x);
	vec3 far = mix(texture(squares, vec2(low.x, high.y) / grid).rgb, texture(squares, high / grid).rgb, share.x);
	return mix(near, far, share.y);
}

// How loose the earth is, between clods at 0.5 and raked at 1.
const float DUG = 0.76;

// How much a root clears the soil, the little mound above a newly sown seed, and how deep
// into a hole this is, with its thrown-up rim below zero.
vec3 root_at(vec2 uv) {
	vec4 root = textureLod(roots, uv, 0.0);
	float d = distance(uv * grid, root.xy);
	float mound = step(0.75, root.a) * (1.0 - smoothstep(0.0, 0.107, d));
	float is_hole = step(0.25, root.a) * (1.0 - step(0.75, root.a));
	float clear = 1.0 - mix(smoothstep(0.035, 0.21, d), smoothstep(0.23, 0.33, d), is_hole);
	float ragged = d + 0.045 * (value_noise((uv * grid + corner) * 13.0) - 0.5);
	float hole = is_hole * (1.0 - smoothstep(0.1, 0.19, ragged));
	float rim = is_hole * smoothstep(0.15, 0.22, ragged) * (1.0 - smoothstep(0.23, 0.34, ragged));
	return root.b * vec3(clear, mound, hole - 0.2 * rim);
}

float bed_height(vec2 uv, vec3 root) {
	vec2 spot = uv * grid + corner;
	float drift = value_noise(spot * 3.5);
	float surface = (drift - 0.5) * 0.09 + 0.03 * value_noise(spot * 11.0) + 0.03 * value_noise(spot * 6.0 + 5.0);
	vec2 margin = min(uv, 1.0 - uv) * grid;
	float ground = mix(surface, 0.037 + 0.075 * root.y, root.x);
	return (ground - 0.3 * root.z) * smoothstep(0.0, 0.13, min(margin.x, margin.y));
}

#include "droplets.gdshaderinc"

void vertex() {
	at = UV;
	tint = 1.0;
	if (layer > 0.5) {
		at = INSTANCE_CUSTOM.xy;
		tint = INSTANCE_CUSTOM.w;
	}
	vec3 root = root_at(at);
	float dug = DUG;
	float base = bed_height(at, root);
	relief = base;
	if (layer > 0.5) {
		float radius = INSTANCE_CUSTOM.z;
		float broken = 1.0 - abs(2.0 * dug - 1.0);
		float rake = max(0.0, dug * 2.0 - 1.0);
		// Leave large fragments buried in compacted soil. Raking breaks up
		// the large clods but leaves a loose layer of smaller chunks.
		float loose = layer < 1.5 ? 0.39 + 0.75 * broken + 0.56 * rake
			: (layer < 2.5 ? 0.6 + 0.46 * broken + 0.43 * rake : 0.68 + 0.32 * dug);
		vec2 edge = min(at, 1.0 - at) * grid * 1.6;
		float clearance = min(1.0, min(edge.x, edge.y) / (1.19 * radius));
		float scale = min(clearance, loose * (1.0 - max(root.x * 0.79, smoothstep(0.0, 0.3, root.z))));
		VERTEX *= scale;
		// A few larger, darker clods stand above a bed of finer crumbs.
		VERTEX.y *= 0.99 - 0.13 * tint + 0.09 * broken;
		VERTEX.y -= scale * (0.30 - tint * 0.14);
		relief += VERTEX.y * radius;
		VERTEX.y += base / radius;
	} else {
		VERTEX.y += base;
	}
	soil_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

#include "model_light.gdshaderinc"

void fragment() {
	garden_position = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 soil = soil_at(at);
	vec3 root = root_at(at);
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 paper = world.xz + world.y * vec2(0.63, -0.72);
	float wash = value_noise(paper * 6.5);
	// Sample through the clods so a patch never stretches down a steep face.
	bool is_solid = layer > 0.5 || abs(root.z) > 0.01;
	float brush = is_solid ? volume_noise(world * 32.0 + wash)
		: pigment_noise(paper * vec2(29.0, 33.0) + wash);
	float close = 1.0 - smoothstep(0.3, 1.05, length(fwidth(world * 92.0)));
	float grain = is_solid ? volume_noise(world * 92.0 + brush)
		: value_noise(paper * 92.0 + brush);
	float fleck = mix(0.5, grain, close);
	vec3 bare = garden_pigment(dry);
	float damp = smoothstep(0.12, 0.77, soil.r + 0.13 * (wash - 0.5) - 0.49 * relief);
	vec3 color = mix(bare, garden_pigment(wet), damp);
	float up = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
	if (layer > 0.5) {
		color *= mix(vec3(0.8, 0.77, 0.75), vec3(1.24, 1.21, 1.17), tint);
		color *= mix(COLOR.rgb, vec3(COLOR.r), 0.84) * (0.88 + 0.22 * smoothstep(0.1, 1.0, up));
	} else {
		vec3 shade = texture(contact, at).rgb;
		float broken = 1.0 - abs(2.0 * DUG - 1.0);
		vec3 strength = vec3(0.07 + 0.46 * broken + 0.17 * DUG, 0.42, 0.26);
		color *= 1.0 - min(0.59, dot(shade * mix(shade, vec3(1.0), 0.29), strength)) * (1.0 - root.x);
		color *= 0.55 + 0.27 * wash + 0.29 * smoothstep(-0.01, 0.075, relief);
	}
	// Round broken clods with a broad ochre shoulder and cool, moist seams.
	float clump = brush + 0.15 * (fleck - 0.5);
	float shoulder = smoothstep(0.46, 0.76, clump);
	float seam = 1.0 - smoothstep(0.2, 0.46, clump);
	float broad = 0.715 + 0.19 * wash + 0.26 * brush + 0.09 * fleck;
	broad += close * (0.086 * shoulder - 0.135 * seam);
	color *= broad * mix(vec3(0.88, 0.81, 0.85), vec3(1.09, 1.015, 0.95), smoothstep(-0.08, 0.92, up));
	color = mix(color, color * vec3(0.83, 0.88, 0.95), damp * (1.0 - 0.48 * wash));
	float grit = smoothstep(0.74, 0.83, fleck + 0.16 * (wash - 0.5)) * shoulder;
	color += vec3(0.102, 0.071, 0.043) * grit * close * max(up, 0.0);
	vec2 margin = min(at, 1.0 - at) * grid;
	float wall = min(margin.x, margin.y);
	float board = 1.0 - smoothstep(0.0, 0.22, wall + (brush - 0.5) * 0.08);
	// Warm dry shoulders above plum-coloured pockets. Compost stays in the hollows.
	float pocket = clamp(seam * (0.36 + 0.45 * damp) + board * 0.27, 0.0, 1.0);
	color *= mix(vec3(1.0), vec3(0.74, 0.67, 0.66), pocket);
	color += vec3(0.034, 0.019, 0.007) * shoulder * (1.0 - damp) * max(up, 0.0);
	if (layer < 0.5) {
		// A forked root or a short, square-ended piece of straw, aligned to the soil.
		vec2 cell = paper * 5.3;
		float seed = hash21(floor(cell));
		vec2 q = fract(cell) - 0.5;
		vec2 dir = vec2(cos(seed * TAU), sin(seed * TAU));
		q = vec2(dot(q, dir), dot(q, vec2(-dir.y, dir.x)));
		float straw = step(0.91, seed);
		float spine = q.y + (1.0 - straw) * (0.048 * sin(q.x * 11.0) + 0.19 * q.x);
		float fork = abs(spine - 0.51 * q.x) + max(0.0, abs(q.x - 0.095) - 0.095);
		float line = min(abs(spine), fork + 0.3 * straw);
		float width = mix(0.024 - 0.04 * q.x, 0.033, straw);
		float fibre = (1.0 - smoothstep(width * 0.44, width + 0.013, line)) * (1.0 - smoothstep(0.27, 0.34, abs(q.x)));
		float show = smoothstep(0.77, 0.89, seed) * smoothstep(0.22, 0.49, brush);
		color = mix(color, vec3(0.42, 0.24, 0.094) * (1.0 - damp * 0.56), fibre * show * close * (0.21 + 0.42 * soil.b));
	}
	color *= mix(vec3(1.0), vec3(0.5, 0.45, 0.45), max(board, max(root.x - root.y, 0.0) * step(root.z, 0.0)));
	// Fresh, darker earth down in a hole,
	color *= mix(vec3(1.0), vec3(0.2, 0.16, 0.17), smoothstep(0.0, 0.55, root.z));
	// and loose crumbs thrown up around it.
	color *= mix(vec3(1.0), vec3(1.38, 1.3, 1.2), smoothstep(0.02, 0.18, -root.z));
	color = mix(color, FROST, frost_cover * 0.35 * brush);
	color += vec3(0.39, 0.42, 0.45) * splash(soil_world, TIME, length(VERTEX)) * max(up, 0.0);
	ALBEDO = mix(color, SNOW, snow_on(up, 0.6 - 2.0 * relief + 0.24 * (wash - 0.5)));
	ALBEDO = garden_albedo(ALBEDO);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sunlight = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? garden_sun(LIGHT, INV_VIEW_MATRIX, TIME) : 1.0);
	float diffuse = smoothstep(-0.48, 0.85, dot(NORMAL, LIGHT));
	vec3 bounce = LIGHT_IS_DIRECTIONAL ? garden_bounce(dot(NORMAL, VIEW_MATRIX[1].xyz), diffuse * sunlight) : vec3(0.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * ((0.09 + 0.87 * diffuse) * sunlight + 0.72 * bounce);
}
