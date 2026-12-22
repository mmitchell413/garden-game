shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// Netting and cloth over a bed. UVs are in units, so the weave is the same on every bed.
#include "toon_light.gdshaderinc"
#include "season.gdshaderinc"

uniform vec4 color : source_color = vec4(0.95, 0.95, 0.92, 0.5);
uniform bool is_net = true;
uniform float mesh_size = 0.16;

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float cover = color.a;
	if (is_net) {
		// Threads run on the diagonal. Far away they blend into an even haze.
		vec2 weave = vec2(UV.x + UV.y, UV.x - UV.y) / mesh_size;
		vec2 blur = fwidth(weave);
		vec2 from_thread = abs(fract(weave) - 0.5);
		vec2 thread = smoothstep(vec2(0.40) - blur, vec2(0.44) + blur, from_thread);
		float near = 1.0 - smoothstep(0.25, 0.7, max(blur.x, blur.y));
		cover *= mix(0.32, max(thread.x, thread.y), near);
	}
	vec3 world_normal = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	ALBEDO = mix(color.rgb, SNOW, snow_on(abs(world_normal.y), 0.3));
	ALPHA = cover * (1.0 - planning * 0.75);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
