shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never, blend_add, fog_disabled;
#include "common.gdshaderinc"
uniform float show = 1.0;

void fragment() {
	float along = UV.x;                      // 0 tail .. 1 head
	float w = mix(0.05, 0.42, along * along);
	float a = (1.0 - smoothstep(w * 0.4, w, abs(UV.y - 0.5) * 2.0)) * along * along;
	float head = 1.0 - smoothstep(0.0, 0.10, length((UV - vec2(0.955, 0.5)) * vec2(1.0, 0.16)));
	ALBEDO = SHOW(mix(vec3(0.55, 0.70, 1.0), vec3(1.0, 0.95, 0.75), along) * (a + head * 2.0) * show);
}
