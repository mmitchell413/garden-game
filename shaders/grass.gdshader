shader_type spatial;
render_mode cull_disabled, world_vertex_coords, alpha_to_coverage;
// Tufts of blades that sway and lean away from passing gnomes. UV.y runs root to tip.
#include "meadow.gdshaderinc"


uniform sampler2D contacts : hint_default_black, filter_linear, repeat_disable;
uniform float ground_size = 128.0;
uniform float sway = 0.22;
uniform float push_radius = 1.0;
uniform float fade_distance = 46.0;
// What is built on each square of the lawn: 0 nothing, 1 stepping stones, more for the rest.
uniform sampler2D built : filter_nearest, repeat_disable;
uniform vec2 built_half = vec2(14.4, 9.6);
// Where decorations keep the grass down, over the whole land.
uniform sampler2D stood : hint_default_black, filter_linear, repeat_disable;

varying vec3 blade_color;
varying float brush_phase;

void vertex() {
	vec2 root = MODEL_MATRIX[3].xz;
	float bend = UV.y * UV.y;
	float height = VERTEX.y - MODEL_MATRIX[3].y;

	float lawn = INSTANCE_CUSTOM.r;
	brush_phase = fract(INSTANCE_CUSTOM.g + UV2.x * 1.145);
	// Alternate young upright leaves and longer arching blades within a tuft.
	float curl = brush_phase - 0.5;
	VERTEX.xz += (VERTEX.xz - root) * curl * 0.58 * bend;
	VERTEX.y -= height * curl * 0.36 * bend;
	// Short lawn blades stand more upright. Wind and footsteps act afterwards.
	VERTEX.xz = mix(VERTEX.xz, root, 0.17 * lawn * UV.y);
	vec2 lean = vec2(0.8, 0.55) * wind_at(root, TIME) * sway;
	for (int i = 0; i < MAX_GNOMES; i++) {
		vec2 away = root - gnomes[i].xz;
		float reach = length(away);
		float push = (1.0 - smoothstep(0.15, push_radius, reach)) * gnomes[i].w;
		push *= 1.0 - smoothstep(0.4, 1.2, abs(MODEL_MATRIX[3].y - gnomes[i].y));
		lean += away / max(reach, 0.01) * push * 0.75;
	}
	VERTEX.xz += lean * bend * (0.18 + height);
	VERTEX.y -= dot(lean, lean) * bend * height * 0.7;

	// Shrink into the ground with distance instead of popping.
	float far = smoothstep(fade_distance * 0.75, fade_distance, distance(root, CAMERA_POSITION_WORLD.xz));
	VERTEX.y -= far * (height + 0.05);

	// Snow bends the grass down and buries the shortest of it.
	float tuft = smoothstep(0.18, 0.78, value_noise(root * 1.8));
	VERTEX.y -= ((1.0 - tuft) * 0.31 + lawn * (0.24 - 0.18 * tuft)) * height;
	float buried = smoothstep(0.1, 1.0, snow_cover) * 0.6;
	VERTEX.y -= buried * height;
	VERTEX.y -= under_snowfield(root) * (height + 0.05);

	// No grass grows under beds and paths, and it is short between stepping stones.
	vec2 square = root / (built_half * 2.0) + 0.5;
	if (square == clamp(square, 0.0, 1.0)) {
		float there = textureLod(built, square, 0.0).r;
		// The slab already has its own grass fringe. Suppress tufts at
		// its centre while leaving the gaps between stones soft.
		vec2 tile = fract(square * vec2(textureSize(built, 0))) - 0.5;
		float under = 1.0 - smoothstep(0.31, 0.48, length(tile));
		VERTEX.y -= (there > 1.5 ? 1.2 : there * (0.26 + 0.74 * under)) * height;
	}

	VERTEX.y -= textureLod(stood, root / ground_size + 0.5, 0.0).r * (height + 0.05);

	vec3 base = meadow_color(root, lawn);
	// Cool root shadows give way to yellow-green sunlit tips.
	vec3 root_wash = base * vec3(0.68, 0.75, 0.84);
	vec3 tip_wash = base * vec3(1.13, 1.1, 0.92) + vec3(0.072, 0.061, 0.014);
	blade_color = mix(root_wash, tip_wash, smoothstep(0.0, 1.0, UV.y));
	blade_color *= 0.87 + brush_phase * 0.12 + 0.13 * tuft;
	blade_color *= mix(vec3(0.86, 0.98, 1.12), vec3(1.08, 1.0, 0.86), brush_phase);
	// Meet the same ground wash at the foot of the blade.
	blade_color = mix(base * 0.79, blade_color, smoothstep(0.0, 0.56, UV.y));
	if (UV.x > 1.5) {
		blade_color *= vec3(0.73, 0.89, 0.95);
	}
	vec2 shade = textureLod(contacts, root / ground_size + 0.5, 0.0).rg;
	blade_color *= dapple(root, shade.g, TIME) * mix(vec3(1.0), vec3(0.65, 0.59, 0.73), shade.r);
	blade_color *= 1.0 - wet_ground * 0.12;
	blade_color = mix(blade_color, FROST, frost_cover * UV.y * 0.65);
	blade_color = mix(blade_color, SNOW, snow_on(1.0, INSTANCE_CUSTOM.g * 0.5) * (0.45 + 0.55 * UV.y));
}

