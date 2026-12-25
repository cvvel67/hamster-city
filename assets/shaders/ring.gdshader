shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never, blend_mix, fog_disabled;
#include "common.gdshaderinc"
// One flat splash: a ring that opens and fades. INSTANCE_CUSTOM.x = birth time.
varying float v_t;

void vertex() {
	v_t = clamp((city_time - INSTANCE_CUSTOM.x) / 0.42, 0.0, 1.0);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float w = 0.13 * (1.0 - v_t) + 0.02;
	float a = (1.0 - smoothstep(w * 0.5, w, abs(r - v_t * 0.86))) * (1.0 - v_t);
	a = max(a, (1.0 - smoothstep(0.0, 0.16, r)) * (1.0 - smoothstep(0.0, 0.35, v_t)));
	ALBEDO = SHOW(mix(vec3(0.92, 0.97, 1.0), vec3(0.45, 0.55, 0.85), night));
	ALPHA = a * 0.75;
}
