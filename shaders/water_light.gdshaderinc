// Both surfaces follow the active sky, including the moon and overcast days.
uniform vec3 sky_top : source_color = vec3(0.36, 0.59, 0.86);
uniform vec3 sky_horizon : source_color = vec3(0.93, 0.84, 0.75);
uniform vec3 light_tint : source_color = vec3(1.0, 0.92, 0.74);
uniform vec3 light_direction = vec3(0.0, 1.0, 0.0);
uniform float light_visibility = 0.0;
uniform float rainfall = 0.0;
global uniform float wind_strength;

vec3 reflected_sky(float height) {
	return mix(garden_pigment(sky_horizon), garden_pigment(sky_top), pow(clamp(height, 0.0, 1.0), 0.44));
}

// The path of light widens as the sun or moon approaches the horizon.
float light_path(vec3 ray, float wave) {
	float align = dot(normalize(ray.xz + vec2(0.0001)), normalize(light_direction.xz + vec2(0.0001)));
	float across = smoothstep(0.947, 1.0, align + 0.022 * (wave - 0.5));
	float along = 1.0 - smoothstep(0.035, 0.43, abs(ray.y - light_direction.y));
	return across * along * light_visibility;
}

// Short reflected strokes follow the wave field, never the view.
float wave_catch(float wave, float breakup) {
	float spacing = fwidth(wave);
	float crest = abs(wave - 0.61);
	float width = clamp(spacing, 0.008, 0.08);
	float mark = 1.0 - smoothstep(0.016, 0.034 + width, crest);
	return mark * smoothstep(0.42, 0.78, breakup) * (1.0 - smoothstep(0.035, 0.16, spacing));
}

// A soft ring starts at a different time in each rain cell.
float rain_rings(vec2 at, float time) {
	vec2 cell = at * 2.6;
	vec2 id = floor(cell);
	float phase = fract(time * 1.29 + hash21(id));
	vec2 center = vec2(0.31) + 0.38 * vec2(hash21(id + 4.0), hash21(id + 9.0));
	float ring = abs(length(fract(cell) - center) - 0.26 * phase);
	float pixel = length(fwidth(cell));
	float visible = smoothstep(0.38, 0.68, hash21(id + 2.0));
	float edge = 1.0 - smoothstep(0.007, 0.035 + min(pixel, 0.03), ring);
	return rainfall * visible * edge * (1.0 - phase) * (1.0 - smoothstep(0.03, 0.13, pixel));
}
