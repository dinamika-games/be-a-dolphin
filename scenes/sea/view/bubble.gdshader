shader_type spatial;
// A bubble a diver breathes out (Divers): a bright rim and a clear middle
// (light glances off its skin), veiled by the water it rises through, drawn
// over the water.
render_mode blend_mix, depth_draw_never, cull_back, unshaded, shadows_disabled, fog_disabled;

#include "res://scenes/sea/view/under_water.gdshaderinc"

void fragment() {
	vec3 under_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float rim = pow(1.0 - facing, 2.0);
	vec3 seen = under_water(vec3(0.85, 0.97, 1.0), under_at, CAMERA_POSITION_WORLD);
	ALBEDO = seen;
	ALPHA = clamp(0.15 + rim * 0.75, 0.0, 0.85) * sea_fog_there(under_at, CAMERA_POSITION_WORLD);
}
