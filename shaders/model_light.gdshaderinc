global uniform float canopy_light;
varying vec3 garden_position;

// Project a soft, broken layer of cloud along the sunlight. Every surface
// on the same ray shares its exposure, including vertical faces and grass.
float garden_sun(vec3 ray_view, mat4 to_world, float time) {
	if (canopy_light <= 0.001) {
		return 1.0;
	}
	vec3 ray = mat3(to_world) * ray_view;
	vec2 p = garden_position.xz + ray.xz * ((8.0 - garden_position.y) / max(0.16, ray.y));
	// A short, slow drift keeps the transition gentle during play.
	p = p * 0.126 + vec2(0.42 * sin(time * 0.04602), 0.38 * cos(time * 0.03068));
	float cover = 0.72 * value_noise(p) + 0.28 * value_noise(p * 2.63 + 9.1);
	return mix(1.0, 0.695 + 0.305 * smoothstep(0.19, 0.71, cover), canopy_light);
}

// Approximate light returned from sky and sunlit earth. The shaded side
// receives most of it. Local lights keep their own falloff and colour.
vec3 garden_bounce(float elevation, float direct) {
	float sky = smoothstep(-0.83, 0.96, elevation);
	vec3 ground = vec3(0.153, 0.102, 0.062);
	vec3 returned = mix(ground, vec3(0.067, 0.093, 0.149), sky);
	// Warm reflected light persists into partial shade along the penumbra.
	float partial = clamp(direct, 0.0, 1.0);
	returned += vec3(0.048, 0.032, 0.014) * (4.0 * partial * (1.0 - partial));
	return returned * canopy_light * (1.0 - smoothstep(-0.14, 1.0, direct));
}

// Broad cartoon light bands with cool sky fill and a sun-facing edge.
// Keep local light falloff on both terms so lanterns only affect nearby props.
vec3 model_light(vec3 n, vec3 light_dir, vec3 view_dir, vec3 up, float shadow,
		bool directional, float edge_strength) {
	float face = dot(n, light_dir);
	float diffuse = 0.56 * smoothstep(-0.56, 0.64, face) + 0.34 * smoothstep(-0.04, 1.0, face);
	float sky = smoothstep(-0.74, 0.79, dot(n, up));
	vec3 fill = mix(vec3(0.147, 0.103, 0.084), vec3(0.133, 0.145, 0.18), sky);
	float rim = pow(1.0 - clamp(dot(n, view_dir), 0.0, 1.0), 3.0);
	vec3 sun = vec3(1.0) + vec3(1.0, 0.74, 0.41) * (edge_strength * rim);
	if (directional) {
		// A shaded sun-facing plane picks up more sky than a downward crease.
		float shade = (1.0 - shadow) * canopy_light;
		fill += garden_bounce(dot(n, up), diffuse * shadow);
		fill *= mix(vec3(1.0), mix(vec3(0.71, 0.65, 0.72), vec3(0.78, 0.87, 0.99), sky), shade);
	}
	return fill * (1.0 - diffuse * shadow) * (directional ? 1.0 : shadow)
		+ sun * diffuse * shadow;
}
