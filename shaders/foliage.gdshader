shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
// Baked leaf shading is multiplied by each instance's tint.
// INSTANCE_CUSTOM: r is 1 if it turns in autumn, g picks which color, b is 1 for blossom
// trees, and a is 1 if it drops its leaves.
#include "meadow.gdshaderinc"

uniform float sway = 0.10;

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

void vertex() {
	round_normal = normalize(NORMAL);
	blade = step(0.06, UV2.x);
	// A whole spray shares a fall time. Sample paint before applying wind.
	brush = VERTEX.xy + vec2(0.73, -0.48) * VERTEX.z;
	cross_brush = vec2(VERTEX.z, 0.73 * VERTEX.x - 0.48 * VERTEX.y);
	float has_dropped = step(UV.x * 0.98 + 0.01, bare * INSTANCE_CUSTOM.a);
	VERTEX = mix(VERTEX, MODEL_MATRIX[3].xyz, has_dropped);

	// Neighboring leaves turn at slightly different times.
	float turned = smoothstep(0.0, 0.5, autumn * 1.5 - UV.x * 0.5) * INSTANCE_CUSTOM.r;
	leaf_color = mix(COLOR.rgb, BLOSSOM * (0.76 + 0.3 * UV.x), blossom * INSTANCE_CUSTOM.b);
	leaf_color = mix(leaf_color, mix(GOLD, RUST, INSTANCE_CUSTOM.g), turned);
	grain = fract(UV.x * 7.0);
	float gust = wind_at(VERTEX.xz * 0.6 + VERTEX.y * 0.3, TIME);
	VERTEX += vec3(0.8, 0.15, 0.55) * gust * sway * UV.y;
}

// Overlapping dabs fill gaps between the modelled leaves. Jitter each
// impression and fade it at distance to keep the skyline quiet.
float dab(vec2 uv) {
	vec2 cell = floor(uv);
	float seed = hash21(cell);
	vec2 at = fract(uv) - 0.5;
	at.x += (seed - 0.5) * (0.23 + at.y * 0.82);
	at.y += (fract(seed * 17.0) - 0.5) * 0.19;
	at.x *= 1.28 + 0.38 * at.y;
	return (1.0 - smoothstep(0.042, 0.19, dot(at, at))) * (seed - 0.43);
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(round_normal, 0.0)).xyz);
	float from_sky = normalize(round_normal).y * 0.5 + 0.5;
	// UV.x is a random value for each leaf.
	float wash = value_noise(brush * 2.5) - 0.5;
	float swipe = value_noise(vec2(brush.x - brush.y * 0.52, brush.y) * vec2(5.0, 10.0)) - 0.5;
	vec3 color = leaf_color * mix(vec3(0.80, 0.89, 0.99), vec3(1.02, 1.02, 1.01), from_sky);
	color *= 0.96 + 0.12 * UV.x + 0.235 * wash + 0.13 * swipe;
	color += vec3(0.045, 0.032, 0.012) * smoothstep(0.48, 0.96, from_sky + 0.26 * wash);
	color += vec3(0.031, 0.038, 0.026) * (1.0 - from_sky);
	vec2 patch_uv = vec2(brush.x + brush.y * 0.27, brush.y - brush.x * 0.28) * 4.8;
	float coverage = (1.0 - blade) * (1.0 - smoothstep(0.14, 0.55, length(fwidth(patch_uv))));
	// Cross the strokes where the first projection runs along the surface.
	float angle = abs(dot(normalize(round_normal), normalize(vec3(-0.73,0.48,1.0))));
	float weight = smoothstep(0.08, 0.59, angle);
	float marks = mix(dab(cross_brush * 5.3 + 12.8), dab(patch_uv + wash * 0.4), weight);
	color *= 1.0 + coverage * (marks * 0.35 - 0.042);
	color += vec3(0.055, 0.044, 0.009) * coverage * marks;
	// Rounded leaves carry their own brush coordinates. Fade the fine
	// midrib and rim once they cover less than a few pixels.
	vec2 p = vec2((UV2.x - 0.55) / 0.43, (UV2.y - 0.5) / 0.48);
	float detail = blade * (1.0 - smoothstep(0.065, 0.34, length(fwidth(p))));
	float daub = value_noise(p * vec2(2.8, 5.0) + 19.0 * UV.x) - 0.5;
	float edge = smoothstep(0.66, 1.0, dot(p,p) + daub * 0.14);
	float midrib = (1.0 - smoothstep(0.0, 0.085, abs(p.y + 0.028 * sin(p.x * 4.0))))
		* (1.0 - smoothstep(0.24, 0.9, abs(p.x)));
	color *= 1.0 + detail * (0.115 * daub + 0.09 * p.x);
	color += detail * vec3(0.086, 0.072, 0.022) * (edge * 0.65 + midrib * 0.78 + 0.44 * daub);
	color = mix(color, FROST, frost_cover * 0.3 * from_sky);
	ALBEDO = mix(color, SNOW, snow_on(round_normal.y, grain * 0.8));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	// Scatter sunlight through the leaves. Retain the stronger shadows
	// inside the crown, where the underlying branches meet.
	float facing = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.58, 0.71, facing);
	float sky = clamp(round_normal.y * 0.5 + 0.5, 0.0, 1.0);
	float through = LIGHT_IS_DIRECTIONAL ? mix(0.34, 0.78, blade) * (0.36 + 0.64 * sky) : 0.0;
	float light = mix(ATTENUATION, 1.0, through);
	vec3 honey = vec3(1.0, 0.80, 0.46);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * light * (0.065 + 0.935 * lit)
		* (1.0 + honey * rim * 0.28);
}