void fragment() {
	garden_position = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Lift the normals toward the sky but retain the tilt of individual blades.
	vec3 up = VIEW_MATRIX[1].xyz;
	vec3 blade = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = normalize(mix(up, blade, 0.09 + 0.27 * UV.y));
	// Vary the curve of each brush stroke without moving its root.
	float rise = UV.y;
	float across = 2.0 * UV.x - 1.0 + (brush_phase - 0.5) * 1.03 * rise * (1.0 - rise);
	float width = 0.46 + 0.125 * brush_phase + 0.13 * sin(3.14 * rise) - 0.16 * rise;
	float edge = width * width * (1.0 - rise * rise * rise) - across * across;
	bool clover = UV.x > 1.5;
	if (clover) {
		across = 2.0 * UV.x - 5.0;
		float y = (rise - 0.62) / 0.38;
		y += 0.18 * exp(-32.0 * across * across) * max(y, 0.0);
		edge = max(0.004 - step(0.4, rise) - across * across, 0.89 - y*y - across*across * (1.12 - 0.47*y));
	}
	float detail = smoothstep(0.0, 0.36, rise) * (1.0 - smoothstep(0.055, 0.31, length(fwidth(UV))));
	// Limit coverage feathering to the silhouette so thin blades stay opaque.
	float feather = clamp(1.25 * fwidth(edge), 0.022, 0.43);
	ALPHA = smoothstep(-feather, feather, edge);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA_ANTIALIASING_EDGE = 0.4;
	ALPHA_TEXTURE_COORDINATE = UV * 128.0;
	// Let the crease taper into the point. Keep a quiet side opposite it.
	float fold = across + 0.08 * (brush_phase - 0.5) * sin(3.14 * rise);
	float vein = 1.0 - smoothstep(0.005, mix(0.105, 0.024, rise), abs(fold));
	if (clover) {
		float chevron = abs(rise - 0.53 - (0.18 + 0.09 * brush_phase) * abs(across) + 0.053 * across * across + 0.036 * brush_phase);
		vein += (0.86 + 0.64 * brush_phase) * (1.0 - smoothstep(0.012, 0.047, chevron)) * (1.0 - smoothstep(0.38, 0.72, abs(across)));
	}
	float rim = (1.0 - smoothstep(0.0, 0.085, edge)) * smoothstep(-0.25, 0.2, across);
	float flank = smoothstep(-0.09, 0.06, fold) - 0.5;
	vec3 painted = blade_color * (0.975 + 0.076 * across + detail * 0.15 * flank);
	ALBEDO = painted + blade_color * vec3(0.21, 0.16, 0.035) * detail * (0.68 * vein + 0.52 * rim);
	ALBEDO = garden_albedo(ALBEDO);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

// Match the turf at the roots, then let narrow tips scatter low sunlight.
void light() {
	float sunlight = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? garden_sun(LIGHT, INV_VIEW_MATRIX, TIME) : 1.0);
	float facing = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.53, 0.91, facing);
	vec3 fill = turf_fill(lit * sunlight, LIGHT_IS_DIRECTIONAL, ATTENUATION);
	vec3 glow = vec3(0.12, 0.091, 0.042) * UV.y * (1.0 - lit);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * (fill + (0.81 * lit + glow) * sunlight);
}
