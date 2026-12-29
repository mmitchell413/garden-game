shader_type spatial;
render_mode cull_disabled;
// A thin sheet of falling water, drawn as long pale strokes that slide down and come apart at the
// edges. Under snow it hangs there as icicles.
#include "noise.gdshaderinc"
#include "season.gdshaderinc"

uniform vec3 body : source_color = vec3(0.52, 0.74, 0.76);
uniform vec3 stroke : source_color = vec3(0.8, 0.92, 0.91);
varying vec3 local;

void vertex() {
	local = VERTEX;
}

#include "model_light.gdshaderinc"

void fragment() {
	garden_position = (MODEL_MATRIX * vec4(local, 1.0)).xyz;
	// UV.x runs from -1 to 1 across the sheet, UV.y down it in units. Red is the share of the drop
	// behind it, and green how wide the sheet is.
	float across = UV.x * COLOR.g * 0.5;
	float fallen = COLOR.r;
	bool frozen = snow_cover > 0.45;
	float down = UV.y - (frozen ? 0.0 : TIME * 1.15);
	float long_strokes = value_noise(vec2(across * 34.0 + 7.0, down * 3.1));
	float fine = value_noise(vec2(across * 85.0, down * 7.0 + 3.0));
	float edge = 1.0 - abs(UV.x);
	// Blue is how far the foam has run out over the water below.
	float foam = COLOR.b;
	if (foam > 0.0) {
		float froth = value_noise(vec2(across * 30.0, UV.y * 26.0 - TIME * 1.6)) * 0.7 + 0.3 * fine;
		if (frozen || froth < 0.22 + 0.62 * foam || edge < 0.35 * froth) discard;
	} else if (frozen) {
		float tip = 0.55 + 0.45 * value_noise(vec2(across * 40.0 + 2.0, 1.0));
		if (fallen > tip || edge < 0.02) discard;
	} else {
		// Ragged sides, and a few gaps further down.
		float torn = value_noise(vec2(across * 22.0 + 3.0, down * 4.2 + 9.0));
		if (edge < 0.3 * torn * smoothstep(0.0, 0.25, fallen) || long_strokes < 0.16 * smoothstep(0.25, 1.0, fallen)) discard;
	}
	float light = smoothstep(0.4, 0.7, long_strokes) * 0.62 + 0.35 * smoothstep(0.55, 0.8, fine);
	// Bright where it bends over the lip, and white where it breaks up at the bottom.
	light += 0.35 * smoothstep(0.12, 0.0, fallen) + 0.5 * smoothstep(0.82, 1.0, fallen);
	vec3 color = mix(garden_pigment(body), garden_pigment(stroke), clamp(light, 0.0, 1.0));
	if (frozen) {
		color = mix(vec3(0.72, 0.86, 0.93), vec3(0.93, 0.97, 0.99), 0.6 * long_strokes + 0.4 * fallen);
	}
	ALBEDO = garden_albedo(color);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sunlight = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? garden_sun(LIGHT, INV_VIEW_MATRIX, TIME) : 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * model_light(NORMAL, LIGHT, VIEW, VIEW_MATRIX[1].xyz,
		sunlight, LIGHT_IS_DIRECTIONAL, 0.3);
}
