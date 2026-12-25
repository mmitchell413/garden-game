shader_type spatial;
render_mode depth_draw_opaque;
#include "noise.gdshaderinc"
#include "palette.gdshaderinc"
#include "water_light.gdshaderinc"

uniform sampler2D heights : filter_nearest, repeat_disable;
uniform vec2 landmark;
uniform bool is_island;
// 1 where the shallows are as clear as glass, so that a reef shows through.
uniform float clearness = 0.0;
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Match MapData.height_at, including the diagonal across each square.
float beach_depth(vec3 point) {
	int size = textureSize(heights, 0).x - 1;
	vec2 grid = point.xz + float(size) * 0.5;
	vec2 cell = clamp(grid, vec2(0.0), vec2(float(size) - 0.001));
	ivec2 p = ivec2(cell);
	vec2 f = fract(cell);
	float a = texelFetch(heights, p, 0).r;
	float b = texelFetch(heights, p + ivec2(1, 0), 0).r;
	float c = texelFetch(heights, p + ivec2(0, 1), 0).r;
	float d = texelFetch(heights, p + ivec2(1, 1), 0).r;
	float ground = a + f.x * (b - a) + f.y * (c - a) + max(0.0, f.x + f.y - 1.0) * (a + d - b - c);
	return point.y - ground + length(grid - cell);
}

// Project a loose silhouette onto the wave field. The reflection stays under
// the landmark when the player moves sideways or looks down from the terrace.
vec3 reflect_landmark(vec3 water, vec3 ray, float ripple, float stroke) {
	vec2 to_mark = landmark - world_position.xz;
	vec2 direction = normalize(ray.xz + vec2(0.0001));
	float ahead = dot(to_mark, direction);
	float height = ahead * ray.y / max(0.001, length(ray.xz));
	float side = dot(to_mark, vec2(direction.y, -direction.x));
	float fade = smoothstep(0.0, 7.0, ahead);
	if (is_island) {
		float crest = 32.0 * (1.0 - smoothstep(1.0, 60.0, abs(side + 6.0 * ripple)));
		float mass = 1.0 - smoothstep(crest - 6.0, crest + 4.0, height + ripple * 12.0);
		return mix(water, vec3(0.109, 0.31, 0.266), fade * mass * (0.32 + 0.21 * stroke));
	}
	float x = abs(side + ripple * (2.1 + 0.38 * height));
	float y = height + ripple * 3.0;
	float cliff = (1.0 - smoothstep(1.2, 5.0, y)) * (1.0 - smoothstep(6.0, 12.0, x));
	float tower = (1.0 - smoothstep(27.0, 30.0, y)) * (1.0 - smoothstep(1.3, 4.1, x));
	vec3 stripes = mix(vec3(0.54, 0.21, 0.14), vec3(0.86, 0.78, 0.62), smoothstep(-0.5, 0.5, sin((y - 4.0) * 0.7854)));
	water = mix(water, stripes, tower * fade * (0.23 + 0.23 * stroke));
	return mix(water, vec3(0.16, 0.18, 0.21), fade * cliff * 0.52);
}

void fragment() {
	vec2 at = world_position.xz;
	vec3 ray = normalize(world_position - CAMERA_POSITION_WORLD);
	ray.y = abs(ray.y);
	float away = distance(world_position, CAMERA_POSITION_WORLD);
	float depth = beach_depth(world_position);
	float time = TIME * (0.32 + 0.68 * wind_strength);
	vec2 drift = vec2(0.13, 0.08) * time;
	float wash = value_noise(at * 0.114 - drift * 0.24);
	float swell = value_noise(at * vec2(0.62, 0.41) + drift + wash);
	float stroke = value_noise(at * vec2(2.68, 0.93) - drift * 1.3 + 1.35 * swell);
	float fine = value_noise(at * vec2(8.3, 4.1) + 2.1 * drift + stroke);
	float detail = 1.0 - smoothstep(12.0, 66.0, away);
	float ripple = (0.49 * swell + 0.51 * stroke - 0.5) * (0.65 + 0.35 * wind_strength);
	float glance = 1.0 - smoothstep(0.0, 0.48, ray.y);
	float distance_wash = smoothstep(42.0, 235.0, away);
	vec3 shallows = is_island ? vec3(0.27, 0.68, 0.56) : vec3(0.24, 0.56, 0.52);
	vec3 offshore = is_island ? vec3(0.081, 0.385, 0.48) : vec3(0.095, 0.285, 0.42);
	vec3 water = mix(shallows, offshore, smoothstep(0.22, 5.2, depth + wash - 0.5));
	water *= 0.84 + 0.21 * wash + 0.19 * ripple;
	vec3 sky = reflected_sky(ray.y + 0.18 * ripple);
	water = mix(water, sky, 0.067 + 0.19 * glance + 0.23 * distance_wash);
	water = reflect_landmark(water, ray, ripple, stroke);

	// The retiring wave leaves separated flecks of foam behind its leading edge.
	float reach = depth + 0.16 * ripple + 0.032 * (fine - 0.5);
	float crest = 0.11 + 0.061 * sin(time * 1.25 + 4.0 * wash);
	float lace = 1.0 - smoothstep(0.008, 0.061, abs(reach - crest));
	float bubbles = smoothstep(0.51, 0.76, fine * 0.65 + stroke * 0.35);
	float breaker = 1.0 - smoothstep(0.024, 0.13, abs(reach - crest * 2.8 - 0.06));
	float foam = lace * (0.41 + 0.55 * bubbles) + breaker * bubbles * 0.46;
	water = mix(water, vec3(0.91, 0.94, 0.78), foam);
	// Merge the smallest marks into broad swells before they reach the horizon.
	float clarity = 1.0 - smoothstep(0.26, 1.3, length(fwidth(at)));
	float broken = mix(swell, mix(stroke, fine, 0.32 * detail), clarity);
	float sparkle = smoothstep(0.69, 0.9, broken + ripple * 0.13) * (0.37 + 0.63 * clarity);
	sparkle += 0.58 * wave_catch(stroke, fine) * detail * (1.0 - foam);
	sparkle *= 1.0 - 0.55 * clearness * (1.0 - smoothstep(0.8, 1.7, depth));
	float sun = light_path(ray, swell);
	water += vec3(0.24, 0.23, 0.175) * sparkle * (1.0 - distance_wash);
	water += vec3(0.38) * detail * rain_rings(at, TIME);
	ALBEDO = garden_albedo(water);
	EMISSION = light_tint * sun * (0.15 + 0.86 * sparkle) * (1.0 - 0.68 * distance_wash);
	ALPHA = mix(0.36 - 0.2 * clearness, 0.99, smoothstep(0.0, 1.42 + 1.5 * clearness, depth)) + foam * 0.41;
	ALPHA = min(ALPHA, 1.0) * smoothstep(0.0, 0.055, depth);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * (0.28 + 0.48 * max(dot(NORMAL, LIGHT), 0.0)) * ATTENUATION;
}
