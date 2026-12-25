// Soft out-of-focus garden behind the diorama. tall = height of the screen / its width.
global uniform vec3 bg_top;
global uniform vec3 bg_bottom;
global uniform float city_time;
global uniform float night;

float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

vec3 backdrop(vec2 uv, float tall) {
	vec3 c = mix(bg_top, bg_bottom, smoothstep(0.0, 1.0, uv.y));
	vec2 asp = vec2(1.0, tall);
	float b = 0.0;
	for (int k = 0; k < 2; k++) {
		float s = k == 0 ? 3.0 : 5.0;
		vec2 p = uv * asp * s + vec2(city_time * 0.006 * float(k + 1), city_time * 0.004);
		vec2 i = floor(p);
		vec2 f = fract(p) - 0.5;
		vec2 o = vec2(h1(i + 3.1), h1(i + 7.7)) * 0.5 - 0.25;
		float r = 0.16 + 0.16 * h1(i + 1.3);
		b += (1.0 - smoothstep(r * 0.80, r, length(f - o))) * (0.35 + 0.65 * h1(i + 9.0));
	}
	c += vec3(1.0, 0.97, 0.85) * b * mix(0.030, 0.006, night);
	if (night > 0.01) {
		// stars fade towards the horizon, the moon hangs in the upper right
		vec2 q = uv * asp * 26.0;
		vec2 i = floor(q);
		vec2 o = vec2(h1(i + 2.2), h1(i + 5.9)) * 0.7 + 0.15;
		float mag = h1(i + 11.4);
		float tw = 0.6 + 0.4 * sin(city_time * (1.0 + mag * 2.0) + mag * 40.0);
		float st = step(0.62, mag) * (1.0 - smoothstep(0.02, 0.05 + 0.05 * step(0.94, mag), length(fract(q) - o))) * tw;
		c += vec3(0.95, 0.95, 1.0) * st * night * (1.0 - smoothstep(0.15, 0.55, uv.y)) * 0.8;
		vec2 m = (uv - vec2(0.77, 0.0)) * asp - vec2(0.0, 0.26);
		float r = length(m);
		float disc = 1.0 - smoothstep(0.066, 0.069, r);
		float cut = 1.0 - smoothstep(0.066, 0.070, length(m - vec2(0.030, -0.014)));
		c = mix(c, vec3(1.0, 0.96, 0.82), clamp(disc - cut, 0.0, 1.0) * night);
		c += vec3(0.55, 0.62, 0.95) * exp(-r * 9.0) * 0.16 * night;
	}
	return c;
}
