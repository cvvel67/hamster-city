shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, ambient_light_disabled, specular_disabled;
#include "backdrop.gdshaderinc"
// The same picture on a sheet far behind everything, for the browser renderer: over a canvas
// background it would leave out the colour conversion of the whole 3D view.

void vertex() {
	// a point beyond everything, pulled back to the far plane of whatever camera is looking
	vec4 far = PROJECTION_MATRIX * vec4(0.0, 0.0, -10000.0, 1.0);
	POSITION = vec4(VERTEX.xy * 2.0 * far.w, clamp(far.z, -0.9999 * far.w, 0.9999 * far.w), far.w);
}

void fragment() {
	ALBEDO = backdrop(SCREEN_UV, VIEWPORT_SIZE.y / VIEWPORT_SIZE.x);   // read as sRGB by this renderer
}
