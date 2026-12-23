shader_type spatial;
// The top of a garden bed. Each soil square is one pixel of "squares": R is moisture, G is
// how far it has been dug (0 rough, 0.5 dug, 1 raked) and B is nutrients.
#include "noise.gdshaderinc"
#include "season.gdshaderinc"

uniform sampler2D squares : filter_nearest, repeat_disable;
uniform sampler2D contact : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_black;
uniform sampler2D roots : filter_nearest, repeat_disable;
uniform vec2 grid = vec2(6.0, 3.0);
// Where the bed starts on the lawn, so no two beds have the same crumbs.
uniform vec2 corner = vec2(0.0);
uniform vec3 dry : source_color = vec3(0.485, 0.347, 0.28);
uniform vec3 wet : source_color = vec3(0.315, 0.218, 0.202);
uniform vec3 crust : source_color = vec3(0.545, 0.439, 0.302);
uniform vec3 weeds : source_color = vec3(0.45, 0.55, 0.30);

// 0 is the continuous bed, followed by clods, chunks and crumbs.
instance uniform float layer = 0.0;
varying vec2 at;
varying vec2 soil_world;
varying float relief;
varying float tint;

vec3 soil_at(vec2 uv) {
	// Blend a little across the borders, so squares meet without a hard line.
	vec2 cell = uv * grid;
	cell += (vec2(value_noise(cell * 5.0), value_noise(cell * 5.0 + 9.0)) - 0.5) * 0.25;
	vec2 middle = floor(cell) + 0.5;
	vec2 offset = cell - middle;
	vec2 blend = smoothstep(0.38, 0.5, abs(offset)) * 0.5;
	vec2 next = sign(offset);
	vec3 here = texture(squares, middle / grid).rgb;
	vec3 across = texture(squares, clamp((middle + vec2(next.x, 0.0)) / grid, 0.5 / grid, 1.0 - 0.5 / grid)).rgb;
	vec3 along = texture(squares, clamp((middle + vec2(0.0, next.y)) / grid, 0.5 / grid, 1.0 - 0.5 / grid)).rgb;
	return mix(mix(here, across, blend.x), along, blend.y * (1.0 - blend.x));
}

// Root influence and the little mound above a newly sown seed.
vec2 root_at(vec2 uv) {
	vec4 root = textureLod(roots, uv, 0.0);
	float d = distance(uv * grid, root.xy);
	return root.ba * (1.0 - smoothstep(vec2(0.035, 0.0), vec2(0.21, 0.107), vec2(d)));
}

float bed_height(vec2 uv, float dug, vec2 root) {
	vec2 spot = uv * grid + corner;
	float broken = 1.0 - abs(2.0 * dug - 1.0);
	float rake = max(0.0, dug * 2.0 - 1.0);
	float drift = value_noise(spot * 3.5);
	float ridge = 0.5 - 0.5 * cos(spot.y * TAU * 2.0 + (drift - 0.5) * 1.4);
	float surface = (drift - 0.5) * (0.045 + 0.087 * broken)
		+ 0.026 * value_noise(spot * 11.0) + (0.086 * ridge - 0.016) * rake;
	vec2 margin = min(uv, 1.0 - uv) * grid;
	return mix(surface, 0.037 + 0.075 * root.y, root.x) * smoothstep(0.0, 0.13, min(margin.x, margin.y));
}

#include "droplets.gdshaderinc"

void vertex() {
	at = UV;
	tint = 1.0;
	if (layer > 0.5) {
		at = INSTANCE_CUSTOM.xy;
		tint = INSTANCE_CUSTOM.w;
	}
	vec2 root = root_at(at);
	float dug = soil_at(at).g;
	float base = bed_height(at, dug, root);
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
		float scale = min(clearance, loose * (1.0 - root.x * 0.79));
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
	vec2 spot = at * grid + corner;
	vec2 root = root_at(at);
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 paper = world.xz + world.y * vec2(0.63, -0.72);
	float wash = value_noise(paper * 6.5);
	// Sample through the clods so a patch never stretches down a steep face.
	float brush = layer > 0.5 ? volume_noise(world * 32.0 + wash)
		: pigment_noise(paper * vec2(24.0, 39.0) + wash);
	float close = 1.0 - smoothstep(0.3, 1.05, length(fwidth(world * 92.0)));
	float grain = layer > 0.5 ? volume_noise(world * 92.0 + brush)
		: value_noise(paper * 92.0 + brush);
	float fleck = mix(0.5, grain, close);
	float worked = smoothstep(0.0, 0.49, soil.g);
	float weeds_here = (1.0 - worked) * smoothstep(0.54, 0.72, value_noise(spot * 4.5 + 4.0) * 0.75 + brush * 0.25);
	vec3 bare = mix(mix(garden_pigment(crust), garden_pigment(dry), worked), garden_pigment(weeds), weeds_here * 0.84);
	float damp = smoothstep(0.12, 0.77, soil.r + 0.13 * (wash - 0.5) - 0.49 * relief);
	vec3 color = mix(bare, garden_pigment(wet) * (1.0 + weeds_here * 0.5), damp);
	float up = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
	if (layer > 0.5) {
		color *= mix(vec3(0.76, 0.7, 0.71), vec3(1.29, 1.23, 1.19), tint);
		color *= mix(COLOR.rgb, vec3(COLOR.r), 0.84) * (0.88 + 0.22 * smoothstep(0.1, 1.0, up));
	} else {
		vec3 shade = texture(contact, at).rgb;
		float broken = 1.0 - abs(2.0 * soil.g - 1.0);
		vec3 strength = vec3(0.07 + 0.46 * broken + 0.17 * soil.g, 0.14 + 0.28 * worked, 0.26);
		color *= 1.0 - min(0.59, dot(shade * mix(shade, vec3(1.0), 0.29), strength)) * (1.0 - root.x);
		color *= 0.55 + 0.27 * wash + 0.29 * smoothstep(-0.01, 0.075, relief);
	}
	// Keep raked channels legible even after the soil has been watered.
	float rake = max(0.0, 2.0 * soil.g - 1.0);
	color *= mix(1.0, 0.67 + 0.39 * smoothstep(0.0, 0.08, relief), rake);
	// Round broken clods with a broad ochre shoulder and cool, moist seams.
	float clump = brush + 0.15 * (fleck - 0.5);
	float shoulder = smoothstep(0.56, 0.65, clump);
	float seam = 1.0 - smoothstep(0.28, 0.37, clump);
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
	color *= mix(vec3(1.0), vec3(0.74, 0.62, 0.79), pocket);
	color += vec3(0.034, 0.019, 0.007) * shoulder * worked * (1.0 - damp) * max(up, 0.0);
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
	color *= mix(vec3(1.0), vec3(0.49, 0.45, 0.56), max(board, root.x - root.y));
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
