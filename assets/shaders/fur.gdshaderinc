// Hamster coats, painted per pixel from the rest pose so that one light mesh serves everybody.
// 0-13 are everyday coats, 14-29 rare ones; data/coats.json uses the same numbers.

const int EVERYDAY = 14;
const int C_TIGER = 14;
const int C_FOG = 15;
const int C_BEE = 16;
const int C_COW = 17;
const int C_MINT = 18;
const int C_CHINA = 19;
const int C_BERRY = 20;
const int C_STAR = 21;
const int C_SNOW = 22;
const int C_MEADOW = 23;
const int C_MELON = 24;
const int C_PUMPKIN = 25;
const int C_RAINBOW = 26;
const int C_PANDA = 27;
const int C_FOX = 28;
const int C_GOLD = 29;

const vec3 FUR_A[30] = vec3[](vec3(0.92, 0.62, 0.30), vec3(0.97, 0.85, 0.65), vec3(0.82, 0.48, 0.27), vec3(0.69, 0.67, 0.69), vec3(0.56, 0.37, 0.27), vec3(0.99, 0.96, 0.91), vec3(0.97, 0.95, 0.93), vec3(0.32, 0.29, 0.33), vec3(0.86, 0.73, 0.55), vec3(0.62, 0.67, 0.73), vec3(0.96, 0.71, 0.50), vec3(0.98, 0.80, 0.30), vec3(0.78, 0.58, 0.40), vec3(0.90, 0.87, 0.84),
	vec3(0.97, 0.60, 0.22), vec3(0.74, 0.82, 0.89), vec3(0.99, 0.77, 0.22), vec3(0.99, 0.97, 0.93), vec3(0.64, 0.89, 0.77), vec3(0.96, 0.97, 1.0), vec3(0.90, 0.28, 0.30), vec3(0.17, 0.20, 0.42), vec3(0.82, 0.92, 1.0), vec3(0.62, 0.80, 0.38), vec3(0.42, 0.71, 0.36), vec3(0.96, 0.55, 0.18), vec3(0.98, 0.70, 0.72), vec3(0.98, 0.97, 0.95), vec3(0.90, 0.43, 0.18), vec3(0.96, 0.70, 0.20));
const vec3 FUR_B[30] = vec3[](vec3(1.0, 0.95, 0.86), vec3(1.0, 0.98, 0.94), vec3(0.99, 0.91, 0.80), vec3(0.97, 0.96, 0.95), vec3(0.95, 0.86, 0.76), vec3(1.0, 0.99, 0.97), vec3(1.0, 0.99, 0.98), vec3(0.96, 0.94, 0.92), vec3(1.0, 0.97, 0.91), vec3(0.96, 0.97, 0.98), vec3(1.0, 0.95, 0.90), vec3(1.0, 0.96, 0.82), vec3(0.98, 0.92, 0.83), vec3(1.0, 0.98, 0.96),
	vec3(1.0, 0.96, 0.88), vec3(0.95, 0.97, 0.99), vec3(1.0, 0.93, 0.70), vec3(1.0, 0.87, 0.83), vec3(0.94, 1.0, 0.96), vec3(1.0, 1.0, 1.0), vec3(1.0, 0.88, 0.84), vec3(0.55, 0.48, 0.76), vec3(1.0, 1.0, 1.0), vec3(0.97, 0.99, 0.85), vec3(0.91, 0.97, 0.82), vec3(1.0, 0.88, 0.60), vec3(1.0, 0.99, 0.96), vec3(1.0, 0.99, 0.97), vec3(1.0, 0.97, 0.93), vec3(1.0, 0.93, 0.66));
