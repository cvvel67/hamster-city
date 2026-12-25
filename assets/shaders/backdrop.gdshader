shader_type canvas_item;
#include "backdrop.gdshaderinc"

void fragment() {
	COLOR = vec4(backdrop(SCREEN_UV, SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y), 1.0);
}
