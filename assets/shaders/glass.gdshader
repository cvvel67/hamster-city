shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, depth_draw_never, blend_mix, cull_back, unshaded, fog_disabled;
#include "common.gdshaderinc"
varying float v_y;

void vertex() {
	v_y = VERTEX.y;
}

void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	vec3 h = normalize(VIEW + normalize(vec3(-0.45, 0.75, 0.55)));
	float s = smoothstep(0.975, 0.992, dot(NORMAL, h)) * 0.55;
	float streak = smoothstep(0.02, 0.0, abs(dot(NORMAL, normalize(vec3(-0.75, 0.25, 0.6))) - 0.93)) * 0.22;
	vec3 c = mix(vec3(0.82, 0.95, 0.92), vec3(1.0), s);
	ALBEDO = SHOW(c * (amb_sky * 1.35 + 0.18));
	ALPHA = clamp(f * 0.42 + s + streak + 0.035, 0.0, 0.85);
}
