shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded, shadows_disabled, fog_disabled;
#include "common.gdshaderinc"
// Soap bubble: almost nothing in the middle, rainbow film on the rim, one small window of light.
void fragment() {
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float film = f * 6.0 + UV.y * 3.0 + TIME * 0.4;
	vec3 c = 0.62 + 0.38 * cos(film + vec3(0.0, 2.1, 4.2));
	float glint = smoothstep(0.93, 0.97, dot(NORMAL, normalize(vec3(-0.45, 0.62, 0.65))));
	ALBEDO = SHOW(mix(c, vec3(1.0), glint));
	ALPHA = clamp(0.05 + pow(f, 2.2) * 0.75 + glint * 0.8, 0.0, 0.92);
}
