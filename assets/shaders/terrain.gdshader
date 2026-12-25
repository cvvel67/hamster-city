shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, fog_disabled;
#include "common.gdshaderinc"
#include "lamps.gdshaderinc"

// Ground: region tint + painted noise + dynamic paint map (paths, paving, soil, contact shade).
global uniform vec4 season_ground; // rgb tint, a strength
uniform sampler2D tint_map : source_color, filter_linear, repeat_disable;
uniform sampler2D static_map : filter_linear, repeat_disable;  // r AO, g shore, b gravel, a rim
uniform sampler2D paint_map : filter_linear, repeat_disable;   // r trail, g paving, b soil, a contact shade
uniform sampler2D wear_map : filter_linear, repeat_disable;    // paw traffic, one texel per tile
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float map_size = 96.0;
uniform vec4 grid_focus = vec4(0.0); // xz centre, radius, strength (shown while building)

varying vec3 wp;
varying float v_ao;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = wp.xz / map_size;
	vec4 st = texture(static_map, uv);
	vec4 pm = texture(paint_map, uv);
	vec4 big = texture(noise_tex, wp.xz * 0.042);
	vec4 mid = texture(noise_tex, wp.zx * 0.13 + 0.37);
	vec4 fin = texture(noise_tex, wp.xz * 0.125);
	vec3 g = READ(texture(tint_map, uv).rgb);
	g = mix(g, g * season_ground.rgb * 2.0, season_ground.a);
	// broad painterly patches, then small blade strokes
	g *= mix(0.80, 1.16, smoothstep(0.25, 0.75, big.r));
	g = mix(g, g * vec3(1.20, 1.06, 0.62), smoothstep(0.52, 0.78, mid.r) * 0.55);
	g *= 1.0 - fin.g * 0.16 * (0.4 + mid.r);
	g += g * 0.10 * smoothstep(0.62, 0.9, fin.r);
	float n = fin.r - 0.5;
	// gravel and shore sand
	float sand = smoothstep(0.42, 0.62, st.b + n * 0.55);
	vec3 sandc = to_lin(vec3(0.88, 0.76, 0.55)) * (0.84 + 0.30 * mid.r);
	float peb = smoothstep(0.35, 0.8, texture(noise_tex, wp.xz * 0.21).b) * step(0.72, fract(fin.a * 7.0));
	sandc = mix(sandc, to_lin(vec3(0.74, 0.71, 0.66)), peb * 0.75);
	g = mix(g, sandc, sand);
	float deep = smoothstep(0.52, 0.78, st.g);
	g = mix(g, to_lin(vec3(0.30, 0.46, 0.42)), deep);
	// tilled soil under fields and building aprons
	float soil = smoothstep(0.40, 0.56, pm.b + n * 0.34);
	vec3 soilc = to_lin(vec3(0.62, 0.45, 0.31)) * (0.82 + 0.34 * mid.r) * (1.0 - 0.18 * fin.g);
	g = mix(g, soilc, soil * 0.92);
	// worn trail: grass thins out first, then packed earth
	float wr = texture(wear_map, uv).r;
	wr *= 1.35 - 0.35 * wr;
	float tr = max(pm.r, wr) + n * 0.42;
	vec3 trailc = to_lin(vec3(0.85, 0.70, 0.48)) * (0.86 + 0.24 * mid.r);
	g = mix(g, mix(g, trailc, 0.45), smoothstep(0.20, 0.42, tr));
	g = mix(g, trailc, smoothstep(0.42, 0.58, tr));
	// paving stones
	float pv = pm.g + n * 0.12;
	float paved = smoothstep(0.40, 0.50, pv);
	if (paved > 0.001) {
		vec4 cb = fin;
		float hi = texture(noise_tex, wp.xz * 0.125 + vec2(0.006, 0.004)).b;
		vec3 stone = to_lin(mix(vec3(0.80, 0.74, 0.64), vec3(0.93, 0.87, 0.75), cb.a));
		stone *= 0.92 + 0.16 * mid.r + (cb.b - hi) * 0.55;
		vec3 grout = to_lin(vec3(0.60, 0.50, 0.37));
		vec3 pave = mix(grout, stone, smoothstep(0.10, 0.45, cb.b));
		float rim = smoothstep(0.40, 0.50, pv) * (1.0 - smoothstep(0.52, 0.70, pv));
		pave = mix(pave, pave * 0.86, rim);
		g = mix(g, pave, paved);
	}
	float cover = snow * smoothstep(0.30, 0.62, 0.72 + n * 0.5 - max(pm.r, wr) * 0.45 - pm.b * 0.22 - pm.g * 0.55 - deep) * (1.0 - deep);
	g = mix(g, vec3(0.84, 0.89, 0.97) * (0.93 + 0.1 * mid.r), cover);
	// rain: everything a shade deeper, puddles gather on trodden ground and between the stones
	if (wet > 0.01) {
		float open = max(max(pm.r, wr), max(pm.g * 0.8, pm.b * 0.7));
		float pool = texture(noise_tex, wp.zx * 0.115 + 0.13).r * 0.6 + texture(noise_tex, wp.xz * 0.06 + 0.4).r * 0.4;
		pool += open * 0.10 * (1.0 - soil * 0.8) + n * 0.03 - (1.0 - wet) * 0.30;
		float pud = smoothstep(0.655, 0.675, pool) * (1.0 - deep);
		float lip = smoothstep(0.625, 0.655, pool) * (1.0 - pud) * (1.0 - deep);
		g *= mix(vec3(1.0), vec3(0.78, 0.82, 0.84), wet);
		vec2 q = wp.xz * 1.7;
		vec2 id = floor(q);
		float h = hash11(id.x * 17.0 + id.y * 91.0);
		vec2 o = fract(q) - 0.5 - (vec2(h, fract(h * 7.3)) - 0.5) * 0.4;
		float tt = fract(city_time * 1.1 + h * 5.0);
		float ring = (1.0 - smoothstep(0.02, 0.05, abs(length(o) - tt * 0.34))) * (1.0 - tt) * smoothstep(0.5, 0.9, wet);
		// a mirror of the grey sky with a bright rim of light at one side
		vec3 mir = mix(vec3(dot(amb_sky, vec3(0.34))), amb_sky, 0.45) * vec3(1.12, 1.24, 1.26) * (0.92 + 0.22 * mid.g) + ring * 0.25;
		g *= 1.0 - lip * 0.22;
		g = mix(g, mir, pud * 0.80);
	}
	float ao = st.r * (1.0 - pm.a * 0.62);
	if (grid_focus.w > 0.0) {
		vec2 gl = abs(fract(wp.xz) - 0.5);
		float line = smoothstep(0.455, 0.49, max(gl.x, gl.y));
		float r = 1.0 - smoothstep(grid_focus.z * 0.55, grid_focus.z, distance(wp.xz, grid_focus.xy));
		g = mix(g, vec3(1.0, 0.97, 0.85), line * r * grid_focus.w * 0.38);
	}
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	ALBEDO = g;
	EMISSION = g * ambient_of(nw, ao) + g * lamp_light(wp) * 1.6;
	FINISH
	v_ao = ao;
}

void light() {
	float w = clamp((dot(NORMAL, LIGHT) + 0.18) / 1.18, 0.0, 1.0);
	DIFFUSE_LIGHT += SUN(LIGHT_COLOR / PI * ATTENUATION * w * mix(0.55, 1.0, v_ao));
}
