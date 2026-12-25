shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// Building plot under a ghost: soft fill, tile lines, running stitch and an arrow at the front door.
uniform vec4 tint : source_color = vec4(0.45, 0.75, 0.3, 1.0);
uniform float tiles = 3.0;
#include "common.gdshaderinc"

void vertex() {
	VERTEX.y += 0.045;
}

void fragment() {
	vec2 p = (UV - 0.5) * tiles;             // tile units, +y towards the front
	vec2 q = abs(p) - (tiles * 0.5 - 0.35);
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.35;
	float aa = fwidth(d) + 0.004;
	float inside = 1.0 - smoothstep(-aa, aa, d);
	float rim = 1.0 - smoothstep(0.045, 0.045 + aa, abs(d + 0.07));
	vec2 g = abs(fract(p + tiles * 0.5) - 0.5);
	float grid = smoothstep(0.5 - 0.045, 0.5, max(g.x, g.y)) * 0.35;
	float a = inside * (0.34 + grid) + rim * 0.6;
	// chevron pointing out of the front side
	vec2 c = p - vec2(0.0, tiles * 0.5 - 0.62 + sin(city_time * 4.0) * 0.05);
	float ch = abs(c.y + abs(c.x) * 0.8) - 0.07;
	a = max(a, (1.0 - smoothstep(0.0, 0.05, ch)) * step(abs(c.x), 0.34) * 0.95);
	vec3 col = mix(READ(tint.rgb), vec3(1.0), rim * 0.55 + (1.0 - smoothstep(0.0, 0.05, ch)) * step(abs(c.x), 0.34) * 0.8);
	ALBEDO = SHOW(col);
	ALPHA = clamp(a, 0.0, 1.0) * tint.a;
}
