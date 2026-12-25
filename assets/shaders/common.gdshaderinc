// Shared look of Hamster City: painted vertex colours, tinted AO, wrapped sun, hemisphere ambient.
global uniform float city_time;
global uniform float night;
global uniform float snow;
global uniform float wet;   // 0 dry .. 1 pouring
global uniform vec3 amb_sky;
global uniform vec3 amb_ground;
global uniform vec3 glow_color;
global uniform vec4 wind;

vec3 to_lin(vec3 c) {
	return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878);
}

// The browser renderer reads ALBEDO and EMISSION as sRGB and, with shadows on, adds the sun in a second
// pass on top of the already encoded picture. SHOW, FINISH and SUN make both renderers paint the same;
// READ is for source_color textures and uniforms, which it hands over undecoded.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
global uniform float split_light;
#ifndef SPLIT
#define SPLIT split_light
#endif
varying vec3 v_alb;
varying vec3 v_emi;
vec3 to_srgb(vec3 c) {
	c = max(c, vec3(0.0));
	return mix(1.055 * pow(c, vec3(0.41667)) - 0.055, c * 12.92, lessThan(c, vec3(0.0031308)));
}
vec3 sunlit(vec3 l, vec3 alb, vec3 emi) {
	vec3 add = to_lin(to_srgb(emi + alb * l) - to_srgb(emi));
	return mix(l, add / max(alb, vec3(0.003)), SPLIT);
}
#define READ(c) to_lin(c)
#define SHOW(c) to_srgb(c)
#define FINISH v_alb = ALBEDO; v_emi = EMISSION; ALBEDO = to_srgb(ALBEDO); EMISSION = to_srgb(EMISSION);
#define SUN(l) sunlit(l, v_alb, v_emi)
#else
#define READ(c) (c)
#define SHOW(c) (c)
#define FINISH
#define SUN(l) (l)
#endif

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

mat3 rot_axis(vec3 a, float t) {
	float c = cos(t), s = sin(t), k = 1.0 - c;
	return mat3(
		vec3(a.x * a.x * k + c, a.x * a.y * k + a.z * s, a.x * a.z * k - a.y * s),
		vec3(a.x * a.y * k - a.z * s, a.y * a.y * k + c, a.y * a.z * k + a.x * s),
		vec3(a.x * a.z * k + a.y * s, a.y * a.z * k - a.x * s, a.z * a.z * k + c));
}

// Hemisphere ambient with violet-tinted occlusion, the base of every shaded surface.
vec3 ambient_of(vec3 n_world, float ao) {
	vec3 a = mix(amb_ground, amb_sky, n_world.y * 0.5 + 0.5);
	return a * mix(vec3(0.34, 0.26, 0.36), vec3(1.0), ao);
}

vec2 wind_push(vec3 wp, float w) {
	float g = sin(city_time * 1.1 + wp.x * 0.35 + wp.z * 0.27) * 0.6 + sin(city_time * 2.7 + wp.x * 1.3 - wp.z * 0.9) * 0.25 + 0.35;
	return wind.xy * wind.z * g * w * 0.11;
}
