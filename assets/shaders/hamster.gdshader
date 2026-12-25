shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, fog_disabled, skip_vertex_transform;
// portrait studio: constant light (without shadows) and a round cut-out per atlas cell, hats may stick out at the top
uniform float studio = 0.0;
#define SPLIT (split_light * (1.0 - studio))
#include "common.gdshaderinc"
#include "lamps.gdshaderinc"
#include "hamster.gdshaderinc"
#include "fur.gdshaderinc"

uniform float cells = 12.0;

varying vec3 v_mat;  // gloss, ao, fur flag
varying vec3 v_lamp;
varying vec3 v_rest; // rest pose position for per-pixel fur markings
varying flat ivec4 v_look;    // coat, cloth, second coat + 1, body part
varying flat vec2 v_cell;     // the portrait cell this hamster belongs to

void vertex() {
	vec4 cu = INSTANCE_CUSTOM;
	mat4 m = MODEL_MATRIX;
	float phase = m[1].x;
	int look = int(m[1].z + 0.5); // coat + 32 * cloth + 512 * seed (0..7) + 4096 * (second coat + 1) + 131072 * child
	m[1].x = 0.0;
	m[1].z = 0.0;
	int clips = int(cu.x + 0.5);
	int cur = clips % 32;
	int prev = clips / 32;
	float cheek = floor(cu.z * 0.5 + 0.001);
	float bl = clamp(cu.z - cheek * 2.0, 0.0, 1.0);
	int fur = look % 32;
	int cloth = (look / 32) % 16;
	int other = (look / 4096) % 32;
	bool kid = look >= 131072;
	float seed = hash11(float(look % 4096) * 0.37);
	Pose q = pose_of(cur, phase, seed);
	if (bl < 0.999) q = mix_pose(pose_of(prev, phase, seed), q, smoothstep(0.0, 1.0, bl));
	q.cheek = max(q.cheek, cheek * 0.125);
	int part = int(UV2.x + 0.5);
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	v_rest = v;
	rig(q, part, COLOR.r, kid, v, n);
	vec4 w = m * vec4(v, 1.0);
	VERTEX = (VIEW_MATRIX * w).xyz;
	NORMAL = normalize(mat3(VIEW_MATRIX) * (mat3(m) * n));
	v_lamp = lamp_light(w.xyz);
	v_look = ivec4(fur, cloth, other, part);
	v_cell = floor(vec2(m[3].x, -m[3].y - 1.0));
	COLOR.rgb = mix(COLOR.rgb, CLOTH[cloth % 12] * (0.45 + 0.75 * COLOR.g), UV2.y);
	v_mat = vec3(UV.x, COLOR.a, 1.0 - UV.y);
	if (UV.y < 0.5 && fur == C_GOLD) v_mat.x = 0.55;
}

void fragment() {
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	vec4 k = v_mat.z > 0.5 ? fur_color(v_rest, v_look.x, v_look.z, v_look.w) : vec4(COLOR.rgb, 0.0);
	vec3 c = to_lin(k.rgb);
	ALBEDO = c;
	// fuzzy rim fakes short fur
	if (studio > 0.5) {
		vec2 q = fract(SCREEN_UV * cells) - 0.5;
		if ((q.y > 0.0 && length(q) > 0.455) || distance(floor(SCREEN_UV * cells), v_cell) > 0.5) discard;
		EMISSION = c * mix(vec3(0.36, 0.31, 0.27), vec3(0.42, 0.45, 0.50), nw.y * 0.5 + 0.5) * v_mat.y + (c * 0.5 + 0.12) * vec3(0.4, 0.42, 0.45) * rim * 0.5;
	} else {
		EMISSION = c * ambient_of(nw, v_mat.y) + (c * 0.5 + 0.12) * amb_sky * rim * 0.65 * (1.0 - v_mat.x);
		EMISSION += c * (v_lamp * 1.5 * v_mat.y + k.a * (0.12 + 0.55 * night));
	}
	FINISH
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float w = clamp((ndl + 0.32) / 1.32, 0.0, 1.0);
	vec3 l = LIGHT_COLOR / PI * ATTENUATION;
	DIFFUSE_LIGHT += SUN(l * w * mix(0.6, 1.0, v_mat.y));
	vec3 h = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += l * pow(max(dot(NORMAL, h), 0.0), 60.0) * v_mat.x * 0.8;
}
