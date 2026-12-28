shader_type spatial;
// Plain painted surfaces: gnomes, buildings, rocks and tools.

#include "noise.gdshaderinc"
#include "season.gdshaderinc"

uniform vec3 color : source_color = vec3(0.8);
uniform vec3 glow : source_color = vec3(0.0);
uniform bool glazed = false;
uniform float glow_strength = 0.0;
// Flames glow in their own painted colors.
uniform bool painted_glow = false;
// Darkens the lower part of tall shapes a little, like painted ambient shade.
// Gnomes and the things they carry stay clear of snow.
instance uniform float sheltered = 0.0;
instance uniform vec2 wood_half = vec2(0.0);
instance uniform float thins_out = 0.0;
uniform float grounding : hint_range(0.0, 1.0) = 0.15;

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

#include "model_light.gdshaderinc"
#include "timber.gdshaderinc"

void fragment() {
	garden_position = world_position;
	if (thins_out > 0.5 && is_thinned(world_position, FRAGCOORD.xy)) {
		discard;
	}
	vec3 world_normal = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	// Shapes drawn many times bring their own tint.
	ALBEDO = garden_pigment(color) * COLOR.rgb * (1.0 - grounding * (0.5 - world_normal.y * 0.5));
	if (glazed) {
		// Reflected sky above the orchard, on the outside of the lit glass.
		vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
		float leaves = pigment_noise(ray.xz * 13.0 + world_position.xz * 0.4);
		float sky = smoothstep(-0.09, 0.26, ray.y + 0.13 * (leaves - 0.5));
		vec3 reflection = mix(vec3(0.267, 0.328, 0.254), vec3(0.52, 0.68, 0.77), sky);
		float streak = 1.0 - smoothstep(0.013, 0.038, abs(ray.x + ray.y * 0.47 - 0.15));
		reflection += vec3(0.12, 0.119, 0.109) * streak * sky;
		ALBEDO = mix(ALBEDO, reflection, 0.68 * (1.0 - smoothstep(0.0, 1.0, glow_strength)));
	}
	if (wood_half.x > 0.0) {
		// The fused bed has no UVs. Follow the nearest rail and turn up the posts.
		vec2 rail = wood_half - abs(world_position.xz - MODEL_MATRIX[3].xz);
		vec2 plank = rail.x < rail.y ? world_position.zx : world_position.xz;
		float along = plank.x;
		float across = world_position.y + 0.82 * plank.y;
		// The board face ends 0.16 m past the soil. The outer
		// faces of the intermediate uprights stand proud of that line.
		if (max(rail.x, rail.y) < 0.05 || min(rail.x, rail.y) < -0.177) {
			along = world_position.y;
			across = plank.x + plank.y;
		}
		float warp = value_noise(vec2(along * 1.5, across * 4.0));
		// Wavy fibres wrap around occasional small knots in the oak.
		vec2 wood = vec2(along * 0.64, across * 3.6);
		vec2 cell = floor(wood);
		vec2 local = fract(wood) - 0.5;
		local.x += (hash21(cell) - 0.5) * 0.52;
		float knot = length(local * vec2(2.2, 1.0));
		float burl = step(0.46, hash21(cell + 3.0)) * (1.0 - smoothstep(0.04, 0.31, knot));
		float streak = pigment_noise(vec2(along * 0.8, across * 29.0 + warp * 1.24 + burl * 1.7));
		ALBEDO *= 1.0 - burl * (0.115 + 0.046 * cos(knot * 60.0));
		float detail = 1.0 - smoothstep(0.005, 0.024, fwidth(across));
		float scuff = mix(0.5, value_noise(vec2(along * 6.0, across * 69.0 + warp * 3.0)), detail);
		float fibre = value_noise(vec2(along * 1.7, across * 15.0 + 0.79 * warp + burl));
		ALBEDO *= vec3(1.04, 1.11, 1.18) * (0.735 + streak * 0.23 + warp * 0.103 + scuff * 0.06 + fibre * 0.124);
		ALBEDO = mix(oak_tone(ALBEDO), vec3(0.94, 0.74, 0.52), 0.14);
		float phase = across * 218.0 + warp * 11.0 + burl * 15.0 + scuff * 2.7;
		ALBEDO *= 1.0 + cut_fibre(phase, smoothstep(0.28, 0.64, scuff + 0.37 * (fibre - 0.5)));
		float worn = smoothstep(0.22, 0.93, world_normal.y + (warp - 0.5) * 0.22);
		// The lower board absorbs damp soil, leaving a broken ochre line above it.
		float earth = 1.0 - smoothstep(0.02, 0.146, world_position.y + 0.062 * (fibre - 0.5));
		ALBEDO *= mix(vec3(1.0), vec3(0.68, 0.53, 0.48), earth * (0.65 + 0.35 * wet_ground));
		ALBEDO += vec3(0.093, 0.071, 0.047) * worn;
		ALBEDO *= 0.96 + 0.075 * smoothstep(0.29, 0.73, fibre + 0.21 * (streak - 0.5));
		// Blend the bevel normals towards the sky for a softer lit edge.
		NORMAL = normalize(NORMAL + VIEW_MATRIX[1].xyz * 0.13);
	}
	float grain = value_noise(world_position.xz * 3.0);
	ALBEDO *= 1.0 - wet_ground * 0.12 * (1.0 - sheltered);
	ALBEDO = mix(ALBEDO, SNOW, snow_on(world_normal.y, grain * 0.8) * (1.0 - sheltered));
	ALBEDO = garden_albedo(ALBEDO);
	EMISSION = glow * glow_strength * (painted_glow ? COLOR.rgb : vec3(1.0));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sunlight = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? garden_sun(LIGHT, INV_VIEW_MATRIX, TIME) : 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * model_light(NORMAL, LIGHT, VIEW, VIEW_MATRIX[1].xyz,
		sunlight, LIGHT_IS_DIRECTIONAL, 0.22);
}