const vec3 FUR_C[30] = vec3[](vec3(0.92, 0.62, 0.30), vec3(0.93, 0.76, 0.52), vec3(0.66, 0.36, 0.20), vec3(0.97, 0.96, 0.95), vec3(0.42, 0.26, 0.20), vec3(0.93, 0.62, 0.30), vec3(0.30, 0.27, 0.30), vec3(0.32, 0.29, 0.33), vec3(0.86, 0.73, 0.55), vec3(0.62, 0.67, 0.73), vec3(0.88, 0.55, 0.34), vec3(0.98, 0.80, 0.30), vec3(0.98, 0.92, 0.83), vec3(0.62, 0.42, 0.32),
	vec3(0.29, 0.17, 0.15), vec3(1.0, 1.0, 1.0), vec3(0.31, 0.21, 0.18), vec3(0.62, 0.38, 0.24), vec3(0.34, 0.20, 0.16), vec3(0.16, 0.33, 0.69), vec3(0.40, 0.62, 0.28), vec3(1.0, 0.87, 0.46), vec3(0.45, 0.70, 0.95), vec3(0.42, 0.62, 0.26), vec3(0.17, 0.43, 0.22), vec3(0.37, 0.56, 0.24), vec3(0.98, 0.70, 0.72), vec3(0.21, 0.19, 0.22), vec3(0.27, 0.18, 0.18), vec3(1.0, 0.95, 0.72));
const float FUR_S[14] = float[](0.0, 0.0, 0.25, 0.0, 0.0, 0.0, 0.0, 0.0, 0.75, 0.8, 0.0, 0.0, 0.5, 0.0);
const vec3 BOW[6] = vec3[](vec3(0.98, 0.62, 0.66), vec3(0.99, 0.77, 0.56), vec3(0.99, 0.92, 0.60), vec3(0.68, 0.88, 0.62), vec3(0.58, 0.78, 0.95), vec3(0.78, 0.68, 0.94));

// Squares wrapped seamlessly around the body: xy = place inside a square, z = its own number 0..1
vec3 square(vec3 r, float n, float h, float loose) {
	float v = r.y / h;
	float row = floor(v);
	float u = atan(r.x, r.z) / 6.2831853 * n + 0.5 * mod(row, 2.0);
	float id = hash11(mod(floor(u), n) * 17.3 + row * 5.7 + n);
	vec2 o = vec2(fract(id * 13.7), fract(id * 29.3)) - 0.5;
	return vec3(fract(u) - 0.5 - o.x * loose, fract(v) - 0.5 - o.y * loose, id);
}

float star(vec2 q, float k, float inner, float outer, float turn) {
	float a = atan(q.y, q.x) + turn;
	float ray = abs(cos(a * k * 0.5));
	return 1.0 - smoothstep(-0.02, 0.03, length(q) - mix(inner, outer, ray * ray * ray));
}

float petals(vec2 q, float k, float inner, float outer, float turn) {
	float a = atan(q.y, q.x) + turn;
	return 1.0 - smoothstep(-0.03, 0.03, length(q) - mix(inner, outer, abs(cos(a * k * 0.5))));
}

