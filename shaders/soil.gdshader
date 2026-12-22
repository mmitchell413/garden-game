shader_type spatial;
// The top of a garden bed. Each soil square is one pixel of "squares": R is moisture, G is
// how far it has been dug (0 rough, 0.5 dug, 1 raked) and B is nutrients.
#include "noise.gdshaderinc"
#include "toon_light.gdshaderinc"
#include "season.gdshaderinc"

uniform sampler2D squares : filter_nearest, repeat_disable;
uniform vec2 grid = vec2(6.0, 3.0);
// Where the bed starts on the lawn, so no two beds have the same crumbs.
uniform vec2 corner = vec2(0.0);
uniform vec3 dry : source_color = vec3(0.560, 0.430, 0.320);
uniform vec3 wet : source_color = vec3(0.330, 0.250, 0.215);
uniform vec3 crust : source_color = vec3(0.62, 0.53, 0.37);
uniform vec3 weeds : source_color = vec3(0.45, 0.55, 0.30);

varying vec2 at;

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

float bumps(vec2 uv, float dug) {
	vec2 spot = uv * grid + corner;
	float rough = value_noise(spot * 2.2) * 0.05 + value_noise(spot * 13.0) * 0.012;
	float clods = pow(value_noise(spot * 4.0), 1.5) * 0.17 + value_noise(spot * 9.0) * 0.07 + value_noise(spot * 21.0) * 0.02;
	float furrows = (sin(spot.y * TAU * 2.0 - PI * 0.5) * 0.5 + 0.5) * 0.045 + value_noise(spot * 9.0) * 0.05 + value_noise(spot * 24.0) * 0.022;
	return dug < 0.5 ? mix(rough, clods, dug * 2.0) : mix(clods, furrows, dug * 2.0 - 1.0);
}

void vertex() {
	at = UV;
	vec2 from_side = min(UV, 1.0 - UV) * grid;
	float edge = smoothstep(0.0, 0.18, min(from_side.x, from_side.y));
	VERTEX.y += (bumps(UV, soil_at(UV).g) - 0.04) * edge;
}

void fragment() {
	vec3 soil = soil_at(at);
	vec2 nudge = vec2(0.015) / grid;
	float here = bumps(at, soil.g);
	float slope_x = (bumps(at + vec2(nudge.x, 0.0), soil.g) - here) / (0.015 * 1.6);
	float slope_z = (bumps(at + vec2(0.0, nudge.y), soil.g) - here) / (0.015 * 1.6);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-slope_x, 1.0, -slope_z)), 0.0)).xyz);

	vec2 spot = at * grid + corner;
	float grain = (value_noise(spot * 22.0) * 0.6 + value_noise(spot * 60.0) * 0.4);
	vec3 bare = mix(crust, dry, clamp(soil.g * 2.0, 0.0, 1.0));
	float weedy = smoothstep(0.55, 0.62, value_noise(spot * 3.5 + 4.0)) * (1.0 - clamp(soil.g * 2.0, 0.0, 1.0));
	bare = mix(bare, weeds * (0.85 + 0.3 * grain), weedy);
	// Water shows as soon as it falls and fades from the lumps first.
	float damp = smoothstep(0.12, 0.72, soil.r + (0.03 - here) * 0.8);
	vec3 color = mix(bare, wet * (0.95 + weedy * 0.4), damp);
	color *= (0.86 + 0.22 * grain) * (0.88 + here * 1.6);
	color = mix(color, FROST, frost_cover * 0.35 * grain);
	ALBEDO = mix(color, SNOW, snow_on(1.0, 0.65 - clamp(here * 4.0, 0.0, 0.65)) * 0.95);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
