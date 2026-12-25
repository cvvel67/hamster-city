// Body of the world material, shared by the finished and the under-construction variant.
#include "common.gdshaderinc"
#include "lamps.gdshaderinc"

global uniform vec2 clock_angles;

// x build progress 0..1 (1 = finished), y highlight, z idle blend (1 = machine stopped, 2 = also swept free of snow), w seed
instance uniform vec4 fx = vec4(1.0, 0.0, 0.0, 0.0);
// house paint in sRGB: the first colour replaces reds and faces marked in the model, the second one teals and blues
instance uniform vec4 accent = vec4(1.0, 1.0, 1.0, 0.0);
instance uniform vec4 accent_b = vec4(1.0);

// 1 on diorama walls: their foot dissolves into the misty backdrop
uniform float mist = 0.0;
global uniform vec3 bg_top;
global uniform vec3 bg_bottom;
global uniform vec4 season_leaf;

varying vec3 v_wp;
varying vec3 v_lamp;
varying flat vec2 v_seed;
varying vec3 v_mat; // gloss, glow, ao
#ifdef SITE
instance uniform float site_top = 3.0; // height of the finished model
varying float v_ly;
varying float v_lx;
varying float v_top;
#endif

void vertex() {
	float code = floor(CUSTOM0.w + 0.001);
	float ph = fract(CUSTOM0.w + 0.001);
	vec3 pv = vec3(CUSTOM0.x, CUSTOM0.y, CUSTOM0.z);
	float amp = UV2.x;
	float t = city_time + fx.w * 7.0;
	float run = (1.0 - fx.z) * step(fx.z, 2.5);        // 3: swept free of snow, but standing still
	if (code > 0.5) {
		vec3 d = VERTEX - pv;
		if (code < 3.5) { // spin
			vec3 ax = code < 1.5 ? vec3(1, 0, 0) : (code < 2.5 ? vec3(0, 1, 0) : vec3(0, 0, 1));
			mat3 m = rot_axis(ax, (t * amp * run + ph * 6.2832));
			VERTEX = pv + m * d;
			NORMAL = m * NORMAL;
		} else if (code < 4.5) { // hanging cloth, signs
			float a = (sin(t * 1.7 + ph * 6.28) * 0.6 + sin(t * 2.9 + ph * 11.0) * 0.4) * 0.22 * amp * (0.4 + wind.z * 0.6);
			mat3 m = rot_axis(vec3(1, 0, 0), a);
			VERTEX = pv + m * d;
			NORMAL = m * NORMAL;
		} else if (code < 5.5) { // slow bob
			VERTEX.y += sin(t * 1.4 + ph * 6.28 + MODEL_MATRIX[3].x * 0.7 + MODEL_MATRIX[3].z * 0.4) * amp * run;
		} else if (code < 6.5) { // pop up and settle (toast, lids)
			float c = fract(t * 0.16 + ph);
			float up = smoothstep(0.0, 0.03, c) * (1.0 - smoothstep(0.25, 0.42, c));
			float hop = sin(clamp(c / 0.12, 0.0, 1.0) * 3.1416) * 0.7;
			VERTEX.y += (up * 0.6 + hop) * amp * run;
		} else if (code < 7.5) { // chimney puffs
			float c = fract(t * 0.17 + ph);
			float s = sin(pow(c, 0.55) * 3.1416) * (0.35 + c * 1.1) * run;
			vec3 w = vec3(sin(c * 5.0 + ph * 9.0) * 0.12 + wind.x * c * c * 0.9, c * 1.6, wind.y * c * c * 0.9) * amp;
			VERTEX = pv + d * s + w;
		} else if (code < 8.5) { // orbiting critters
			float a = t * (1.3 + ph) + ph * 40.0;
			vec3 o = vec3(cos(a), sin(a * 1.7 + ph * 9.0) * 0.45, sin(a * 0.93)) * amp;
			mat3 m = rot_axis(vec3(0, 1, 0), -a);
			VERTEX = pv + o + m * d;
			NORMAL = m * NORMAL;
		} else if (code < 10.5) { // clock hands
			mat3 m = rot_axis(vec3(0, 0, 1), -(code < 9.5 ? clock_angles.x : clock_angles.y));
			VERTEX = pv + m * d;
			NORMAL = m * NORMAL;
		} else if (code < 11.5) { // sewing needle, hammers
			VERTEX.y += (abs(sin(t * 7.0 + ph * 6.28)) - 1.0) * amp * run;
		} else if (code < 12.5) { // foliage
			vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
			vec2 p = wind_push(wp, amp);
			VERTEX += (vec4(p.x, -length(p) * 0.25, p.y, 0.0) * MODEL_MATRIX).xyz;
		} else if (code < 13.5) { // flames
			float f = 1.0 + (sin(t * 11.0 + ph * 20.0) * 0.12 + sin(t * 17.0 + ph * 9.0) * 0.08) * amp;
			VERTEX = pv + d * vec3(2.0 - f, f, 2.0 - f);
		} else if (code < 15.5) { // rocking
			vec3 ax = code < 14.5 ? vec3(0, 0, 1) : vec3(1, 0, 0);
			mat3 m = rot_axis(ax, sin(t * 1.6 + ph * 6.28) * amp * run);
			VERTEX = pv + m * d;
			NORMAL = m * NORMAL;
		} else if (code > 16.5) { // wings
			mat3 m = rot_axis(vec3(0, 0, 1), (sin(t * 15.0 + fx.w * 9.0 + MODEL_MATRIX[3].x) * 0.8 + 0.35) * amp);
			VERTEX = pv + m * d;
			NORMAL = m * NORMAL;
		} else { // rising bubbles
			float c = fract(t * 0.35 + ph);
			VERTEX = pv + d * smoothstep(0.0, 0.2, c) * (1.0 - smoothstep(0.9, 1.0, c)) + vec3(0.0, c * amp, 0.0);
		}
	}
	if (accent.a > 0.0) {
		vec3 c = COLOR.rgb;
		float hi = max(c.r, max(c.g, c.b));
		float lo = min(c.r, min(c.g, c.b));
		float d = hi - lo;
		float vivid = step(0.35 * hi, d) * step(0.28, hi);
		float red = vivid * step(hi, c.r) * step(abs(c.g - c.b), 0.24 * d) * step(0.52 * hi, d);
		float sea = vivid * step(c.r, lo) * step(0.45 * (c.g - c.r), c.b - c.r);
		float lum = dot(c, vec3(0.3, 0.5, 0.2));
		c = mix(c, accent_b.rgb * clamp(lum / 0.50, 0.5, 1.35), sea);
		COLOR.rgb = mix(c, accent.rgb * clamp(lum / 0.42, 0.5, 1.35), max(red, UV2.y));
	}
	COLOR.rgb = to_lin(COLOR.rgb);
	// foliage follows the season
	float leafy = float(code > 11.5 && code < 12.5) * step(COLOR.r * 1.04, COLOR.g) * step(COLOR.b * 1.25, COLOR.g);
	COLOR.rgb = mix(COLOR.rgb, COLOR.rgb * season_leaf.rgb * 2.0, season_leaf.a * leafy);
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_lamp = lamp_light(v_wp);
	v_mat = vec3(UV.x, code > 12.5 && code < 13.5 ? 2.0 : UV.y, COLOR.a); // flames shine in their own colour
#ifdef SITE
	v_ly = VERTEX.y;
	v_lx = VERTEX.x + VERTEX.z;
	v_top = 0.12 + fx.x * site_top;
#endif
	v_seed = vec2(UV.y, fx.w);
}