// rgb = colour, a = how much it shines on its own after dark
vec4 coat(vec3 r, int fur, int part) {
	float fz = sin(r.x * 90.0 + r.y * 31.0) * 0.5 + sin(r.y * 74.0 - r.x * 23.0 + r.z * 40.0) * 0.5;
	float e = fz * 0.035;
	float front = smoothstep(0.02, 0.10, r.z);
	float belly = 1.0 - smoothstep(0.93, 1.0, length(vec2(r.x / 0.205, (r.y - 0.24) / 0.225)) + e);
	float muz = 1.0 - smoothstep(0.93, 1.0, length(vec2(r.x / 0.250, (r.y - 0.500) / 0.108)) + e);
	float ear = part == 1 && r.y > 0.70 ? 1.0 : 0.0;
	float arm = part == 2 || part == 3 ? 1.0 : 0.0;
	float back = atan(r.x, -r.z);                 // 0 along the spine
	float crown = smoothstep(0.09, 0.14, length(r.xz)); // squares get too narrow on top of the head
	vec3 a = FUR_A[fur], b = FUR_B[fur], c = FUR_C[fur];
	vec3 k = a;
	float pale = max(belly, muz);
	float glow = 0.0;
	if (fur < EVERYDAY) {
		float blaze = 1.0 - smoothstep(0.85, 1.0, length(vec2(r.x / 0.045, (r.y - 0.62) / 0.13)) + e);
		if (fur == 0 || fur == 4 || fur == 7 || fur == 12) pale = max(pale, blaze);
		vec3 pe = r - vec3(0.15, 0.70, 0.06);
		float spot = 1.0 - smoothstep(0.90, 1.0, length(pe / vec3(0.165, 0.175, 0.30)) + e);
		vec3 pr = r - vec3(-0.12, 0.30, -0.18);
		spot = max(spot, 1.0 - smoothstep(0.90, 1.0, length(pr / vec3(0.25, 0.20, 0.24)) + e));
		float stripe = (1.0 - smoothstep(0.035, 0.06, abs(r.x) + e * 0.2)) * smoothstep(0.10, 0.02, r.z) * smoothstep(0.05, 0.15, r.y);
		k = mix(a, c, spot);
		k = mix(k, c * 0.55, stripe * FUR_S[fur]);
	} else if (fur == C_TIGER) {
		float s = sin(r.y * 41.0 + cos(back) * 2.4 + fz * 0.5) - abs(back) * 0.20;
		float brow = cos(r.x * 66.0) * smoothstep(0.70, 0.75, r.y) * smoothstep(0.17, 0.12, abs(r.x)) * front;
		k = mix(a, c, max(smoothstep(0.28, 0.44, s) * (1.0 - front * step(0.45, r.y)), smoothstep(0.35, 0.55, brow)) * (1.0 - ear));
	} else if (fur == C_FOG) {
		float s = sin(r.y * 23.0 + 3.0 * sin(back * 2.0 + r.y * 7.0)) * 0.5 + 0.5;
		k = mix(a, c, smoothstep(0.45, 0.95, s) * 0.85);
		glow = 0.22;
	} else if (fur == C_BEE) {
		float s = 1.0 - smoothstep(0.20, 0.27, abs(fract(r.y * 6.4 + 0.12) - 0.5) + e * 0.6);
		k = mix(a, c, max(s * step(r.y, 0.43) * (1.0 - arm), ear));
		pale = muz;
	} else if (fur == C_COW) {
		float s = sin(r.x * 9.0 + 2.1 * sin(r.y * 7.0) + 1.3) * sin(r.y * 8.5 + 1.7 * sin(r.z * 9.0) + 0.6) + 0.45 * sin(r.z * 13.0 + r.x * 6.0);
		k = mix(a, c, max(smoothstep(0.30, 0.37, s + e), ear * step(0.0, r.x)));
		pale = muz;
	} else if (fur == C_MINT) {
		vec3 q = square(r, 9.0, 0.19, 0.5);
		float t = q.z * 6.28;
		q.xy = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t))) * q.xy;
		float s = 1.0 - smoothstep(0.15, 0.20, max(abs(q.x) * 1.7, abs(q.y) * 0.9 + q.x * 0.3));
		s *= step(0.25, q.z) * crown;
		k = mix(a, c, s);
		pale *= 0.75 * (1.0 - s);
	} else if (fur == C_CHINA) {
		vec3 q = square(r, 6.0, 0.27, 0.25);
		float s = petals(q.xy, 6.0, 0.13, 0.30, q.z * 6.0) - petals(q.xy, 6.0, 0.05, 0.19, q.z * 6.0) + (1.0 - smoothstep(0.045, 0.075, length(q.xy)));
		vec3 w = square(r + vec3(0.0, 0.135, 0.0), 12.0, 0.135, 0.3);
		s = max(s, (1.0 - smoothstep(0.10, 0.16, length(w.xy))) * step(0.55, w.z)) * crown;
		float line = 1.0 - smoothstep(0.004, 0.010, abs(abs(r.y - 0.445) - 0.014));
		k = mix(a, c, clamp(max(max(s, line), ear * step(0.80, r.y)), 0.0, 1.0));
		pale = max(muz, 0.0);
	} else if (fur == C_BERRY) {
		k = mix(a * 0.88, a, smoothstep(0.0, 0.5, r.y));
		vec3 q = square(r, 11.0, 0.145, 0.25);
		float s = (1.0 - smoothstep(0.10, 0.15, length(q.xy * vec2(1.35, 0.85)))) * crown;
		k = mix(k, vec3(1.0, 0.86, 0.50), s);
		k = mix(k, c, max(ear, smoothstep(0.775, 0.79, r.y + sin(atan(r.x, r.z) * 7.0) * 0.024 + e * 0.3)));
		pale *= 1.0 - s * 0.7;
	} else if (fur == C_STAR) {
		k = mix(vec3(0.33, 0.24, 0.52), a, smoothstep(0.05, 0.55, r.y));
		vec3 q = square(r, 8.0, 0.22, 0.45);
		float s = star(q.xy, 5.0, 0.075, 0.27, q.z * 6.0) * step(0.30, q.z);
		vec3 w = square(r, 17.0, 0.11, 0.5);
		s = max(s, (1.0 - smoothstep(0.09, 0.14, length(w.xy))) * step(0.72, w.z)) * crown;
		float twinkle = 0.65 + 0.35 * sin(city_time * 2.3 + q.z * 40.0);
		k = mix(k, c, s);
		glow = s * twinkle;
		pale *= 1.0 - s;
	} else if (fur == C_SNOW) {
		k = mix(vec3(0.62, 0.80, 0.97), a, smoothstep(0.0, 0.55, r.y));
		vec3 q = square(r, 7.0, 0.25, 0.4);
		float s = max(petals(q.xy, 6.0, 0.045, 0.27, q.z * 3.0), 1.0 - smoothstep(0.06, 0.09, length(q.xy))) * crown;
		k = mix(k, vec3(1.0), s);
		pale *= 0.8;
		glow = 0.10;
	} else if (fur == C_MEADOW) {
		k = mix(c, a, smoothstep(0.02, 0.45, r.y + e));
		vec3 q = square(r, 8.0, 0.21, 0.45);
		float s = petals(q.xy, 5.0, 0.10, 0.25, q.z * 6.0) * step(0.18, q.z) * crown;
		vec3 f = q.z < 0.45 ? vec3(1.0, 0.99, 0.95) : (q.z < 0.72 ? vec3(0.99, 0.68, 0.76) : vec3(0.80, 0.72, 0.96));
		k = mix(k, mix(vec3(0.99, 0.80, 0.28), f, smoothstep(0.06, 0.09, length(q.xy))), s);
		pale *= 1.0 - s;
	} else if (fur == C_MELON) {
		float s = sin(back * 7.0 + sin(r.y * 31.0) * 0.55);
		k = mix(a, c, smoothstep(0.05, 0.35, s));
		k = mix(k, vec3(0.93, 0.98, 0.82), smoothstep(0.93, 0.86, length(vec2(r.x / 0.215, (r.y - 0.24) / 0.235)) + e * 0.4) * front);
		float flesh = smoothstep(0.90, 0.83, length(vec2(r.x / 0.205, (r.y - 0.24) / 0.225)) + e * 0.4) * front;
		k = mix(k, vec3(0.95, 0.35, 0.36), flesh);
		vec3 q = square(r, 13.0, 0.115, 0.35);
		k = mix(k, vec3(0.22, 0.13, 0.12), (1.0 - smoothstep(0.12, 0.17, length(q.xy * vec2(1.5, 0.9)))) * flesh);
		pale = muz;
	} else if (fur == C_PUMPKIN) {
		float s = abs(sin(back * 4.0));
		k = mix(a * vec3(0.78, 0.62, 0.55), a, smoothstep(0.0, 0.42, s + e));
		k = mix(k, c, max(ear, smoothstep(0.785, 0.80, r.y + sin(atan(r.x, r.z) * 6.0) * 0.022 + e * 0.3)));
		pale *= 0.9;
	} else if (fur == C_RAINBOW) {
		float t = clamp((0.90 - r.y + e * 0.5) * 7.2, 0.0, 5.999);
		int i = int(t);
		k = mix(BOW[i], BOW[min(i + 1, 5)], smoothstep(0.80, 1.0, fract(t)));
		pale *= 0.92;
	} else if (fur == C_PANDA) {
		vec2 q = vec2(abs(r.x) - 0.135, r.y - 0.612);
		q = mat2(vec2(0.86, -0.5), vec2(0.5, 0.86)) * q;
		float s = (1.0 - smoothstep(0.90, 1.0, length(q / vec2(0.078, 0.102)) + e)) * front;
		float yoke = smoothstep(0.335, 0.345, r.y + e * 0.2) * smoothstep(0.455, 0.445, r.y + e * 0.2);
		k = mix(a, c, max(max(s, yoke), max(ear, arm)));
		pale = muz * (1.0 - s) * (1.0 - yoke);
	} else if (fur == C_FOX) {
		k = mix(a, c, max(arm, ear * smoothstep(0.80, 0.84, r.y)));
		k = part == 6 ? b : k;
		pale = max(pale, (1.0 - smoothstep(0.93, 1.0, length(vec2((abs(r.x) - 0.17) / 0.115, (r.y - 0.545) / 0.105)) + e)));
	} else {
		k = mix(a, c, smoothstep(0.25, 0.95, r.y) * 0.55);
		vec3 q = square(r, 9.0, 0.19, 0.5);
		float s = petals(q.xy, 4.0, 0.02, 0.24, 0.0) * smoothstep(0.80, 1.0, sin(city_time * 1.7 + q.z * 50.0)) * crown;
		k = mix(k, vec3(1.0, 1.0, 0.92), s);
		glow = s * 0.8 + 0.06;
	}
	k = mix(k, b, pale * front);
	k *= 0.95 + 0.07 * smoothstep(0.0, 0.8, r.y) + fz * 0.012;
	return vec4(k, glow);
}

