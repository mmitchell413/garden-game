shader_type spatial;
render_mode cull_disabled, world_vertex_coords, alpha_to_coverage;
// Tufts of blades that sway and lean away from passing gnomes. UV.y runs root to tip.
#include "meadow.gdshaderinc"
#include "toon_light.gdshaderinc"

const int MAX_GNOMES = 4;
// xyz is the position and w is 1 while that gnome is present.
uniform vec4 gnomes[MAX_GNOMES];
uniform sampler2D contacts : hint_default_black, filter_linear, repeat_disable;
uniform float ground_size = 128.0;
uniform float sway = 0.22;
uniform float push_radius = 1.0;
uniform float fade_distance = 46.0;
// What is built on each square of the lawn: 0 nothing, 1 stepping stones, more for the rest.
uniform sampler2D built : filter_nearest, repeat_disable;
uniform vec2 built_half = vec2(14.4, 9.6);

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
	VERTEX.xz = mix(VERTEX.xz, root, 0.12 * lawn * UV.y);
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
	VERTEX.y -= (1.0 - tuft) * 0.30 * height;
	float buried = smoothstep(0.1, 1.0, snow_cover) * 0.6;
	VERTEX.y -= buried * height;

	// No grass grows under beds and paths, and it is short between stepping stones.
	vec2 square = root / (built_half * 2.0) + 0.5;
	if (square == clamp(square, 0.0, 1.0)) {
		float there = textureLod(built, square, 0.0).r;
		VERTEX.y -= (there > 1.5 ? 1.2 : there * 0.26) * height;
	}

	vec3 base = meadow_color(root, lawn);
	// Cool root shadows give way to yellow-green sunlit tips.
	vec3 root_wash = base * vec3(0.55, 0.65, 0.69);
	vec3 tip_wash = base * vec3(1.03, 1.045, 0.94) + vec3(0.049, 0.038, 0.008);
	blade_color = mix(root_wash, tip_wash, smoothstep(0.0, 1.0, UV.y));
	blade_color *= 0.71 + brush_phase * 0.25 + 0.24 * tuft;
	blade_color *= mix(vec3(0.86, 0.98, 1.12), vec3(1.08, 1.0, 0.86), brush_phase);
	// Meet the same ground wash at the foot of the blade.
	blade_color = mix(base * 0.8, blade_color, smoothstep(0.0, 0.42, UV.y));
	if (UV.x > 1.5) {
		blade_color *= vec3(0.62, 0.87, 0.95);
	}
	vec2 shade = textureLod(contacts, root / ground_size + 0.5, 0.0).rg;
	blade_color *= dapple(root, shade.g, TIME) * mix(vec3(1.0), vec3(0.81, 0.74, 0.87), shade.r);
	blade_color *= 1.0 - wet_ground * 0.12;
	blade_color = mix(blade_color, FROST, frost_cover * UV.y * 0.65);
	blade_color = mix(blade_color, SNOW, snow_on(1.0, INSTANCE_CUSTOM.g * 0.5) * (0.45 + 0.55 * UV.y));
}

void fragment() {
	// Blades are lit like the ground beneath them, which keeps the meadow soft.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	// Vary the curve of each brush stroke without moving its root.
	float rise = UV.y;
	float across = 2.0 * UV.x - 1.0 + (brush_phase - 0.5) * 1.03 * rise * (1.0 - rise);
	float width = 0.49 + 0.16 * brush_phase + 0.22 * sin(3.14 * rise) + 0.07 * rise;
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
	float feather = clamp(fwidth(edge), 0.016, 0.36);
	ALPHA = smoothstep(-feather, feather, edge);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA_ANTIALIASING_EDGE = 0.4;
	ALPHA_TEXTURE_COORDINATE = UV * 128.0;
	float vein = 1.0 - smoothstep(0.0, 0.18, abs(across + 0.04));
	if (clover) {
		vein += 2.1 * (1.0 - smoothstep(0.018, 0.09, abs(rise - 0.52 - 0.24 * abs(across))));
	}
	float rim = 1.0 - smoothstep(0.0, 0.14, edge);
	float streak = 0.0;
	if (detail > 0.0) {
		streak = detail * (value_noise(vec2(across * 3.4 + brush_phase * 6.0, rise * 2.4)) - 0.5);
	}
	vec3 painted = blade_color * (0.965 + 0.088 * across + 0.14 * streak);
	ALBEDO = mix(painted, blade_color * vec3(1.24, 1.16, 0.97), detail * (0.48 * vein + 0.47 * rim));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
