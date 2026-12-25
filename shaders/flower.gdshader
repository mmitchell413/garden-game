shader_type spatial;
render_mode cull_disabled, alpha_to_coverage;
// The daisy mesh assigns separate UV ranges to petals, leaves and pollen.
#include "meadow.gdshaderinc"
#include "toon_light.gdshaderinc"

global uniform float bloom;
uniform sampler2D built : hint_default_black, filter_nearest, repeat_disable;
uniform vec2 built_half = vec2(14.4, 9.6);
uniform float ground_size = 128.0;
uniform sampler2D stood : hint_default_black, filter_linear, repeat_disable;

varying vec3 petal_color;
varying vec2 brush_uv;

void vertex() {
	vec2 root = MODEL_MATRIX[3].xz;
	// Rotate the cup and pollen together above the stem. Each plant keeps
	// its own pose through wind, changes of season and patch rebuilding.
	float seed = fract(dot(root, vec2(13.17, 6.71)));
	// Sample the resting flower so neighbouring petals have different strokes
	// that stay attached as the head bends.
	brush_uv = VERTEX.xz * 9.0 + vec2(13.0, 7.0) * seed;
	float bud = smoothstep(0.57, 0.97, seed);
	float height = max(0.0, VERTEX.y);
	if (UV.x > 0.5 && UV.x < 2.5) {
		float curl = bud * UV.y;
		VERTEX.xz *= 1.0 - 0.51 * curl;
		VERTEX.y += 0.078 * curl * UV.y;
		NORMAL.xz -= 9.0 * curl * VERTEX.xz;
	}
	if (height > 0.47) {
		float tilt = 0.54 * sin(seed * 17.0);
		mat2 turn = mat2(vec2(cos(tilt), sin(tilt)), vec2(-sin(tilt), cos(tilt)));
		VERTEX.yz = turn * (VERTEX.yz - vec2(0.5, 0.0)) + vec2(0.5, 0.0);
		NORMAL.yz = turn * NORMAL.yz;
	}
	vec3 breeze = vec3(0.8, 0.0, 0.55) * wind_at(root, TIME);
	VERTEX += transpose(mat3(MODEL_MATRIX)) * breeze * (0.16 * height / length(MODEL_MATRIX[1].xyz));
	// Flowers fade away one by one as the year cools, and return in spring.
	float is_out = step(fract(root.x * 7.31 + root.y * 3.17), bloom * 1.01 - 0.01);
	vec2 square = root / (2.0 * built_half) + 0.5;
	if (square == clamp(square, 0.0, 1.0) && textureLod(built, square, 0.0).r > 0.5) {
		is_out = 0.0;
	}
	is_out *= 1.0 - under_snowfield(root);
	is_out *= 1.0 - step(0.3, textureLod(stood, root / ground_size + 0.5, 0.0).r);
	VERTEX = mix(vec3(0.0, -0.1, 0.0), VERTEX, is_out);
	petal_color = INSTANCE_CUSTOM.rgb;
}

void fragment() {
	garden_position = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 facing = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = normalize(mix(facing, VIEW_MATRIX[1].xyz, 0.37));
	vec3 base = COLOR.rgb;
	ALPHA = 1.0;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA_ANTIALIASING_EDGE = 0.4;
	ALPHA_TEXTURE_COORDINATE = UV * 128.0;
	float detail = 1.0 - smoothstep(0.045, 0.23, length(fwidth(UV)));
	vec2 p = vec2(2.0 * (mod(UV.x + 1.0, 2.0) - 0.5), UV.y);
	float wash = value_noise(brush_uv + p * vec2(2.1, 2.8)) - 0.5;
	if (UV.x > 4.5) {
		// Small staggered florets on the dome, fading into a warm ochre disc.
		vec2 disc = vec2(p.x, p.y * 2.0 - 1.0);
		vec2 cell = disc * vec2(4.8, 5.5) + 0.34 * wash;
		float pixels = length(fwidth(cell));
		cell.x += 0.5 * mod(floor(cell.y), 2.0);
		float seed = hash21(floor(cell));
		vec2 q = fract(cell) - 0.5 - 0.20 * (fract(seed * vec2(5.1, 13.7)) - 0.5);
		float grain = 1.0 - smoothstep(0.135, 0.38, length(q) + 0.09 * (seed - 0.5));
		float visible = 1.0 - smoothstep(0.22, 0.88, pixels);
		base *= 1.02 - 0.26 * smoothstep(0.48, 1.0, length(disc));
		base *= 1.0 - 0.072 * visible * (1.0 - grain);
		base += vec3(0.16, 0.14, 0.035) * visible * grain * (0.5 + 0.65 * seed);
	} else if (UV.x > 0.5) {
		bool leaf = UV.x > 2.5;
		float across = p.x + 0.069 * sin(5.0 * p.y);
		float along = 2.0 * p.y - 1.0;
		float breadth = leaf ? 0.84 - 0.14 * along : 0.74 + 0.19 * along;
		if (leaf) {
			along = max(-0.9, along);
		}
		float edge = 0.952 - length(vec2(across / breadth, along)) + 0.028 * wash;
		float feather = clamp(fwidth(edge), 0.01, 0.15);
		ALPHA = smoothstep(-feather, feather, edge);
		float rim = 1.0 - smoothstep(0.0, 0.167, edge);
		if (leaf) {
			float vein = 1.0 - smoothstep(0.0, mix(0.095, 0.012, p.y), abs(across));
			float ribs = p.y - abs(across) * (0.21 + 0.16 * p.y);
			float fork = 1.0 - smoothstep(0.003, 0.022, min(abs(ribs - 0.32), abs(ribs - 0.56)));
			fork *= 1.0 - smoothstep(0.13, 0.59, abs(across));
			base = mix(base, vec3(0.73, 0.81, 0.23), detail * (0.31 * vein + 0.19 * fork) + 0.08 * rim);
		} else {
			float tip = smoothstep(0.13, 0.94, p.y + 0.075 * wash);
			base = mix(petal_color * vec3(0.9, 0.66, 0.49), petal_color, tip);
			base = mix(base, vec3(1.0, 0.88, 0.76), tip * 0.16 + rim * (0.13 + 0.09 * across * detail));
			float fold = abs(abs(across + 0.065 * wash) - (0.045 + 0.32 * p.y));
			float flute = 1.0 - smoothstep(0.008, mix(0.095, 0.019, tip), fold);
			base *= 0.94 + 0.045 * across + 0.062 * abs(across);
			base *= 1.0 - vec3(0.06, 0.19, 0.24) * flute * detail * (1.0 - tip);
		}
	}
	base *= 1.0 + 0.074 * wash;
	ALBEDO = mix(base, SNOW, snow_cover * 0.5);
	ALBEDO = garden_albedo(ALBEDO);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
