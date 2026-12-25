shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, fog_disabled;
// Building site: walls grow from the ground up behind the scaffolding.
#define SITE
#include "world_body.gdshaderinc"
