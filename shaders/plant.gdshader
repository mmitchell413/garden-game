shader_type spatial;
render_mode cull_disabled;
// Every plant in the garden. The mesh carries its own colors, and the plant's state drives
// droop and yellowing, so a change in health never needs a new mesh.
//
// COLOR.a is how much a surface can yellow (leaves 1, petals 0.1, fruit 0).
// UV.x is how far a vertex sinks when the plant droops, and UV.y how much the wind moves it.
#include "meadow.gdshaderinc"


instance uniform float droop : hint_range(0.0, 1.0) = 0.0;
instance uniform float yellowing : hint_range(0.0, 1.0) = 0.0;
instance uniform float frosted : hint_range(0.0, 1.0) = 0.0;
instance uniform float bruised : hint_range(0.0, 1.0) = 0.0;
// How far it has flopped over: 0 is upright.
instance uniform float lean : hint_range(0.0, 1.0) = 0.0;
instance uniform float wetness : hint_range(0.0, 1.0) = 0.0;
// Snow stays off the small finds, as it does in toon.gdshader.
instance uniform float sheltered = 0.0;

uniform vec3 yellow : source_color = vec3(0.86, 0.74, 0.32);
// Order matches PlantShapes.SKINS. Fruit uses the unbent position for soil and scars.
uniform int crop : hint_enum("Default","Tomato","Radish","Lettuce","Cabbage","Carrot","Strawberry","Pumpkin","Pea") = 0;
uniform float sway = 0.12;

varying vec2 place;
varying vec3 rest;
varying vec3 world_position;

#include "droplets.gdshaderinc"

