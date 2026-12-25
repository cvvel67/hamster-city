shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, fog_disabled;
#include "common.gdshaderinc"
// Petals, leaves, snowflakes, dandelion fluff and fireflies floating through the visible part of the garden.
uniform vec3 focus = vec3(48.0, 0.0, 62.0);
uniform vec3 box = vec3(36.0, 13.0, 36.0);
uniform float fall = 0.7;
uniform float drift = 0.6;
uniform float sway = 0.35;
uniform float scale = 1.0;
uniform float spin = 1.0;
uniform float extra = 0.0;  // seconds gained by gusts
uniform float glow = 0.0;   // 1 = fireflies: only at night, pulsing, close to the ground
varying float v_pulse;

void vertex() {
	float id = float(INSTANCE_ID);
	vec3 h = vec3(hash11(id * 1.7 + 1.3), hash11(id * 2.3 + 5.1), hash11(id * 3.1 + 9.7));
	vec3 p = h * box;
	p.y -= (city_time + extra * 0.5) * fall * mix(0.65, 1.25, h.x);
	p.xz += vec2(0.8, 0.6) * (city_time + extra * 2.0) * drift * (0.6 + 0.8 * h.y);
	vec3 o = vec3(focus.x - box.x * 0.5, focus.y, focus.z - box.z * 0.5);
	p = o + mod(p - o, box);
	vec3 q = (p - o) / box;
	float edge = smoothstep(0.0, 0.08, q.x) * smoothstep(1.0, 0.92, q.x) * smoothstep(0.0, 0.08, q.z) * smoothstep(1.0, 0.92, q.z) * smoothstep(0.0, 0.05, q.y) * smoothstep(1.0, 0.85, q.y);
	float t = city_time * (0.7 + h.z) + id * 1.9;
	p += vec3(sin(t), sin(t * 0.7 + 2.0) * 0.4, cos(t * 0.83)) * sway;
	v_pulse = 1.0;
	if (glow > 0.5) {
		v_pulse = smoothstep(0.1, 0.9, sin(city_time * (0.9 + h.x) + id * 2.4) * 0.5 + 0.5);
		edge *= smoothstep(0.55, 0.9, night) * (0.35 + 0.65 * v_pulse);
	}
	// nothing large flies past the lens
	edge *= smoothstep(3.0, 9.0, distance(p, CAMERA_POSITION_WORLD));
	mat3 r = rot_axis(normalize(h * 2.0 - 1.0 + vec3(0.01)), t * spin);
	VERTEX = p + r * VERTEX * scale * edge * (0.75 + 0.5 * h.y);
}

void fragment() {
	vec3 c = to_lin(COLOR.rgb);
	ALBEDO = SHOW(glow > 0.5 ? glow_color * (0.8 + 2.2 * v_pulse) : c * (amb_sky * 1.5 + 0.42 * (1.0 - night)));
}