void fragment() {
#ifdef SITE
	if (v_ly > v_top + sin(v_lx * 9.0) * 0.05) discard;
#endif
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 base = COLOR.rgb;
	// snow lies in soft blobs and leaves some of the painted roofs showing
	float blob = sin(v_wp.x * 3.1 + sin(v_wp.z * 2.3) * 1.3) * sin(v_wp.z * 2.7 + sin(v_wp.x * 1.9) * 1.3);
	// on a slope it slides together into patches, on flat ground it stays where it has fallen
	float cover = smoothstep(0.60, 0.70, nw.y - 0.21 + blob * mix(0.42, 0.19, smoothstep(0.86, 0.97, nw.y)) + (v_mat.z - 0.6) * 0.22) * snow;
	base = mix(base, vec3(0.86, 0.9, 0.97), cover * (1.0 - step(0.02, v_mat.y)) * step(fx.z, 1.5));
	base *= 1.0 - wet * 0.16 * smoothstep(-0.2, 0.6, nw.y);
	float win = step(0.02, v_seed.x);
	float fire = step(1.5, v_mat.y);
	float on = win * (1.0 - fire) * smoothstep(0.0, 0.25, night * 1.35 - hash11(v_seed.x * 91.7 + v_seed.y * 13.0) * 0.45);
	base = mix(base, glow_color * 0.8, on);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = base * (1.0 - on * 0.7);
	EMISSION = base * ambient_of(nw, v_mat.z) + glow_color * on * 1.15 + amb_sky * rim * 0.10 * v_mat.z * (1.0 - on);
	EMISSION += base * v_lamp * (1.15 + 0.35 * nw.y) * v_mat.z * (1.0 - on);
	EMISSION += amb_sky * wet * (0.05 + 0.22 * rim) * smoothstep(0.1, 0.8, nw.y) * v_mat.z;
	EMISSION += vec3(1.0, 0.9, 0.6) * fx.y * (0.10 + rim * 0.5) + base * fire * (0.75 + night * 0.9);
	if (mist > 0.0) {
		float m = smoothstep(-0.9, -4.4, v_wp.y) * mist;
		ALBEDO *= 1.0 - m;
		EMISSION = mix(EMISSION, to_lin(mix(bg_top, bg_bottom, smoothstep(0.0, 1.0, SCREEN_UV.y))), m);
	}
	FINISH
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float w = clamp((ndl + 0.18) / 1.18, 0.0, 1.0);
	float occ = mix(0.55, 1.0, v_mat.z);
	vec3 l = LIGHT_COLOR / PI * ATTENUATION;
	DIFFUSE_LIGHT += SUN(l * w * occ);
	vec3 h = normalize(VIEW + LIGHT);
	float sp = pow(max(dot(NORMAL, h), 0.0), 48.0) * step(0.0, ndl);
	SPECULAR_LIGHT += l * sp * v_mat.x * 0.55;
}
