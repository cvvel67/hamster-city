shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, depth_draw_never, blend_mix, fog_disabled;
#include "common.gdshaderinc"

uniform sampler2D static_map : filter_linear, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float map_size = 96.0;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(city_time * 1.3 + wp.x * 1.1 + wp.z * 0.8) * 0.012;
}

void fragment() {
	float shore = texture(static_map, wp.xz / map_size).g;
	float d = clamp((shore - 0.435) / 0.48, 0.0, 1.0);
	float t = city_time;
	float n1 = texture(noise_tex, wp.xz * 0.085 + vec2(t * 0.011, t * 0.007)).r;
	float n2 = texture(noise_tex, wp.xz * 0.13 - vec2(t * 0.013, -t * 0.009)).r;
	float rip = n1 + n2;
	vec3 shallow = to_lin(vec3(0.60, 0.86, 0.80));
	vec3 deepc = to_lin(vec3(0.20, 0.55, 0.64));
	vec3 c = mix(shallow, deepc, smoothstep(0.05, 0.85, d + (rip - 1.0) * 0.22));
	// ring lines rolling towards the bank
	float band = sin(shore * 58.0 + t * 1.25 + (n1 - 0.5) * 9.0);
	float foam = smoothstep(0.62, 0.92, band) * (1.0 - smoothstep(0.05, 0.30, d)) * 0.5;
	foam = max(foam, 1.0 - smoothstep(0.0, 0.05, d + (n2 - 0.5) * 0.05));
	float crest = smoothstep(1.22, 1.40, rip) * 0.17;
	float glint = smoothstep(1.40, 1.50, rip) * (1.0 - night);
	c = mix(c, vec3(0.93, 0.98, 0.97), clamp(foam + crest, 0.0, 1.0));
	if (wet > 0.01) {
		vec2 q = wp.xz * 2.3;
		vec2 id = floor(q);
		float h = hash11(id.x * 13.0 + id.y * 57.0);
		vec2 o = fract(q) - 0.5 - (vec2(h, fract(h * 9.1)) - 0.5) * 0.4;
		float tt = fract(t * 1.2 + h * 7.0);
		c += (1.0 - smoothstep(0.02, 0.06, abs(length(o) - tt * 0.36))) * (1.0 - tt) * 0.30 * wet;
	}
	// winter: a skating rink with fine cracks and drifts along the banks
	float still = texture(noise_tex, wp.xz * 0.06).r;
	float crack = 1.0 - smoothstep(0.0, 0.016, abs(still - 0.5));
	vec3 ice = mix(to_lin(vec3(0.62, 0.84, 0.92)), to_lin(vec3(0.80, 0.93, 0.97)), smoothstep(0.35, 0.65, texture(noise_tex, wp.zx * 0.11).r));
	ice = mix(ice, vec3(0.95, 0.98, 1.0), max(crack * 0.7, 1.0 - smoothstep(0.02, 0.22, d + (still - 0.5) * 0.3)));
	c = mix(c, ice, snow);
	glint *= 1.0 - snow;
	ALBEDO = c;
	EMISSION = c * (amb_sky * 0.95) + vec3(1.0, 0.97, 0.85) * glint * 0.55;
	FINISH
	ALPHA = mix(mix(0.62, 0.94, smoothstep(0.0, 0.5, d + foam)), 1.0, snow);
}

void light() {
	float w = clamp(dot(NORMAL, LIGHT) * 0.8 + 0.2, 0.0, 1.0);
	DIFFUSE_LIGHT += SUN(LIGHT_COLOR / PI * mix(0.45, 1.0, ATTENUATION) * w);
}
