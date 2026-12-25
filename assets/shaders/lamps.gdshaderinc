// Warm light around lamps and windows, painted into a small map by the building layer.
// r = brightness, g = ground height there / 4.6; walls, grass and passers-by all catch it.
uniform sampler2D light_map : filter_linear, repeat_disable;

vec3 lamp_light(vec3 wp) {
	vec2 l = textureLod(light_map, wp.xz / 96.0, 0.0).rg;
	float h = max(wp.y - l.g * 4.6 - 0.25, 0.0);
	float flick = 0.95 + 0.05 * sin(city_time * 2.6 + wp.x * 0.6 - wp.z * 0.8);
	return glow_color * l.r * l.r * exp(-h * 0.6) * night * flick;
}
