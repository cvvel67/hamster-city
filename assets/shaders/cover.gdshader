shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled, fog_disabled;
#include "common.gdshaderinc"
#include "lamps.gdshaderinc"

// Ground cover (grass, clover, flowers): adopts the ground tint and shrinks away from paths and buildings.
global uniform vec4 season_ground;
uniform sampler2D tint_map : source_color, filter_linear, repeat_disable;
uniform sampler2D paint_map : filter_linear, repeat_disable;
uniform sampler2D wear_map : filter_linear, repeat_disable;
uniform float map_size = 96.0;
uniform float ground_blend = 0.75;

varying vec3 v_tint;
varying float v_h;
varying vec3 v_lamp;

void vertex() {
	vec3 pv = CUSTOM0.xyz;
	vec3 o = (MODEL_MATRIX * vec4(pv, 1.0)).xyz;
	vec2 uv = o.xz / map_size;
	vec4 pm = textureLod(paint_map, uv, 0.0);
	float wr = textureLod(wear_map, uv, 0.0).r;
	wr *= 1.35 - 0.35 * wr;
	float gone = max(max(smoothstep(0.22, 0.42, max(pm.r, wr)), smoothstep(0.15, 0.4, pm.g)), max(smoothstep(0.15, 0.4, pm.b), smoothstep(0.35, 0.65, pm.a)));
	gone = max(gone, snow * step(0.30, INSTANCE_CUSTOM.x));       // snow buries most of the meadow
	VERTEX = mix(VERTEX, pv, max(gone, snow * 0.25));
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_h = clamp(UV2.x, 0.0, 1.0);
	vec2 p = wind_push(wp, UV2.x);
	VERTEX += (vec4(p.x, -length(p) * 0.3, p.y, 0.0) * MODEL_MATRIX).xyz / max(dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), 0.01);
	vec3 t = READ(textureLod(tint_map, uv, 0.0).rgb);
	t = mix(t, t * season_ground.rgb * 2.0, season_ground.a);
	vec3 c = to_lin(COLOR.rgb);
	float green = step(c.r, c.g * 1.02) * step(c.b, c.g * 0.8);
	float lum = dot(c, vec3(0.30, 0.59, 0.11)) / 0.36;
	v_tint = mix(c, t * (0.70 + 0.55 * lum) * (0.94 + 0.20 * INSTANCE_CUSTOM.x), green * ground_blend);
	v_lamp = lamp_light(wp);
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.65));
}

void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = n;
	vec3 c = mix(v_tint, vec3(0.80, 0.87, 0.93), snow * (0.45 + 0.5 * v_h));
	ALBEDO = c;
	EMISSION = c * mix(amb_ground, amb_sky, 0.9) * (0.74 + 0.30 * v_h) + c * v_lamp * 1.6;
	FINISH
}

void light() {
	float w = clamp((dot(NORMAL, LIGHT) + 0.3) / 1.3, 0.0, 1.0);
	DIFFUSE_LIGHT += SUN(LIGHT_COLOR / PI * ATTENUATION * w * (0.80 + 0.28 * v_h));
}
