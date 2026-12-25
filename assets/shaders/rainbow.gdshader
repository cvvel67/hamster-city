shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never, blend_mix, fog_disabled;
#include "common.gdshaderinc"
// UV.x along the arch, UV.y across the bands.
uniform float show = 1.0;

void fragment() {
	float y = clamp(UV.y, 0.0, 1.0);
	vec3 c = vec3(0.0);
	const vec3 band[7] = vec3[](vec3(0.66, 0.56, 0.88), vec3(0.46, 0.62, 0.92), vec3(0.42, 0.80, 0.80), vec3(0.62, 0.84, 0.46), vec3(1.0, 0.88, 0.42), vec3(1.0, 0.68, 0.38), vec3(0.96, 0.46, 0.44));
	float f = y * 6.0;
	int i = int(floor(f));
	c = mix(band[i], band[min(i + 1, 6)], smoothstep(0.25, 0.75, fract(f)));
	float edge = smoothstep(0.0, 0.14, y) * smoothstep(1.0, 0.86, y);
	float ends = smoothstep(0.02, 0.20, UV.x) * smoothstep(0.98, 0.80, UV.x);
	// it draws itself from one foot to the other
	float grow = smoothstep(0.0, 0.12, show * 1.12 - UV.x);
	ALBEDO = SHOW(to_lin(c));
	ALPHA = edge * ends * grow * 0.50 * smoothstep(0.0, 0.25, show) * (1.0 - night * 0.8);
}