// `other` is 0 or one more than the coat of the second carer: a child wears patches of it.
vec4 fur_color(vec3 r, int fur, int other, int part) {
	vec4 k = coat(r, fur, part);
	if (other > 0) {
		float e = sin(r.x * 90.0 + r.y * 31.0) * 0.02 + sin(r.y * 74.0 - r.x * 23.0 + r.z * 40.0) * 0.02;
		float side = (fur + other) % 2 == 0 ? 1.0 : -1.0;
		vec3 q = vec3(r.x * side, r.yz);
		float s = 1.0 - smoothstep(0.92, 1.0, length((q - vec3(0.17, 0.72, 0.03)) / vec3(0.170, 0.190, 0.30)) + e);
		s = max(s, 1.0 - smoothstep(0.92, 1.0, length((q - vec3(-0.20, 0.27, -0.10)) / vec3(0.210, 0.190, 0.27)) + e));
		s = max(s, 1.0 - smoothstep(0.92, 1.0, length((q - vec3(0.14, 0.24, -0.26)) / vec3(0.110, 0.110, 0.12)) + e));
		if (s > 0.0) k = mix(k, coat(r, other - 1, part), s);
	}
	float bl = 1.0 - smoothstep(0.35, 1.0, length((vec3(abs(r.x), r.y, r.z) - vec3(0.232, 0.548, 0.165)) / vec3(0.062, 0.046, 0.08)));
	k.rgb = mix(k.rgb, vec3(0.97, 0.50, 0.44), bl * 0.72);
	return k;
}
