shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, fog_disabled, skip_vertex_transform;
// A resident cast in metal: the body of a hamster in one frozen moment. INSTANCE_CUSTOM.w: 0 bronze, 1 silver, 2 gold
uniform float studio = 0.0;
#define SPLIT (split_light * (1.0 - studio))
#include "common.gdshaderinc"
#include "lamps.gdshaderinc"
#include "hamster.gdshaderinc"
#include "fur.gdshaderinc"

const vec3 METAL[3] = vec3[](vec3(0.78, 0.49, 0.28), vec3(0.83, 0.86, 0.91), vec3(1.00, 0.79, 0.30));
const vec3 DEEP[3] = vec3[](vec3(0.20, 0.34, 0.29), vec3(0.33, 0.36, 0.47), vec3(0.66, 0.36, 0.10));

varying vec3 v_mat;  // ao, fur flag
varying vec3 v_lamp;
varying vec3 v_rest;
varying flat ivec4 v_look;
varying flat int v_metal;
varying vec3 v_tint;

void vertex() {
	vec4 cu = INSTANCE_CUSTOM;
	mat4 m = MODEL_MATRIX;
	float phase = m[1].x;
	int look = int(m[1].z + 0.5);
	m[1].x = 0.0;
	m[1].z = 0.0;
	Pose q = pose_of(int(cu.x + 0.5) % 32, phase, 0.5);
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	int part = int(UV2.x + 0.5);
	v_rest = v;
	rig(q, part, COLOR.r, look >= 131072, v, n);
	vec4 w = m * vec4(v, 1.0);
	VERTEX = (VIEW_MATRIX * w).xyz;
	NORMAL = normalize(mat3(VIEW_MATRIX) * (mat3(m) * n));
	v_lamp = lamp_light(w.xyz);
	v_look = ivec4(look % 32, 0, (look / 4096) % 32, part);
	COLOR.rgb = mix(COLOR.rgb, vec3(0.45 + 0.4 * COLOR.g), UV2.y);
	v_mat = vec3(COLOR.a, 1.0 - UV.y, 0.0);
	v_metal = clamp(int(cu.w + 0.5), 0, 2);
}

void fragment() {
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	// markings and clothes stay readable as lighter and darker metal
	vec3 k = v_mat.y > 0.5 ? fur_color(v_rest, v_look.x, v_look.z, v_look.w).rgb : COLOR.rgb;
	float shade = dot(k, vec3(0.30, 0.59, 0.11));
	vec3 c = to_lin(mix(DEEP[v_metal], METAL[v_metal], clamp(v_mat.x * 1.15 - 0.12, 0.0, 1.0) * (0.42 + 0.66 * shade)));
	// a painted garden in the mirror: bright sky, a dark line of hedges, warm ground
	float up = reflect(-eye, nw).y;
	float mirror = mix(0.35, 1.35, smoothstep(0.10, 0.75, up)) - 0.30 * smoothstep(0.24, 0.0, abs(up - 0.02));
	ALBEDO = c * 0.62;
	EMISSION = c * (ambient_of(nw, v_mat.x) * 0.55 + mix(amb_ground, amb_sky, clamp(up * 0.5 + 0.5, 0.0, 1.0)) * mirror * 0.75 * (0.4 + 0.6 * v_mat.x));
	EMISSION += c * v_lamp * 1.4 * v_mat.x;
	float cap = snow * smoothstep(0.50, 0.80, nw.y) * smoothstep(0.25, 0.6, v_mat.x);
	ALBEDO = mix(ALBEDO, vec3(0.86, 0.90, 0.96), cap);
	EMISSION = mix(EMISSION, vec3(0.86, 0.90, 0.96) * ambient_of(nw, v_mat.x), cap);
	if (studio > 0.5) EMISSION = c * (0.30 + 0.75 * mirror);
	v_tint = mix(c, vec3(0.2), cap);
	FINISH
}

void light() {
	float w = clamp((dot(NORMAL, LIGHT) + 0.12) / 1.12, 0.0, 1.0);
	vec3 l = LIGHT_COLOR / PI * ATTENUATION;
	DIFFUSE_LIGHT += SUN(l * w);
	float h = max(dot(NORMAL, normalize(VIEW + LIGHT)), 0.0);
	SPECULAR_LIGHT += l * mix(v_tint, vec3(1.0), 0.25) * (pow(h, 48.0) * 1.5 + pow(h, 9.0) * 0.45);
}
