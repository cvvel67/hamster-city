shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never, blend_mix, fog_disabled;
#include "common.gdshaderinc"
// Rain as a cloud of thin streaks around the camera focus, all placed and moved by the vertex shader.
uniform vec3 focus = vec3(48.0, 0.0, 62.0);
uniform vec3 box = vec3(36.0, 15.0, 36.0);
uniform float fall = 17.0;
uniform vec2 slant = vec2(0.10, 0.05);
uniform float amount = 1.0;
uniform float width = 0.0011;
varying float v_a;

void vertex() {
	float id = float(INSTANCE_ID);
	vec3 h = vec3(hash11(id * 1.7 + 1.3), hash11(id * 2.3 + 5.1), hash11(id * 3.1 + 9.7));
	float sp = fall * mix(0.85, 1.15, h.x);
	vec3 p = h * box;
	p.y -= city_time * sp;
	p.xz -= slant * p.y;
	vec3 o = vec3(focus.x - box.x * 0.5, focus.y - 1.0, focus.z - box.z * 0.5);
	p = o + mod(p - o, box);
	vec3 dir = normalize(vec3(slant.x, -1.0, slant.y));
	vec3 side = normalize(cross(dir, CAMERA_DIRECTION_WORLD));
	float len = mix(0.45, 0.85, h.z);
	// about one pixel and a half wide at any distance, nothing right in front of the lens
	float d = distance(p, CAMERA_POSITION_WORLD);
	VERTEX = p + dir * VERTEX.y * len + side * VERTEX.x * width * d;
	v_a = step(fract(h.x * 13.7 + h.y * 5.1), amount) * (0.15 + 0.85 * UV.y) * smoothstep(5.0, 12.0, d);
}

void fragment() {
	ALBEDO = SHOW(mix(vec3(0.86, 0.94, 1.0), vec3(0.42, 0.52, 0.80), night));
	ALPHA = v_a * 0.50;
}
