shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, fog_disabled;
#include "common.gdshaderinc"
global uniform vec3 bg_top;
global uniform vec3 bg_bottom;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying float v_wy;

void vertex() {
	v_wy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float n = texture(noise_tex, vec2(UV.x * 0.11, UV.y * 0.10 - city_time * 0.30)).r;
	float m = texture(noise_tex, vec2(UV.x * 0.23 + 0.4, UV.y * 0.16 - city_time * 0.42)).r;
	float s = smoothstep(0.95, 1.18, n + m);
	vec3 c = mix(to_lin(vec3(0.42, 0.76, 0.78)), vec3(0.95, 1.0, 1.0), clamp(s + smoothstep(0.72, 1.0, abs(UV.x)) * 0.7 + smoothstep(0.86, 1.0, UV2.x) * 0.5, 0.0, 1.0));
	ALBEDO = SHOW(c * (amb_sky * 1.2 + 0.34 * (1.0 - night)));
	float edge = 1.0 - smoothstep(0.80, 1.0, abs(UV.x) + (n - 0.5) * 0.4);
	ALPHA = edge * mix(0.75, 0.96, s) * smoothstep(-4.6, -1.6, v_wy) * smoothstep(0.0, 0.05, UV2.x + 0.02);
}
