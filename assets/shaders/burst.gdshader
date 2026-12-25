shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_opaque, fog_disabled;
#include "common.gdshaderinc"
// Pooled little effects; INSTANCE_CUSTOM = tint rgb and how much of it to use.
uniform float opacity = 1.0;
varying float v_n;

void vertex() {
	COLOR.rgb = mix(to_lin(COLOR.rgb), INSTANCE_CUSTOM.rgb, INSTANCE_CUSTOM.a);
	v_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
}

void fragment() {
	ALBEDO = SHOW(COLOR.rgb * (0.80 + 0.25 * v_n) * mix(vec3(1.0), vec3(0.42, 0.48, 0.72), night));
	ALPHA = opacity;
}