void vertex() {
	rest = VERTEX;
	place = VERTEX.xz + VERTEX.y * vec2(0.7, 0.4);
	vec2 root = MODEL_MATRIX[3].xz;
	VERTEX.xz *= 1.0 - droop * 0.18 * clamp(UV.x, 0.0, 1.0);
	VERTEX.y = max(VERTEX.y * (1.0 - droop * 0.06) - droop * UV.x * 0.45, min(VERTEX.y, 0.02));
	VERTEX.xz += vec2(0.8, 0.6) * lean * VERTEX.y * 0.8;
	VERTEX.y *= 1.0 - lean * 0.5;
	float gust = wind_at(root + VERTEX.xz * 0.5, TIME);
	float flutter = sin(TIME * 2.6 + VERTEX.y * 3.0 + root.x * 5.0) * 0.22 * wind_strength;
	VERTEX.xz += vec2(0.8, 0.55) * (gust + flutter) * sway * UV.y * (1.0 - droop * 0.6);
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

varying float leaf_light;
varying float margin_light;

void fragment() {
	garden_position = world_position;
	leaf_light = COLOR.a;
	// Fans store angle across the blade, while other leaves store width.
	bool fan = UV2.x > 1.5;
	vec2 blade_uv = UV2 - vec2(fan ? 2.0 : 0.0, 0.0);
	margin_light = 0.0;
	if (is_thinned(world_position, FRAGCOORD.xy)) {
		discard;
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	// Leaves pass on some light from the sky, which keeps thick foliage from going dark.
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float glow = COLOR.a > 0.5 ? 0.155 : (COLOR.a > 0.05 ? 0.6 : 0.0);
	NORMAL = normalize(mix(NORMAL, up, glow));
	vec3 color = mix(COLOR.rgb, garden_pigment(yellow) * (0.55 + 0.6 * COLOR.g), yellowing * COLOR.a);
	// Broken blush and a broad, off-centre gleam follow each fruit.
	float speckle = pigment_noise(place * 34.0);
	if (COLOR.a < 0.05) {
		float blush = value_noise(place * vec2(14.0, 8.0)) - 0.5;
		// Broad sky reflection follows the world up axis as the camera turns.
		float facing = dot(NORMAL, normalize(VIEW + 0.69 * up));
		float sheen = smoothstep(0.88, 1.0, facing) * (0.55 + 0.45 * speckle);
		color = mix(color, vec3(dot(color, vec3(0.36, 0.47, 0.17))), 0.085);
		color *= vec3(0.96, 1.05, 1.02) * (1.015 + blush * 0.046 + speckle * 0.024);
		color += vec3(0.08, 0.055, 0.018) * blush;
		float top = dot(NORMAL, up);
		if (crop == 1) {
			// Keep the ripening colour of each truss visible under the golden shoulder.
			float shoulder = smoothstep(0.48, 0.98, top + blush * 0.37);
			color = mix(color, color * vec3(0.95, 1.12, 0.85) + vec3(0.012, 0.018, 0.0), shoulder);
			sheen *= 1.42;
		} else if (crop == 2 || crop == 5) {
			float foot = rest.y + (speckle - 0.5) * 0.044 + blush * 0.034;
			float earth = 1.0 - smoothstep(0.004, 0.042, foot);
			earth *= 0.54 + 0.46 * smoothstep(0.22, 0.69, speckle);
			if (crop == 2) {
				color = mix(color, vec3(0.84, 0.51, 0.35), 0.42 * (1.0 - smoothstep(0.015, 0.09, foot)));
			} else {
				float scar = abs(fract(rest.y * 39.0 + blush * 0.38 + 0.5) - 0.5);
				color *= 1.0 - 0.24 * (1.0 - smoothstep(0.01, 0.12, scar)) * smoothstep(0.08, 0.32, blush);
			}
			color = mix(color, vec3(0.112, 0.052, 0.032) * (0.82 + speckle), earth * 0.88);
			sheen *= (1.0 - earth) * (crop == 2 ? 0.84 : 0.23);
		} else if (crop == 6) {
			// Preserve the little pale seeds already modelled into the berry.
			color *= mix(vec3(0.89, 0.83, 0.91), vec3(1.13, 1.18, 0.99), smoothstep(-0.6, 0.95, top + blush));
		} else if (crop == 7) {
			color *= 0.94 + 0.13 * top + 0.12 * blush;
			sheen *= 0.32;
		} else if (crop == 8) {
			color += vec3(0.058, 0.073, 0.009) * smoothstep(0.42, 0.94, top);
			sheen *= 0.45;
		} else if (crop == 4) {
			color = mix(color, vec3(0.35, 0.53, 0.36), 0.14 + 0.09 * blush);
			sheen *= 0.28;
		}
		float bloom = smoothstep(0.76, 0.93, pigment_noise(place * 92.0));
		color += vec3(0.126, 0.104, 0.085) * bloom * (1.0 - smoothstep(1.0, 4.0, length(VERTEX)));
		color += vec3(0.13, 0.106, 0.087) * (sheen + 0.65 * smoothstep(0.979, 0.998, facing + 0.022 * (speckle - 0.5)));
	} else {
		// Follow the unbent plant so washes stay put during gusts.
		float wash = value_noise(place * vec2(7.0, 11.0)) - 0.5;
		color *= 1.0 + wash * 0.052;
		// Fresh, sunny greens. Petals and yellowed leaves keep their own colour.
		color *= mix(vec3(1.0), vec3(1.24, 1.2, 1.02),
			COLOR.a * smoothstep(0.0, 0.08, color.g - color.r) * (1.0 - 0.75 * smoothstep(0.3, 0.6, color.g)));
		if (crop == 3) {
			color *= vec3(0.84, 0.92, 0.95);
		}
		if (blade_uv.x > 0.0) {
			// Each side vein curves towards the tip. Let small marks merge
			// into the wash before they become thinner than a pixel.
			float across = abs(2.0 * blade_uv.y - 1.0);
			float rib = blade_uv.x * 4.65 - across * (0.88 + 0.31 * across) + wash * 0.22;
			if (fan) {
				// Veins fork toward the scallops, crossing the concentric mesh rows.
				rib = blade_uv.x * (4.7 - 2.3 * across) - 2.15 * across + 0.24 * wash;
			}
			float fine = 1.0 - smoothstep(0.055, 0.31, fwidth(rib));
			float width = mix(0.042, 0.009, across);
			float aa = clamp(0.5 * fwidth(rib), 0.009, 0.08);
			float branch = 1.0 - smoothstep(width - aa, width + aa, abs(fract(rib + 0.5) - 0.5));
			float midrib = mix(0.062, 0.008, blade_uv.x);
			float stem = 1.0 - smoothstep(midrib * 0.48, midrib * 1.38, across);
			// The tip continues the lit margin across the end of broad leaves.
			float margin = max(across, blade_uv.x);
			margin_light = smoothstep(0.83, 1.0, margin);
			float rim = smoothstep(0.938, 0.995, margin) * (1.0 - smoothstep(0.06, 0.24, fwidth(margin)));
			if (crop == 3 || crop == 4) {
				float heart = 1.0 - smoothstep(0.0, 0.76, blade_uv.x);
				float spine = (1.0 - smoothstep(0.012, 0.12 + 0.13 * heart, across)) * heart;
				vec3 sap = crop == 3 ? vec3(0.78, 0.83, 0.24) : vec3(0.61, 0.72, 0.42);
				color = mix(color, sap, 0.33 * spine + 0.08 * heart + 0.052 * margin_light);
				color += sap * fine * branch * 0.085 * (1.0 - across);
				if (crop == 4) {
					color *= vec3(0.86, 1.0, 1.16);
				}
			}
			float fold = smoothstep(0.09, 0.61, across) * (1.0 - smoothstep(0.64, 0.98, across));
			color *= mix(vec3(0.65, 0.74, 0.74), vec3(1.055, 1.02, 0.95), blade_uv.x);
			color *= 1.0 + fold * (wash * 0.095 + 0.029 * sin(rib * 6.283));
			color += vec3(0.131, 0.127, 0.055) * (rim * 0.42 + fine * max(0.87 * stem, 0.62 * branch * (1.0 - across * across)));
		}
	}
	// The turf that a small find stands on runs into the meadow around it (see FindMesh.overgrow).
	float turf = COLOR.a < 0.05 && UV2.x > 3.5 ? step(-50.0, world_position.y) * clamp(0.3 + 0.7 * (UV2.x - 4.0), 0.0, 1.0) : 0.0;
	color = mix(color, meadow_color(world_position.xz, 0.0), turf);
	// Hail leaves small brown nicks, and frost a pale blue edge.
	color = mix(color, vec3(0.52, 0.42, 0.28), bruised * smoothstep(0.70, 0.78, speckle) * 0.8 * COLOR.a);
	// The plants pictured in the journal stand far below the garden, out of the weather.
	float outdoors = step(-50.0, world_position.y);
	float chill = max(frosted * 0.75, frost_cover * outdoors * 0.26) * (0.35 + 0.65 * value_noise(place * 18.0));
	color = mix(color, FROST, chill * COLOR.a);
	vec3 world_normal = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	if (outdoors > 0.0 && COLOR.a > 0.5 && blade_uv.x > 0.0) {
		float edge = max(abs(2.0 * blade_uv.y - 1.0), blade_uv.x);
		float ice = smoothstep(0.82, 1.0, edge + 0.22 * (speckle - 0.5)) * (0.47 + 0.46 * pigment_noise(place * 67.0));
		color = mix(color, FROST, ice * frost_cover * 0.87);
		float damp = max(max(morning_dew, wet_ground), wetness) * (1.0 - frost_cover);
		if (damp > 0.0 && length(VERTEX) < 4.0) {
			// Anchor beads to the curved leaf. A dark foot, a cool lower
			// crescent and a tiny warm reflection give each bead volume.
			vec2 tile = blade_uv * vec2(6.0, 3.0);
			float seed = hash21(floor(tile) + floor(MODEL_MATRIX[3].xz * 9.0));
			vec2 q = fract(tile) - 0.5 - (vec2(fract(seed * 31.0), fract(seed * 47.0)) - 0.5) * 0.53;
			// Convert the offset from leaf coordinates into lengths along
			// the original surface. Wide leaves would stretch the beads.
			vec2 dx = dFdx(tile);
			vec2 dy = dFdy(tile);
			float area = max(abs(determinant(mat2(dx, dy))), 0.00000001);
			vec3 along = (dFdx(rest) * dy.y - dFdy(rest) * dx.y) / area;
			vec3 across = (dFdy(rest) * dx.x - dFdx(rest) * dy.x) / area;
			q *= clamp(vec2(length(along), length(across)), vec2(0.055), vec2(0.46));
			q /= 0.004 + 0.012 * seed;
			float r = length(q);
			float amount = smoothstep(0.48, 0.77, seed) * damp * (1.0 - smoothstep(1.8, 4.0, length(VERTEX)));
			color *= 1.0 - 0.38 * amount * (1.0 - smoothstep(0.77, 1.38, length(q - vec2(0.16, 0.19))));
			float glint = 1.0 - smoothstep(0.1, 0.39, length(q + vec2(0.3, 0.35)));
			float rim = smoothstep(0.31, 0.92, r) * (0.48 + q.y * 0.36);
			vec3 bead = color * 0.83 + vec3(0.065, 0.14, 0.19) + rim * vec3(0.47, 0.59, 0.61) + glint;
			color = mix(color, bead, amount * (1.0 - smoothstep(0.82, 1.04, r)));
		}
		color += vec3(0.48, 0.52, 0.54) * splash(place, TIME, length(VERTEX)) * max(world_normal.y, 0.0);
	}
	ALBEDO = mix(color * (1.0 + wetness * 0.08), SNOW, snow_on(world_normal.y, speckle) * outdoors * mix(0.8 * (1.0 - sheltered), 1.0, turf));
	ALBEDO = garden_albedo(ALBEDO);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sunlight = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? garden_sun(LIGHT, INV_VIEW_MATRIX, TIME) : 1.0);
	float face = dot(NORMAL, LIGHT);
	float lit = 0.53 * smoothstep(-0.28, 0.47, face) + 0.32 * smoothstep(0.12, 1.0, face);
	if (leaf_light < 0.05) {
		float glint = clamp(dot(reflect(-LIGHT, NORMAL), VIEW), 0.0, 1.0);
		float wax = 0.088 * pow(glint, 11.0) + 0.29 * pow(glint, 48.0);
		if (crop == 4 || crop == 5 || crop == 7) {
			wax *= 0.24;
		}
		SPECULAR_LIGHT += LIGHT_COLOR / PI * (wax * sunlight * max(face, 0.0));
	}
	// Pool cool shadow under the rosette, preserving the bright upper fans.
	float crown = smoothstep(0.06, 0.57, rest.y);
	float shelter = leaf_light * (1.0 - crown) * (1.0 - 0.46 * canopy_light);
	lit *= 1.0 - 0.24 * shelter;
	float thin = leaf_light * smoothstep(0.14, 0.96, -face);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 glow = vec3(0.185, 0.168, 0.061) * (thin + rim * max(face, 0.0));
	vec3 fill = vec3(0.105, 0.098, 0.116);
	if (LIGHT_IS_DIRECTIONAL) {
		float elevation = dot(NORMAL, VIEW_MATRIX[1].xyz);
		// Transmitted sun gathers at thin, curled margins. Use the incident
		// angle so the highlight travels around each fold as the sun moves.
		float grazing = smoothstep(0.23, 0.91, abs(face)) * smoothstep(-0.17, 0.65, elevation);
		float scatter = margin_light * canopy_light * leaf_light * grazing;
		fill *= mix(vec3(1.0), vec3(0.64, 0.76, 0.95), shelter);
		// Broad waxy reflection on the upper side of a blade.
		float sky_glint = max(dot(reflect(-LIGHT, NORMAL), VIEW), 0.0);
		float wax_leaf = leaf_light * smoothstep(0.0, 0.88, elevation) * max(face, 0.0);
		SPECULAR_LIGHT += LIGHT_COLOR / PI * vec3(0.066, 0.061, 0.032)
			* (wax_leaf * pow(sky_glint, 5.0) * sunlight * canopy_light);
		glow += vec3(0.22, 0.196, 0.078) * scatter * (0.44 + 0.56 * abs(face));
		fill += vec3(0.09, 0.083, 0.022) * scatter * (1.0 - sunlight);
		fill += garden_bounce(elevation, lit * sunlight);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		// Let a little more direct light through thin, backlit leaf margins.
		glow += vec3(0.105, 0.103, 0.05) * leaf_light * canopy_light
			* (thin + rim * smoothstep(-0.4, 0.48, face));
#endif
		// Filter light through the blade even where the next leaf casts shade.
		fill += vec3(0.086, 0.093, 0.024) * thin * canopy_light * (1.0 - ATTENUATION);
	} else {
		fill *= ATTENUATION;
	}
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * ((lit + glow) * sunlight + fill * (1.0 - lit * sunlight));
}
